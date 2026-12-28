/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-27
 * Description  : Clock domain crossing of the target core: every flop of the SCL domain and every
 *                synchronizer that m_i3c_tgt_core needs, so that m_i3c_tgt_core has one clock.
 *                CDC-003: receive FIFO, 4 entries, written on the SCL rising edge, Gray pointers.
 *                The memory is here, the read pointer comes from the core.
 *                CDC-004: transmit FIFO, 4 entries, read on the SCL falling edge. The memory is in
 *                the core. The read pointer jumps to the start point of the core at a load.
 *                CDC-005: event toggles, two flops; the edge detect is in the core.
 *                The live status for GETSTATUS crosses with a request and acknowledge toggle, so no
 *                byte is torn. The two error injection levels cross to the SCL domain.
 */
`timescale 1ns/1ps

module m_i3c_tgt_cdc #(
  // Parameter Description: 1 builds the target role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  localparam logic [31:0] LPARA_PTR_W   = 32'd3,
  localparam logic [31:0] LPARA_LVL_NUM = 32'd2,
  localparam logic [31:0] LPARA_EVT_NUM = 32'd12
) (
  // Clocks and resets
  input  wire             i_clk_core,
  input  wire             i_rst_n_core,
  input  wire             i_clk_scl,
  input  wire             i_rst_n_scl,

  // Received bytes, written by the SCL rising edge
  input  wire             i_rx_push,
  input  wire  [11:0]     i_rx_byte,

  // Receive crossing, core side: read pointer, entry at the pointer, Gray write pointer
  input  wire  [1:0]      i_rx_rptr,
  output logic [11:0]     o_rx_entry,
  output logic [2:0]      o_rx_wsync,

  // Bytes to send, taken by the SCL falling edge
  input  wire             i_tx_pop,
  input  wire             i_tx_load,
  output logic [8:0]      o_tx_byte,
  output logic            o_tx_empty,

  // Transmit crossing, core side: memory, start point, Gray write pointer, Gray read pointer
  input  wire  [3:0][8:0] i_tx_mem,
  input  wire  [2:0]      i_tx_base,
  input  wire  [2:0]      i_tx_wgray,
  output logic [2:0]      o_tx_rsync,

  // Events and levels of the SCL side
  input  wire  [11:0]     i_event_toggle,
  input  wire  [1:0]      i_tgt_hdr_mode,
  input  wire             i_tgt_busy,
  input  wire  [1:0]      i_tgt_sda,

  // The same in the core domain
  output logic [11:0]     o_evt_sync,
  output logic [1:0]      o_mode_sync,
  output logic            o_busy_sync,
  output logic [1:0]      o_val_sync,

  // Live status of the core: held copy, request toggle, acknowledge toggle
  input  wire  [16:0]     i_live,
  input  wire             i_live_req,
  output logic            o_live_ack_sync,

  // Live status, registered in the SCL domain
  output logic [7:0]      o_sts_vendor,
  output logic [1:0]      o_sts_act_mode,
  output logic [3:0]      o_sts_pend,
  output logic            o_sts_slept,
  output logic            o_sts_dly_nak,
  output logic            o_sts_acc_ok,

  // Error injection: levels of the core domain, and the same in the SCL domain
  input  wire             i_inj_par,
  input  wire             i_inj_hdr,
  output logic            o_inj_par_scl,
  output logic            o_inj_hdr_scl
);

  // The module is built only with the target role
  if (PARA_EN_TGT != 32'd0) begin : gen_tgt
    // Receive crossing
    logic [3:0][11:0] reg_rx_mem;
    logic [2:0]       reg_rx_wptr;
    logic [2:0]       w_rx_wptr_nxt;
    logic [2:0]       reg_rx_wgray;

    // Transmit crossing
    logic [2:0]       w_tx_wsync;
    logic [2:0]       reg_tx_rptr;
    logic [2:0]       w_tx_rptr_nxt;
    logic [2:0]       reg_tx_rgray;

    // Live status
    logic             w_live_req_scl;
    logic             reg_live_ack;
    logic [16:0]      reg_live_scl;

    // --------------------------------------------------------------------------------------------
    // Receive crossing, CDC-003
    // --------------------------------------------------------------------------------------------

    // Write side, SCL rising edge. The core reads faster than SCL writes, so it never fills up.
    assign w_rx_wptr_nxt = reg_rx_wptr + {2'b00, i_rx_push};

    // Memory and write pointer
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_rx_wr
      if (!i_rst_n_scl) begin
        reg_rx_mem   <= 48'd0;
        reg_rx_wptr  <= 3'd0;
        reg_rx_wgray <= 3'd0;
      end else if (i_rx_push) begin
        reg_rx_mem[reg_rx_wptr[1:0]] <= i_rx_byte;
        reg_rx_wptr                  <= w_rx_wptr_nxt;
        reg_rx_wgray                 <= w_rx_wptr_nxt ^ {1'b0, w_rx_wptr_nxt[2:1]};
      end
    end

    // Entry at the read pointer; it is stable before the synchronized write pointer passes it
    assign o_rx_entry = reg_rx_mem[i_rx_rptr];

    for (genvar b = 0; b < LPARA_PTR_W; b++) begin : gen_ptr_sync
      // Write pointer of the receive FIFO to the core
      m_vlsit_afifo_cell_sync u_sync_rx_wr (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (reg_rx_wgray[b]),
        .o_q         (o_rx_wsync[b])
      );

      // Write pointer of the transmit FIFO to the SCL domain
      m_vlsit_afifo_cell_sync u_sync_tx_wr (
        .i_clk_dst   (i_clk_scl),
        .i_rst_n_dst (i_rst_n_scl),
        .i_d         (i_tx_wgray[b]),
        .o_q         (w_tx_wsync[b])
      );

      // Read pointer of the transmit FIFO to the core
      m_vlsit_afifo_cell_sync u_sync_tx_rd (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (reg_tx_rgray[b]),
        .o_q         (o_tx_rsync[b])
      );
    end

    // --------------------------------------------------------------------------------------------
    // Transmit crossing, CDC-004
    // --------------------------------------------------------------------------------------------

    // Read side, SCL falling edge
    assign w_tx_rptr_nxt = i_tx_load ? i_tx_base : (reg_tx_rptr + {2'b00, i_tx_pop});

    // Read pointer
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_tx_rd
      if (!i_rst_n_scl) begin
        reg_tx_rptr  <= 3'd0;
        reg_tx_rgray <= 3'd0;
      end else begin
        reg_tx_rptr  <= w_tx_rptr_nxt;
        reg_tx_rgray <= w_tx_rptr_nxt ^ {1'b0, w_tx_rptr_nxt[2:1]};
      end
    end

    // Head of the FIFO
    assign o_tx_byte  = i_tx_mem[reg_tx_rptr[1:0]];
    assign o_tx_empty = (reg_tx_rgray == w_tx_wsync);

    // --------------------------------------------------------------------------------------------
    // Events and levels, CDC-005
    // --------------------------------------------------------------------------------------------

    for (genvar b = 0; b < LPARA_EVT_NUM; b++) begin : gen_evt_sync
      // One synchronizer for each toggle
      m_vlsit_afifo_cell_sync u_sync_evt (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_event_toggle[b]),
        .o_q         (o_evt_sync[b])
      );
    end

    // Levels that change slowly
    for (genvar b = 0; b < LPARA_LVL_NUM; b++) begin : gen_lvl_sync
      // HDR mode of the bus
      m_vlsit_afifo_cell_sync u_sync_mode (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_tgt_hdr_mode[b]),
        .o_q         (o_mode_sync[b])
      );

      // SDA value flops of the SCL side
      m_vlsit_afifo_cell_sync u_sync_val (
        .i_clk_dst   (i_clk_core),
        .i_rst_n_dst (i_rst_n_core),
        .i_d         (i_tgt_sda[b]),
        .o_q         (o_val_sync[b])
      );
    end

    // Target is addressed
    m_vlsit_afifo_cell_sync u_sync_busy (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (i_tgt_busy),
      .o_q         (o_busy_sync)
    );

    // --------------------------------------------------------------------------------------------
    // Live status for the SCL domain
    // --------------------------------------------------------------------------------------------

    // Request toggle to the SCL domain
    m_vlsit_afifo_cell_sync u_sync_live_req (
      .i_clk_dst   (i_clk_scl),
      .i_rst_n_dst (i_rst_n_scl),
      .i_d         (i_live_req),
      .o_q         (w_live_req_scl)
    );

    // Acknowledge toggle to the core
    m_vlsit_afifo_cell_sync u_sync_live_ack (
      .i_clk_dst   (i_clk_core),
      .i_rst_n_dst (i_rst_n_core),
      .i_d         (reg_live_ack),
      .o_q         (o_live_ack_sync)
    );

    // SCL side of the status
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_live_scl
      if (!i_rst_n_scl) begin
        reg_live_scl <= 17'd0;
        reg_live_ack <= 1'b0;
      end else begin
        reg_live_scl <= (w_live_req_scl ^ reg_live_ack) ? i_live : reg_live_scl;
        reg_live_ack <= w_live_req_scl;
      end
    end

    // Fields for u_tgt_ccc
    assign {o_sts_vendor, o_sts_act_mode, o_sts_pend, o_sts_slept, o_sts_dly_nak, o_sts_acc_ok} = reg_live_scl;

    // --------------------------------------------------------------------------------------------
    // Error injection levels to the SCL domain
    // --------------------------------------------------------------------------------------------

    // Parity of the SDR engine
    m_vlsit_afifo_cell_sync u_sync_inj_par (
      .i_clk_dst   (i_clk_scl),
      .i_rst_n_dst (i_rst_n_scl),
      .i_d         (i_inj_par),
      .o_q         (o_inj_par_scl)
    );

    // Parity and checksum of the HDR engine
    m_vlsit_afifo_cell_sync u_sync_inj_hdr (
      .i_clk_dst   (i_clk_scl),
      .i_rst_n_dst (i_rst_n_scl),
      .i_d         (i_inj_hdr),
      .o_q         (o_inj_hdr_scl)
    );
  end else begin : gen_no_tgt
    // Without the target role the outputs keep the idle value
    assign o_rx_entry      = 12'h0;
    assign o_rx_wsync      = 3'h0;
    assign o_tx_byte       = 9'h0;
    assign o_tx_empty      = 1'b0;
    assign o_tx_rsync      = 3'h0;
    assign o_evt_sync      = 12'h0;
    assign o_mode_sync     = 2'h0;
    assign o_busy_sync     = 1'b0;
    assign o_val_sync      = 2'h0;
    assign o_live_ack_sync = 1'b0;
    assign o_sts_vendor    = 8'h0;
    assign o_sts_act_mode  = 2'h0;
    assign o_sts_pend      = 4'h0;
    assign o_sts_slept     = 1'b0;
    assign o_sts_dly_nak   = 1'b0;
    assign o_sts_acc_ok    = 1'b0;
    assign o_inj_par_scl   = 1'b0;
    assign o_inj_hdr_scl   = 1'b0;
  end

endmodule
