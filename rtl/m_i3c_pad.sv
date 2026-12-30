/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Pad stage (M11). Joins the output flops of the controller and the target engine,
 *                selects the role and drives every pad control (rules PAD-01 to PAD-09). XOR,
 *                multiplexer and clock multiplexer cells are library cells (DEC-013).
 *                Clock scheme: the target flops that feed i_tgt_* sit on both SCL edges in
 *                m_i3c_tgt_sdr; no flop of this module uses SCL.
 */
`timescale 1ns/1ps

module m_i3c_pad #(
  // Parameter Description: 1 builds the controller output stage.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_CTRL = 32'd1,
  // Parameter Description: 1 builds the target output path.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  localparam logic [31:0] LPARA_BUS_I2C  = 32'd0,
  localparam logic [31:0] LPARA_SYNC_ONE = 32'd1,
  localparam logic [31:0] LPARA_OE_SRC   = 32'd4
) (
  // Clock and reset
  input  wire        i_clk_core,
  input  wire        i_rst_n_core,

  // Controller request, registered in the core domain; vectors are {SDA, SCL}
  input  wire        i_ctrl_scl,
  input  wire        i_ctrl_scl_oe,
  input  wire        i_ctrl_sda,
  input  wire        i_ctrl_sda_oe,
  input  wire  [1:0] i_ctrl_pu_en,
  input  wire  [1:0] i_ctrl_hk_en,
  input  wire  [1:0] i_drv_sel,
  input  wire        i_role_sel,

  // Synchronized lines
  output logic       o_scl_sync,
  output logic       o_sda_sync,

  // Target request; vectors are {falling edge flop, rising edge flop}
  input  wire  [1:0] i_tgt_sda,
  input  wire  [1:0] i_tgt_sda_oe,
  input  wire        i_tgt_oe_wait,
  input  wire  [1:0] i_tgt_one_n,
  input  wire        i_tgt_flt_dis,
  input  wire        i_tgt_en,
  input  wire        i_tgt_clr,
  input  wire        i_start_set,
  input  wire        i_start_clr,

  // Clocks, reset and data of the pin domains
  output logic       o_clk_scl,
  output logic       o_clk_sda,
  output logic       o_rst_n_scl,
  output logic       o_sda_pin,

  // Settings, quasi-static
  input  wire  [1:0] i_cfg_bus_type,
  input  wire        i_cfg_flt_keep,
  input  wire        i_cfg_hk_off,
  input  wire        i_cfg_i2c_scl_pu,
  input  wire        i_cfg_i2c_sda_pu,

  // Status for the register block: filter bypass, SDA enable, SCL enable
  output logic       o_sts_flt_dis,
  output logic       o_sts_sda_oe,
  output logic       o_sts_scl_oe,

  // Pins
  input  wire        i_pad_scl,
  input  wire        i_pad_sda,
  output logic       o_pad_scl,
  output logic       o_pad_scl_oe,
  output logic       o_pad_sda,
  output logic       o_pad_sda_oe,
  output logic       o_pad_scl_pu_en,
  output logic       o_pad_scl_hk_en,
  output logic       o_pad_sda_pu_en,
  output logic       o_pad_sda_hk_en,
  output logic [1:0] o_pad_drv_sel,
  output logic       o_pad_flt_dis,

  // Safety: role that drives the pads, and release of both lines after an alarm
  output logic       o_sts_role,
  input  wire        i_sfty_release,

  // Safety, for the second copy: {value, enable, pull-up, keeper} of the controller stage, and
  // {target enable, drive select, role, I2C bus, filter off, was controller}
  output logic [7:0] o_tap_drv,
  output logic [6:0] o_tap_set,

  // Scan
  input  wire        i_dft_scan_mode,
  input  wire        i_dft_scan_en,
  input  wire        i_dft_scan_clk,
  input  wire        i_dft_scan_rst_n
);

  // Internal signal declarations
  logic       w_scl_sync;
  logic       w_sda_sync;
  logic [3:0] w_tgt_oe_src;
  logic [3:0] w_tgt_oe_sync;
  logic       w_tgt_flt_sync;
  logic       w_tgt_oe_core;
  logic       w_tgt_val_pad;
  logic       w_tgt_oe_pad;
  logic       w_tgt_flt_pad;
  logic [1:0] w_req_val;
  logic [1:0] w_req_oe;
  logic [1:0] reg_val;
  logic [1:0] reg_oe_dly;
  logic [1:0] reg_oe;
  logic [1:0] reg_pu;
  logic [1:0] reg_pu_dly1;
  logic [1:0] reg_pu_dly2;
  logic [1:0] reg_hk;
  logic       w_role_free;
  logic       reg_role_sel;
  logic       reg_scl_last;
  logic       reg_sda_last;
  logic       reg_bus_free;
  logic       reg_i2c;
  logic [1:0] reg_drv_sel;
  logic       reg_flt_dis;
  logic       reg_was_ctrl;
  logic       w_scl_val;
  logic       w_scl_oe;
  logic       w_sda_val;
  logic       w_sda_oe;
  logic       w_release;

  // ---------------------------------------------------------------------------------------------
  // Clocks and reset of the pin domains: the scan clock and reset replace them in scan mode
  // ---------------------------------------------------------------------------------------------
  VLSIT_CELL_CKMUX2 u_dont_touch_clk_scl (
    .I0 (i_pad_scl),
    .I1 (i_dft_scan_clk),
    .S  (i_dft_scan_mode),
    .Z  (o_clk_scl)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_clk_sda (
    .I0 (i_pad_sda),
    .I1 (i_dft_scan_clk),
    .S  (i_dft_scan_mode),
    .Z  (o_clk_sda)
  );

  VLSIT_CELL_CKMUX2 u_dont_touch_rst_scl (
    .I0 (i_rst_n_core),
    .I1 (i_dft_scan_rst_n),
    .S  (i_dft_scan_mode),
    .Z  (o_rst_n_scl)
  );

  // SDA pin as data of the SCL domain
  assign o_sda_pin = i_pad_sda;

  // ---------------------------------------------------------------------------------------------
  // Pin synchronizers, preset to the idle level (CDC-002)
  // ---------------------------------------------------------------------------------------------
  m_vlsit_afifo_cell_sync #(
    .PARA_AFIFO_CELL_RST_VAL (LPARA_SYNC_ONE)
  ) u_sync_scl (
    .i_clk_dst   (i_clk_core),
    .i_rst_n_dst (i_rst_n_core),
    .i_d         (i_pad_scl),
    .o_q         (w_scl_sync)
  );

  m_vlsit_afifo_cell_sync #(
    .PARA_AFIFO_CELL_RST_VAL (LPARA_SYNC_ONE)
  ) u_sync_sda (
    .i_clk_dst   (i_clk_core),
    .i_rst_n_dst (i_rst_n_core),
    .i_d         (i_pad_sda),
    .o_q         (w_sda_sync)
  );

  // Synchronized line levels for the engines
  assign o_scl_sync = w_scl_sync;
  assign o_sda_sync = w_sda_sync;

  // ---------------------------------------------------------------------------------------------
  // Target path: XOR cells join the two edge flops and the two start toggles (PAD-03, PAD-04).
  // The target engine changes only one input of the enable at each SCL edge. After an end-of-data
  // bit of 1 the next bit may be 0. The value and the enable then change at one SCL falling edge,
  // so the enable waits until the value at the pad is 0 or the engine reports a first bit of 1.
  // Each input of the wait gate changes at most once at an SCL edge. Two of them change together
  // only at a rising edge, where the wait flag must come before the value (EXC-008).
  // ---------------------------------------------------------------------------------------------
  // Sources of the target enable
  assign w_tgt_oe_src = {i_start_set, i_start_clr, i_tgt_sda_oe};

  if (PARA_EN_TGT != 32'd0) begin : gen_tgt
    logic w_oe_edge;
    logic w_oe_start;
    logic w_oe_req;
    logic w_oe_ready;
    logic w_one_n;
    logic w_sns_mid;
    logic w_sns_val;

    VLSIT_CELL_XOR2 u_dont_touch_val (
      .A (i_tgt_sda[1]),
      .B (i_tgt_sda[0]),
      .Z (w_tgt_val_pad)
    );

    VLSIT_CELL_XOR2 u_dont_touch_oe_edge (
      .A (i_tgt_sda_oe[1]),
      .B (i_tgt_sda_oe[0]),
      .Z (w_oe_edge)
    );

    VLSIT_CELL_XOR2 u_dont_touch_oe_start (
      .A (i_start_set),
      .B (i_start_clr),
      .Z (w_oe_start)
    );

    VLSIT_CELL_XOR2 u_dont_touch_oe (
      .A (w_oe_edge),
      .B (w_oe_start),
      .Z (w_oe_req)
    );

    VLSIT_CELL_XOR2 u_dont_touch_one (
      .A (i_tgt_one_n[1]),
      .B (i_tgt_one_n[0]),
      .Z (w_one_n)
    );

    // At an SCL rising edge the wait flag falls while the value may rise. The flag must reach the
    // gate first. It has no cell in its path and the value has four: XOR, multiplexer and these
    // two buffers. More delay here only opens the gate later, which is the safe direction.
    VLSIT_CELL_BUF u_dont_touch_sns_mid (
      .I (w_sda_val),
      .Z (w_sns_mid)
    );

    VLSIT_CELL_BUF u_dont_touch_sns_val (
      .I (w_sns_mid),
      .Z (w_sns_val)
    );

    VLSIT_CELL_NAND3 u_dont_touch_oe_wait (
      .A  (i_tgt_oe_wait),
      .B  (w_sns_val),
      .C  (w_one_n),
      .ZN (w_oe_ready)
    );

    VLSIT_CELL_AND2 u_dont_touch_oe_gate (
      .A (w_oe_req),
      .B (w_oe_ready),
      .Z (w_tgt_oe_pad)
    );

    // Copies of the enable sources for the role change and the status register
    for (genvar g = 0; g < LPARA_OE_SRC; g++) begin : gen_oe_sync
      m_vlsit_afifo_cell_sync u_sync_oe (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (w_tgt_oe_src[g]),
        .o_q         (w_tgt_oe_sync[g])
      );
    end

    m_vlsit_afifo_cell_sync u_sync_flt (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_tgt_flt_dis),
      .o_q         (w_tgt_flt_sync)
    );

    // Filter request of the target. A bypass from before a switch-off has no effect after the
    // switch-on: both lines are high then, so the filter comes on without a pulse. The first SCL
    // clock clears the old request.
    assign w_tgt_flt_pad = i_tgt_flt_dis & ~(i_tgt_en & i_tgt_clr);
  end else begin : gen_no_tgt
    // Without the target role its request inputs have no effect
    assign w_tgt_val_pad  = 1'b0;
    assign w_tgt_oe_pad   = 1'b0;
    assign w_tgt_flt_pad  = 1'b0;
    assign w_tgt_oe_sync  = 4'b0000;
    assign w_tgt_flt_sync = 1'b0;
  end

  // Enable of the target as the core sees it
  assign w_tgt_oe_core = ^w_tgt_oe_sync;

  // ---------------------------------------------------------------------------------------------
  // Controller stage. The enable follows the request two clocks later. The value is loaded one
  // clock before the enable rises and is frozen while the enable changes (PAD-01). The pull-up
  // rises one clock before the enable falls and falls one clock after it rises (PAD-05).
  // ---------------------------------------------------------------------------------------------
  if (PARA_EN_CTRL != 32'd0) begin : gen_ctrl
    // An I2C bus keeps both values at 0, only the enables move (INV-002)
    assign w_req_val = {i_ctrl_sda & ~reg_i2c, i_ctrl_scl & ~reg_i2c};
    assign w_req_oe  = {i_ctrl_sda_oe, i_ctrl_scl_oe};
  end else begin : gen_no_ctrl
    // No controller role: nothing is requested
    assign w_req_val = 2'b00;
    assign w_req_oe  = 2'b00;
  end

  // Value flops: one load condition for each line
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_val
    if (!i_rst_n_core) begin
      reg_val <= 2'b00;
    end else begin
      reg_val[0] <= (w_req_oe[0] & (reg_oe_dly[0] == reg_oe[0])) ? w_req_val[0] : reg_val[0];
      reg_val[1] <= (w_req_oe[1] & (reg_oe_dly[1] == reg_oe[1])) ? w_req_val[1] : reg_val[1];
    end
  end

  // Enable, pull-up and keeper flops
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_oe
    if (!i_rst_n_core) begin
      reg_oe_dly  <= 2'b00;
      reg_oe      <= 2'b00;
      reg_pu_dly1 <= 2'b00;
      reg_pu_dly2 <= 2'b00;
      reg_pu      <= 2'b00;
      reg_hk      <= 2'b00;
    end else begin
      reg_oe_dly  <= w_req_oe;
      reg_oe      <= reg_oe_dly;
      reg_pu_dly1 <= i_ctrl_pu_en;
      reg_pu_dly2 <= reg_pu_dly1;
      reg_pu      <= reg_i2c ? {i_cfg_i2c_sda_pu, i_cfg_i2c_scl_pu}
                             : (i_ctrl_pu_en | reg_pu_dly1 | reg_pu_dly2);
      reg_hk      <= i_ctrl_hk_en & {~reg_i2c & ~i_cfg_hk_off, ~reg_i2c & ~i_cfg_hk_off};
    end
  end

  // ---------------------------------------------------------------------------------------------
  // Role select: changes only while no engine drives a line (PAD-06)
  // ---------------------------------------------------------------------------------------------
  assign w_role_free = ~(|{w_req_oe, reg_oe_dly, reg_oe, w_tgt_oe_core});

  // The select waits until both engines have released the lines
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_role
    if (!i_rst_n_core)
      reg_role_sel <= 1'b0;
    else
      reg_role_sel <= w_role_free ? i_role_sel : reg_role_sel;
  end

  // ---------------------------------------------------------------------------------------------
  // Static control: a START makes the bus busy and a STOP frees it. The drive select, the
  // electrical mode and the filter bypass change only while the bus is free (INV-006).
  // ---------------------------------------------------------------------------------------------
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_line
    if (!i_rst_n_core) begin
      reg_scl_last <= 1'b1;
      reg_sda_last <= 1'b1;
      reg_bus_free <= 1'b1;
    end else begin
      reg_scl_last <= w_scl_sync;
      reg_sda_last <= w_sda_sync;
      reg_bus_free <= (reg_scl_last & w_scl_sync & (reg_sda_last ^ w_sda_sync)) ? w_sda_sync
                                                                                : reg_bus_free;
    end
  end

  // Electrical settings, loaded while the bus is free
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_static
    if (!i_rst_n_core) begin
      reg_i2c     <= 1'b1;
      reg_drv_sel <= 2'd0;
      reg_flt_dis <= 1'b0;
    end else if (reg_bus_free) begin
      reg_i2c     <= (i_cfg_bus_type == LPARA_BUS_I2C[1:0]);
      reg_drv_sel <= i_drv_sel;
      reg_flt_dis <= (i_cfg_bus_type != LPARA_BUS_I2C[1:0]) & ~i_cfg_flt_keep;
    end
  end

  // A device that was controller of an I3C bus keeps the filter bypassed after the handoff: the new
  // controller may use full speed at once
  always_ff @(posedge i_clk_core, negedge i_rst_n_core) begin : p_ff_was_ctrl
    if (!i_rst_n_core)
      reg_was_ctrl <= 1'b0;
    else
      reg_was_ctrl <= (reg_was_ctrl | reg_role_sel) & reg_flt_dis;
  end

  // ---------------------------------------------------------------------------------------------
  // Role multiplexers: one engine reaches the pads. The target never drives SCL (INV-003).
  // ---------------------------------------------------------------------------------------------
  VLSIT_CELL_MUX2 u_dont_touch_role_sval (
    .I0 (1'b0),
    .I1 (reg_val[0]),
    .S  (reg_role_sel),
    .Z  (w_scl_val)
  );

  VLSIT_CELL_MUX2 u_dont_touch_role_soe (
    .I0 (1'b0),
    .I1 (reg_oe[0]),
    .S  (reg_role_sel),
    .Z  (w_scl_oe)
  );

  VLSIT_CELL_MUX2 u_dont_touch_role_dval (
    .I0 (w_tgt_val_pad),
    .I1 (reg_val[1]),
    .S  (reg_role_sel),
    .Z  (w_sda_val)
  );

  VLSIT_CELL_MUX2 u_dont_touch_role_doe (
    .I0 (w_tgt_oe_pad),
    .I1 (reg_oe[1]),
    .S  (reg_role_sel),
    .Z  (w_sda_oe)
  );

  VLSIT_CELL_MUX2 u_dont_touch_role_flt (
    .I0 ((w_tgt_flt_pad | reg_was_ctrl) & reg_flt_dis),
    .I1 (reg_flt_dis),
    .S  (reg_role_sel),
    .Z  (o_pad_flt_dis)
  );

  // Scan gate: both enables are 0 in scan mode, and while the safe state releases the lines
  assign o_pad_scl    = w_scl_val;
  assign o_pad_sda    = w_sda_val;
  assign w_release    = i_dft_scan_mode | i_sfty_release;
  assign o_pad_scl_oe = w_scl_oe & ~w_release;
  assign o_pad_sda_oe = w_sda_oe & ~w_release;

  // Static pad options
  assign o_pad_scl_pu_en = reg_pu[0];
  assign o_pad_sda_pu_en = reg_pu[1];
  assign o_pad_scl_hk_en = reg_hk[0];
  assign o_pad_sda_hk_en = reg_hk[1];
  assign o_pad_drv_sel   = reg_drv_sel;

  // Status in the core domain
  assign o_sts_role    = reg_role_sel;
  assign o_sts_scl_oe  = reg_role_sel & reg_oe[0];
  assign o_sts_sda_oe  = reg_role_sel ? reg_oe[1] : w_tgt_oe_core;
  assign o_sts_flt_dis = reg_flt_dis & (reg_role_sel | reg_was_ctrl | w_tgt_flt_sync & ~(i_tgt_en & i_tgt_clr));

  // Values for the second copy of the controller stage in m_i3c_sfty_dcls
  assign o_tap_drv = {reg_val, reg_oe, reg_pu, reg_hk};
  assign o_tap_set = {w_tgt_oe_core, reg_drv_sel, reg_role_sel, reg_i2c, reg_flt_dis, reg_was_ctrl};

endmodule
