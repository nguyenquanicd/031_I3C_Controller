/*
 * Project      : VLSIT_OPEN_IP_CORE
 * Author       : VLSI Technology (user)
 * AI Flow      : VLSIT RTL Generator AI Automation Flow
 * AI Flow Page : https://github.com/nguyenquanicd/VLSIT_RTL_Generator_AI_Model
 * Date         : 2026-12-23
 * Description  : Command code engine of the I3C target. Decodes the common command codes, answers
 *                the direct reads, takes the dynamic address and holds addresses, limits, enables.
 *                All state uses the SCL falling edge. Two flops use the SCL rising edge, because
 *                the assignment procedure samples SDA there (lost arbitration, assigned address).
 *                DP-005: the reply byte is ready before the falling edge that loads it.
 *                CDC-005: every change of o_ccc_event is one event for the core clock domain.
 *                CDC-006: the i_cfg_* inputs are quasi-static while the target is on.
 *                DEC-009: entry 0 of the identity holds the standby settings when they rule.
 *                o_ccc_event: 0 address, 1 group, 2 setting, 3 limit, 4 refused, 5 role accepted.
 */
`timescale 1ns/1ps

module m_i3c_tgt_ccc #(
  // Parameter Description: 1 builds the target role, 0 leaves the module empty.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_TGT = 32'd1,
  // Parameter Description: highest supported version, 0 = v1.0, 1 = v1.1.1, 2 = v1.2.
  // Parameter values: 0 to 2; default is 2.
  // Parameter unit: none
  parameter logic [31:0] PARA_MAX_VER = 32'd2,
  // Parameter Description: number of group addresses of each virtual target.
  // Parameter values: 0 to 4; default is 2.
  // Parameter unit: addresses
  parameter logic [31:0] PARA_GRP_NUM = 32'd2,
  // Parameter Description: number of virtual targets.
  // Parameter values: 1 to 4; default is 2.
  // Parameter unit: targets
  parameter logic [31:0] PARA_VTGT_NUM = 32'd2,
  // Parameter Description: 1 builds the acceptance of the controller role.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HANDOFF = 32'd1,
  // Parameter Description: 1 reports HDR-DDR when software enables it.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_DDR = 32'd1,
  // Parameter Description: 1 reports HDR-BT when software enables it.
  // Parameter values: 0 or 1; default is 1.
  // Parameter unit: none
  parameter logic [31:0] PARA_EN_HDR_BT = 32'd1,
  localparam logic [31:0] LPARA_VT_MAX    = 32'd4,
  localparam logic [31:0] LPARA_VT2       = 32'd2,
  localparam logic [31:0] LPARA_VT3       = 32'd3,
  localparam logic [31:0] LPARA_ENTAS     = 32'd2,
  localparam logic [31:0] LPARA_IDX_IBI   = 32'd2,
  localparam logic [31:0] LPARA_GRP_MAX   = 32'd16,
  localparam logic [31:0] LPARA_GRP_USED  = PARA_GRP_NUM * PARA_VTGT_NUM,
  localparam logic [31:0] LPARA_GRP_CAP   = (PARA_GRP_NUM > 32'd3) ? 32'd3 : PARA_GRP_NUM,
  localparam logic [31:0] LPARA_DAA_TAKE  = 32'd72,
  localparam logic [31:0] LPARA_RST_NONE  = 32'd15,
  localparam logic [31:0] LPARA_TESTPAT   = 32'hA55AA55A,
  localparam logic [31:0] LPARA_VTCAP1    = 32'h35,
  localparam logic [31:0] LPARA_ENDX_RST  = 32'h70,
  localparam logic [31:0] LPARA_ENDX_NO   = 32'd3,
  localparam logic [31:0] LPARA_LAST_B0   = 32'd0,
  localparam logic [31:0] LPARA_LAST_B1   = 32'd1,
  localparam logic [31:0] LPARA_LAST_B2   = 32'd2,
  localparam logic [31:0] LPARA_LAST_B3   = 32'd3,
  localparam logic [31:0] LPARA_LAST_B4   = 32'd4,
  localparam logic [31:0] LPARA_LAST_B5   = 32'd5
) (
  // Clock, reset and switch-off
  input  wire              i_clk_scl,
  input  wire              i_rst_n_scl,
  input  wire              i_tgt_clr,

  // Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them
  input  wire              i_ccc_valid,
  input  wire  [7:0]       i_ccc_byte,
  input  wire              i_ccc_start,
  input  wire  [2:0]       i_ccc_hdr,
  input  wire  [3:0]       i_ccc_dyn_hit,
  input  wire  [3:0]       i_ccc_sa_hit,
  input  wire  [15:0]      i_ccc_grp_hit,
  input  wire              i_ccc_rstart,
  input  wire              i_ccc_fresh,
  input  wire              i_ccc_stop,
  input  wire              i_ccc_hdr_on,
  input  wire              i_ccc_tx_pop,
  input  wire              i_ccc_tx_end,
  input  wire              i_ccc_err,
  input  wire              i_ccc_rst_patt,

  // Address assignment: one step for each SCL falling edge of the procedure
  input  wire              i_daa_step,
  input  wire              i_sda_pin,

  // Reply, acknowledge and state for u_tgt_sdr
  output logic [8:0]       o_ccc_tx_byte,
  output logic             o_ccc_ack,
  output logic             o_ccc_code_st,
  output logic             o_ccc_dir_st,
  output logic             o_ccc_sw,
  output logic [7:0]       o_ccc_code,
  output logic             o_daa_on,
  output logic             o_daa_low,
  output logic [5:0]       o_ccc_event,

  // Addresses, {valid, address}
  output logic [3:0][7:0]  o_dyn_addr,
  output logic [15:0][7:0] o_grp_addr,

  // Settings made by the controller
  output logic             o_ccc_ibi_on,
  output logic             o_ccc_crr_on,
  output logic             o_ccc_hj_on,
  output logic [1:0]       o_ccc_act_sts,
  output logic [3:0]       o_ccc_rst_act,
  output logic             o_ccc_escal,
  output logic [15:0]      o_ccc_mrl,
  output logic [15:0]      o_ccc_mwl,
  output logic             o_ccc_acc_nak,
  output logic             o_ccc_end_crc,

  // Identity of the virtual targets
  input  wire  [3:0]       i_cfg_ent_on,
  input  wire  [3:0]       i_cfg_sa_vld,
  input  wire  [3:0][6:0]  i_cfg_sa,
  input  wire  [3:0][47:0] i_cfg_pid,
  input  wire  [3:0][7:0]  i_cfg_bcr,
  input  wire  [3:0][7:0]  i_cfg_dcr,

  // Options of the target
  input  wire  [7:0]       i_cfg_per_time,
  input  wire  [7:0]       i_cfg_chip_time,
  input  wire  [2:0]       i_cfg_gcap1,
  input  wire  [3:0]       i_cfg_gcap2,
  input  wire              i_cfg_sc_on,
  input  wire              i_cfg_daa_ent,
  input  wire              i_cfg_daa_dasa,
  input  wire              i_cfg_daa_aasa,
  input  wire              i_cfg_rst_chip,
  input  wire              i_cfg_clr_da,
  input  wire              i_daa_ok,
  input  wire              i_da_pre_toggle,
  input  wire  [6:0]       i_da_pre_addr,
  input  wire  [15:0]      i_cfg_mrl,
  input  wire  [15:0]      i_cfg_mwl,
  input  wire  [7:0]       i_cfg_ibi_len,
  input  wire  [15:0]      i_cfg_turn,
  input  wire  [2:0]       i_cfg_rd_max,
  input  wire  [2:0]       i_cfg_wr_max,
  input  wire              i_cfg_ddr_en,
  input  wire              i_cfg_bt_en,
  input  wire  [1:0]       i_cfg_ver_eff,

  // Live status, already in the SCL domain
  input  wire  [7:0]       i_sts_vendor,
  input  wire  [1:0]       i_sts_act_mode,
  input  wire  [3:0]       i_sts_pend,
  input  wire              i_sts_slept,
  input  wire              i_sts_dly_nak,
  input  wire              i_sts_acc_ok
);

  // The module is built only with the target role
  if (PARA_EN_TGT != 32'd0) begin : gen_tgt
    // States of the command engine
    typedef enum logic [2:0] {
      ENUM_ST_TCCC_IDLE  = 3'd0,
      ENUM_ST_TCCC_CODE  = 3'd1,
      ENUM_ST_TCCC_DEFB  = 3'd2,
      ENUM_ST_TCCC_DATA  = 3'd3,
      ENUM_ST_TCCC_DIR   = 3'd4,
      ENUM_ST_TCCC_REPLY = 3'd5,
      ENUM_ST_TCCC_DAA   = 3'd6
    } fsm_tccc_type_def;

    // Command codes, B = broadcast, D = direct
    typedef enum logic [7:0] {
      ENUM_CCC_B_ENEC    = 8'h00,
      ENUM_CCC_B_DISEC   = 8'h01,
      ENUM_CCC_B_RSTDAA  = 8'h06,
      ENUM_CCC_B_ENTDAA  = 8'h07,
      ENUM_CCC_B_DEFTGTS = 8'h08,
      ENUM_CCC_B_SETMWL  = 8'h09,
      ENUM_CCC_B_SETMRL  = 8'h0A,
      ENUM_CCC_B_SETBUS  = 8'h0C,
      ENUM_CCC_B_ENDXFER = 8'h12,
      ENUM_CCC_B_SETAASA = 8'h29,
      ENUM_CCC_B_RSTACT  = 8'h2A,
      ENUM_CCC_B_DEFGRPA = 8'h2B,
      ENUM_CCC_B_RSTGRPA = 8'h2C,
      ENUM_CCC_D_ENEC    = 8'h80,
      ENUM_CCC_D_DISEC   = 8'h81,
      ENUM_CCC_D_ENTAS0  = 8'h82,
      ENUM_CCC_D_ENTAS1  = 8'h83,
      ENUM_CCC_D_ENTAS2  = 8'h84,
      ENUM_CCC_D_ENTAS3  = 8'h85,
      ENUM_CCC_D_RSTDAA  = 8'h86,
      ENUM_CCC_D_SETDASA = 8'h87,
      ENUM_CCC_D_SETNEW  = 8'h88,
      ENUM_CCC_D_SETMWL  = 8'h89,
      ENUM_CCC_D_SETMRL  = 8'h8A,
      ENUM_CCC_D_GETMWL  = 8'h8B,
      ENUM_CCC_D_GETMRL  = 8'h8C,
      ENUM_CCC_D_GETPID  = 8'h8D,
      ENUM_CCC_D_GETBCR  = 8'h8E,
      ENUM_CCC_D_GETDCR  = 8'h8F,
      ENUM_CCC_D_GETSTAT = 8'h90,
      ENUM_CCC_D_GETACCR = 8'h91,
      ENUM_CCC_D_ENDXFER = 8'h92,
      ENUM_CCC_D_GETMXDS = 8'h94,
      ENUM_CCC_D_GETCAPS = 8'h95,
      ENUM_CCC_D_RSTACT  = 8'h9A,
      ENUM_CCC_D_SETGRPA = 8'h9B,
      ENUM_CCC_D_RSTGRPA = 8'h9C
    } ccc_code_type_def;

    // Defining bytes
    typedef enum logic [7:0] {
      ENUM_DEFB_ZERO     = 8'h00,
      ENUM_DEFB_PER      = 8'h01,
      ENUM_DEFB_CHIP     = 8'h02,
      ENUM_DEFB_VTDET    = 8'h04,
      ENUM_DEFB_TESTPAT  = 8'h5A,
      ENUM_DEFB_PER_TM   = 8'h81,
      ENUM_DEFB_CHIP_TM  = 8'h82,
      ENUM_DEFB_VT_FLAG  = 8'h84,
      ENUM_DEFB_CR       = 8'h91,
      ENUM_DEFB_VTCAPS   = 8'h93,
      ENUM_DEFB_CONFIRM  = 8'hAA,
      ENUM_DEFB_SETUP    = 8'hF7
    } ccc_defb_type_def;

    // Command engine
    fsm_tccc_type_def reg_fsm_tccc_current_state;
    fsm_tccc_type_def w_fsm_tccc_nxt_state;
    fsm_tccc_type_def w_step_state;
    fsm_tccc_type_def w_code_state;
    logic             w_to_idle;
    logic             w_hdr_7e_w;
    logic             reg_hdr_7e;
    logic             w_in_code;
    logic             w_in_dir;
    logic             w_in_data;
    logic             w_in_daa;

    // Code decoder
    logic [1:0]  w_ver;
    logic        w_v11;
    ccc_code_type_def w_code;
    ccc_defb_type_def w_defb;
    logic [7:0]  reg_code;
    logic        reg_is_sw;
    logic [7:0]  reg_defb;
    logic        reg_defb_vld;
    logic        w_need_defb;
    logic        w_has_param;
    logic        w_is_sw;
    logic        w_defb_std;
    logic        w_defb_cr;
    logic        w_get_ok;
    logic        w_set_ok;
    logic        w_grp_ok;
    logic        w_dasa_ok;
    logic        reg_get_ok;
    logic        reg_set_ok;
    logic        reg_grp_ok;
    logic        reg_dasa_ok;
    logic        w_get_now;
    logic        w_set_now;

    // Decoded code register
    logic        reg_is_ent;
    logic        reg_is_getaccr;
    logic        reg_is_setgrp;
    logic        reg_is_rstgrp;
    logic        reg_is_rstda;
    logic        reg_is_rstact_b;
    logic        reg_is_rstact_d;
    logic        reg_is_events;
    logic        reg_is_newda;
    logic        reg_is_mwl;
    logic        reg_is_mrl;
    logic        reg_is_endx;
    logic        w_byte_ent;

    // Header of a direct command
    logic        w_rnw;
    logic        w_dyn_own;
    logic        w_dir_set;
    logic        w_dir_sa;
    logic        w_dir_ack;
    logic        reg_ack_rd;
    logic        reg_ack_wr;
    logic        reg_ack_set;
    logic        w_dir_wr;
    logic [3:0]  w_hit_any;
    logic [1:0]  w_hit_vt;
    logic [1:0]  reg_vt;
    logic [1:0]  w_sel_vt;
    logic [2:0]  reg_idx;

    // Actions
    logic        w_code_now;
    logic        w_defb_now;
    logic        w_act_b_rstdaa;
    logic        w_act_b_aasa;
    logic        w_act_b_rstgrp;
    logic        w_act_ent;
    logic        w_act_events;
    logic        w_act_mwl;
    logic        w_act_mrl;
    logic        w_act_ibi;
    logic        w_act_hi;
    logic        w_act_newda;
    logic        w_act_setgrp;
    logic        w_act_rstact;
    logic [3:0]  w_rstact_val;
    logic        w_act_vtdet;
    logic        w_act_endx_new;
    logic        w_act_endx_go;
    logic        w_rst_clr;
    logic        w_sts_done;
    logic [5:0]  w_event;
    logic [5:0]  reg_event;

    // State that the controller sets
    logic        reg_ibi_on;
    logic        reg_crr_on;
    logic        reg_hj_on;
    logic [1:0]  reg_act_sts;
    logic [3:0]  reg_rst_act;
    logic        reg_escal;
    logic        reg_vtdet;
    logic        reg_perr;
    logic [7:0]  reg_hi;
    logic        reg_mrl_vld;
    logic        reg_mwl_vld;
    logic        reg_ibi_vld;
    logic [15:0] reg_mrl;
    logic [15:0] reg_mwl;
    logic [7:0]  reg_ibi_len;
    logic [7:0]  reg_endx_new;
    logic [7:0]  reg_endx;
    logic        reg_acc_nak;

    // Addresses
    logic [3:0]  w_da_vld;
    logic [3:0]  w_da_need;
    logic [3:0]  w_da_set;
    logic [3:0]  w_da_clr;
    logic [3:0]  w_vt_full;

    // Assignment procedure
    logic        reg_daa_on;
    logic [6:0]  reg_daa_cnt;
    logic [1:0]  w_daa_vt;
    logic [3:0]  w_daa_1h;
    logic [LPARA_VT_MAX-1:0][63:0] w_daa_word;
    logic [LPARA_VT_MAX-1:0] w_daa_wbit;
    logic        w_daa_bit;
    logic        reg_daa_bit;
    logic        reg_daa_sent1;
    logic        reg_daa_lost;
    logic [7:0]  reg_daa_sh;
    logic        w_da_par_ok;
    logic        w_daa_take;
    logic        w_daa_done;

    // Reply select
    logic [15:0] w_mrl;
    logic [15:0] w_mwl;
    logic [7:0]  w_ibi_len;
    logic [7:0]  w_bcr;
    logic [7:0]  w_dcr;
    logic [47:0] w_pid;
    logic [6:0]  w_own_da;
    logic        w_ddr;
    logic        w_bt;
    logic [7:0]  w_getcap1;
    logic [7:0]  w_getcap2;
    logic [7:0]  w_getcap3;
    logic [7:0]  w_rst_reply;
    logic        w_rst_get_ok;
    logic [47:0] w_caps_vec;
    logic [2:0]  w_caps_last;
    logic [2:0]  w_last;
    logic [7:0]  w_byte;
    logic [8:0]  reg_byte;

    // Effective version: the setting, limited by the parameter
    assign w_ver = (i_cfg_ver_eff > PARA_MAX_VER[1:0]) ? PARA_MAX_VER[1:0] : i_cfg_ver_eff;
    assign w_v11 = |w_ver;

    // State flags
    assign w_in_code = (reg_fsm_tccc_current_state == ENUM_ST_TCCC_CODE);
    assign w_in_dir  = (reg_fsm_tccc_current_state == ENUM_ST_TCCC_DIR);
    assign w_in_data = (reg_fsm_tccc_current_state == ENUM_ST_TCCC_DATA);
    assign w_in_daa  = (reg_fsm_tccc_current_state == ENUM_ST_TCCC_DAA);

    // A write header to 7'h7E ends a command and opens the next one. It is ignored in the
    // assignment
    // procedure, where only a STOP helps (TE4).
    assign w_hdr_7e_w = i_ccc_start & i_ccc_hdr[0] & ~i_ccc_hdr[2] & ~reg_daa_on & ~i_ccc_hdr_on;
    assign w_to_idle  = i_tgt_clr | (i_ccc_stop & ~i_ccc_hdr_on) | w_hdr_7e_w;

    // Arriving code, stored defining byte, and the moments in which each of them arrives
    assign w_code     = ccc_code_type_def'(i_ccc_byte);
    assign w_defb     = ccc_defb_type_def'(reg_defb);
    assign w_code_now = w_in_code & i_ccc_valid;
    assign w_defb_now = (reg_fsm_tccc_current_state == ENUM_ST_TCCC_DEFB) & i_ccc_valid;

    // Format of the command, decoded while its code arrives: mandatory defining byte, broadcast
    // data,
    // data for software
    always_comb begin : p_com_format
      w_need_defb = 1'b0;
      w_has_param = 1'b0;
      w_is_sw     = 1'b0;
      case (w_code)
        ENUM_CCC_B_ENEC, ENUM_CCC_B_DISEC, ENUM_CCC_B_SETMWL, ENUM_CCC_B_SETMRL: begin
          w_has_param = 1'b1;
        end
        ENUM_CCC_B_DEFTGTS: begin
          w_has_param = 1'b1;
          w_is_sw     = 1'b1;
        end
        ENUM_CCC_B_SETBUS, ENUM_CCC_B_DEFGRPA: begin
          w_has_param = w_v11;
          w_is_sw     = w_v11;
        end
        ENUM_CCC_B_ENDXFER, ENUM_CCC_B_RSTACT, ENUM_CCC_D_ENDXFER, ENUM_CCC_D_RSTACT: begin
          w_need_defb = w_v11;
        end
        default: begin
          w_need_defb = 1'b0;
        end
      endcase
    end

    // State after the command code: defining byte, direct header, data, assignment, or no more
    // bytes
    always_comb begin : p_com_code_state
      w_code_state = ENUM_ST_TCCC_IDLE;
      casez ({w_need_defb, i_ccc_byte[7], w_has_param, (i_ccc_byte == ENUM_CCC_B_ENTDAA) & (|w_da_need)})
        4'b1???: w_code_state = ENUM_ST_TCCC_DEFB;
        4'b01??: w_code_state = ENUM_ST_TCCC_DIR;
        4'b001?: w_code_state = ENUM_ST_TCCC_DATA;
        4'b0001: w_code_state = ENUM_ST_TCCC_DAA;
        default: w_code_state = ENUM_ST_TCCC_IDLE;
      endcase
    end

    // Next state without the global control
    always_comb begin : p_com_step
      w_step_state = reg_fsm_tccc_current_state;
      case (reg_fsm_tccc_current_state)
        ENUM_ST_TCCC_IDLE: begin
          if (reg_hdr_7e)
            w_step_state = ENUM_ST_TCCC_CODE;
        end
        ENUM_ST_TCCC_CODE: begin
          if (i_ccc_valid)
            w_step_state = w_code_state;
        end
        ENUM_ST_TCCC_DEFB: begin
          if (i_ccc_valid)
            w_step_state = reg_code[7] ? ENUM_ST_TCCC_DIR : ENUM_ST_TCCC_DATA;
        end
        ENUM_ST_TCCC_DATA: begin
          // The data of a direct write is followed by the header of the next target
          if (i_ccc_rstart)
            w_step_state = reg_code[7] ? ENUM_ST_TCCC_DIR : ENUM_ST_TCCC_IDLE;
        end
        ENUM_ST_TCCC_DIR: begin
          if (i_ccc_start & w_dir_ack)
            w_step_state = w_rnw ? ENUM_ST_TCCC_REPLY : ENUM_ST_TCCC_DATA;
        end
        ENUM_ST_TCCC_REPLY: begin
          // The controller may also end the reply early with a repeated START
          if (i_ccc_tx_end | i_ccc_rstart)
            w_step_state = ENUM_ST_TCCC_DIR;
        end
        ENUM_ST_TCCC_DAA: begin
          // Left after the last address, or after a header that is not 7'h7E with read (TE4)
          if (w_daa_done | (i_ccc_start & ~(i_ccc_hdr[0] & w_rnw)))
            w_step_state = ENUM_ST_TCCC_IDLE;
        end
        default: begin
          w_step_state = ENUM_ST_TCCC_IDLE;
        end
      endcase
    end

    // Global control: a STOP, a new 7'h7E header or the switch-off ends every command
    assign w_fsm_tccc_nxt_state = w_to_idle ? ENUM_ST_TCCC_IDLE : w_step_state;

    // State register
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_state
      if (!i_rst_n_scl)
        reg_fsm_tccc_current_state <= ENUM_ST_TCCC_IDLE;
      else
        reg_fsm_tccc_current_state <= w_fsm_tccc_nxt_state;
    end

    // Command registers. The flag of the 7'h7E header lives for the acknowledge bit only. A byte
    // that
    // arrives in the direct state is the optional defining byte of a read command.
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_code
      if (!i_rst_n_scl) begin
        reg_hdr_7e   <= 1'b0;
        reg_code     <= 8'd0;
        reg_is_sw    <= 1'b0;
        reg_defb     <= 8'd0;
        reg_defb_vld <= 1'b0;
        reg_vt       <= 2'd0;
        reg_idx      <= 3'd0;
      end else begin
        reg_hdr_7e   <= w_hdr_7e_w & ~i_tgt_clr;
        reg_code     <= w_code_now ? i_ccc_byte : reg_code;
        reg_is_sw    <= w_code_now ? w_is_sw : reg_is_sw;
        reg_defb     <= (w_defb_now | (w_in_dir & i_ccc_valid)) ? i_ccc_byte : reg_defb;
        reg_defb_vld <= ~w_code_now & (reg_defb_vld | w_defb_now | (w_in_dir & i_ccc_valid));
        reg_vt       <= (w_in_dir & i_ccc_start) ? w_hit_vt : reg_vt;
        reg_idx      <= (i_ccc_rstart | w_code_now | w_defb_now)
                        ? 3'd0
                        : (reg_idx + {2'b00, i_ccc_tx_pop | (w_in_data & i_ccc_valid & ~(&reg_idx))});
      end
    end

    // Defining byte classes: absent or 0x00, and the handoff byte of a device with a standby role
    assign w_defb_std = ~reg_defb_vld | (w_defb == ENUM_DEFB_ZERO);
    assign w_defb_cr  = reg_defb_vld & (w_defb == ENUM_DEFB_CR) & i_cfg_sc_on;

    // Decoded code. The code register changes at least eight SCL periods before the first use of a
    // decoded flag, so the flags are registered (section 13.1)
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_decode
      if (!i_rst_n_scl) begin
        reg_is_ent      <= 1'b0;
        reg_is_getaccr  <= 1'b0;
        reg_is_setgrp   <= 1'b0;
        reg_is_rstgrp   <= 1'b0;
        reg_is_rstda    <= 1'b0;
        reg_is_rstact_b <= 1'b0;
        reg_is_rstact_d <= 1'b0;
        reg_is_events   <= 1'b0;
        reg_is_newda    <= 1'b0;
        reg_is_mwl      <= 1'b0;
        reg_is_mrl      <= 1'b0;
        reg_is_endx     <= 1'b0;
      end else begin
        reg_is_ent      <= (reg_code == ENUM_CCC_D_ENTAS0) | (reg_code == ENUM_CCC_D_ENTAS1)
                           | (reg_code == ENUM_CCC_D_ENTAS2) | (reg_code == ENUM_CCC_D_ENTAS3);
        reg_is_getaccr  <= (reg_code == ENUM_CCC_D_GETACCR) & (PARA_EN_HANDOFF != 32'd0);
        reg_is_setgrp   <= (reg_code == ENUM_CCC_D_SETGRPA) & w_v11;
        reg_is_rstgrp   <= (reg_code == ENUM_CCC_D_RSTGRPA);
        reg_is_rstda    <= (reg_code == ENUM_CCC_D_RSTDAA);
        reg_is_rstact_b <= (reg_code == ENUM_CCC_B_RSTACT);
        reg_is_rstact_d <= (reg_code == ENUM_CCC_D_RSTACT);
        reg_is_events   <= (reg_code[6:1] == 6'd0);
        reg_is_newda    <= (reg_code == ENUM_CCC_D_SETDASA) | (reg_code == ENUM_CCC_D_SETNEW);
        reg_is_mwl      <= (reg_code == ENUM_CCC_B_SETMWL) | (reg_code == ENUM_CCC_D_SETMWL);
        reg_is_mrl      <= (reg_code == ENUM_CCC_B_SETMRL) | (reg_code == ENUM_CCC_D_SETMRL);
        reg_is_endx     <= (reg_code == ENUM_CCC_B_ENDXFER) | (reg_code == ENUM_CCC_D_ENDXFER);
      end
    end

    // Forms of a direct command that are supported: read, write to the own address, write to a
    // group,
    // write to the static address. Conditions on the addressed target are added at the header.
    always_comb begin : p_com_support
      w_get_ok  = 1'b0;
      w_set_ok  = 1'b0;
      w_grp_ok  = 1'b0;
      w_dasa_ok = 1'b0;
      case (reg_code)
        ENUM_CCC_D_ENEC, ENUM_CCC_D_DISEC, ENUM_CCC_D_ENTAS0, ENUM_CCC_D_ENTAS1,
        ENUM_CCC_D_ENTAS2, ENUM_CCC_D_ENTAS3, ENUM_CCC_D_SETMWL, ENUM_CCC_D_SETMRL: begin
          w_set_ok = 1'b1;
          w_grp_ok = 1'b1;
        end
        ENUM_CCC_D_RSTDAA: begin
          w_set_ok = ~w_v11;
        end
        ENUM_CCC_D_SETDASA: begin
          w_dasa_ok = i_cfg_daa_dasa;
        end
        ENUM_CCC_D_SETNEW: begin
          w_set_ok = 1'b1;
        end
        ENUM_CCC_D_GETMWL, ENUM_CCC_D_GETMRL, ENUM_CCC_D_GETPID, ENUM_CCC_D_GETBCR,
        ENUM_CCC_D_GETDCR: begin
          w_get_ok = 1'b1;
        end
        ENUM_CCC_D_GETSTAT, ENUM_CCC_D_GETMXDS: begin
          w_get_ok = w_defb_std | (w_defb_cr & w_v11);
        end
        ENUM_CCC_D_GETCAPS: begin
          w_get_ok = w_defb_std | (w_v11 & (w_defb_cr | (w_defb == ENUM_DEFB_VTCAPS)
                                            | (w_defb == ENUM_DEFB_TESTPAT)));
        end
        ENUM_CCC_D_ENDXFER: begin
          w_get_ok = w_v11 & ((w_defb == ENUM_DEFB_SETUP) | (w_defb == ENUM_DEFB_CONFIRM));
          w_set_ok = w_v11 & ((w_defb == ENUM_DEFB_SETUP) | (w_defb == ENUM_DEFB_CONFIRM));
          w_grp_ok = w_v11 & ((w_defb == ENUM_DEFB_SETUP) | (w_defb == ENUM_DEFB_CONFIRM));
        end
        ENUM_CCC_D_RSTACT: begin
          w_get_ok = w_v11 & w_rst_get_ok;
          w_set_ok = w_v11 & ((w_defb == ENUM_DEFB_ZERO) | (w_defb == ENUM_DEFB_PER)
                              | ((w_defb == ENUM_DEFB_CHIP) & i_cfg_rst_chip)
                              | (w_defb == ENUM_DEFB_VTDET));
        end
        ENUM_CCC_D_RSTGRPA: begin
          w_set_ok = w_v11 & (LPARA_GRP_USED != 32'd0);
          w_grp_ok = w_v11;
        end
        default: begin
          w_get_ok = 1'b0;
        end
      endcase
    end

    // The defining byte is also stored at least eight SCL periods before the header that needs it
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_support
      if (!i_rst_n_scl) begin
        reg_get_ok  <= 1'b0;
        reg_set_ok  <= 1'b0;
        reg_grp_ok  <= 1'b0;
        reg_dasa_ok <= 1'b0;
      end else begin
        reg_get_ok  <= w_get_ok;
        reg_set_ok  <= w_set_ok;
        reg_grp_ok  <= w_grp_ok;
        reg_dasa_ok <= w_dasa_ok;
      end
    end

    // The role is only accepted by target 0, and a group address needs a free entry
    assign w_get_now = reg_get_ok | (reg_is_getaccr & i_sts_acc_ok & (w_hit_vt == 2'd0));
    assign w_set_now = reg_set_ok | (reg_is_setgrp & ~w_vt_full[w_hit_vt]);

    // Virtual target of the header, the lowest match counts
    assign w_hit_any = i_ccc_dyn_hit | i_ccc_sa_hit;

    // Number of that target
    always_comb begin : p_com_hit_vt
      w_hit_vt = 2'd0;
      casez (w_hit_any)
        4'b???1: w_hit_vt = 2'd0;
        4'b??10: w_hit_vt = 2'd1;
        4'b?100: w_hit_vt = LPARA_VT2[1:0];
        4'b1000: w_hit_vt = LPARA_VT3[1:0];
        default: w_hit_vt = 2'd0;
      endcase
    end

    // Acknowledge of a direct command, and of 7'h7E with read in the assignment procedure. An
    // illegal
    // form is refused (TE5).
    assign w_rnw     = i_ccc_hdr[2];
    assign w_dyn_own = i_ccc_hdr[1];
    assign w_dir_set = w_dyn_own ? w_set_now : ((|i_ccc_grp_hit) & reg_grp_ok);
    assign w_dir_sa  = ~w_dyn_own & (|i_ccc_sa_hit) & reg_dasa_ok;

    // The match is known with the seventh address bit. The answers for both directions are taken
    // with
    // the rising edge of the last bit, which selects one of them
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_ack_rise
      if (!i_rst_n_scl) begin
        reg_ack_rd  <= 1'b0;
        reg_ack_wr  <= 1'b0;
        reg_ack_set <= 1'b0;
      end else begin
        reg_ack_rd  <= w_dyn_own & w_get_now;
        reg_ack_wr  <= w_dir_set | w_dir_sa;
        reg_ack_set <= w_dir_set;
      end
    end

    // Answer to this header
    assign w_dir_ack = w_rnw ? reg_ack_rd : reg_ack_wr;

    // Accepted write to a dynamic or group address
    assign w_dir_wr  = w_in_dir & i_ccc_start & ~w_rnw & reg_ack_set;

    // Acknowledge for u_tgt_sdr
    assign o_ccc_ack = (w_in_dir & w_dir_ack) | (w_in_daa & i_ccc_hdr[0] & w_rnw);

    // Broadcast actions without data
    assign w_act_b_rstdaa = w_code_now & (i_ccc_byte == ENUM_CCC_B_RSTDAA);
    assign w_act_b_aasa   = w_code_now & (i_ccc_byte == ENUM_CCC_B_SETAASA) & i_cfg_daa_aasa;
    assign w_act_b_rstgrp = w_code_now & (i_ccc_byte == ENUM_CCC_B_RSTGRPA) & w_v11;

    // Activity state 0 to 3: broadcast codes 0x02 to 0x05, direct codes 0x82 to 0x85
    assign w_byte_ent = (i_ccc_byte == {1'b0, ENUM_CCC_D_ENTAS0[6:0]})
                        | (i_ccc_byte == {1'b0, ENUM_CCC_D_ENTAS1[6:0]})
                        | (i_ccc_byte == {1'b0, ENUM_CCC_D_ENTAS2[6:0]})
                        | (i_ccc_byte == {1'b0, ENUM_CCC_D_ENTAS3[6:0]});

    // Entry: broadcast with the code, direct with the accepted header
    assign w_act_ent = (w_code_now & w_byte_ent) | (w_dir_wr & reg_is_ent);

    // Actions with data. The first byte of a limit waits in a register until the second one
    // arrives.
    assign w_act_events = w_in_data & i_ccc_valid & reg_is_events & (reg_idx == 3'd0);
    assign w_act_hi     = w_in_data & i_ccc_valid & (reg_idx == 3'd0);

    // Second byte of the write limit
    assign w_act_mwl    = w_in_data & i_ccc_valid & (reg_idx == 3'd1) & reg_is_mwl;

    // Second byte of the read limit
    assign w_act_mrl    = w_in_data & i_ccc_valid & (reg_idx == 3'd1) & reg_is_mrl;

    // Third byte: longest payload of an interrupt
    assign w_act_ibi    = w_in_data & i_ccc_valid & (reg_idx == LPARA_IDX_IBI[2:0]) & reg_is_mrl;

    // New address, a member of a group
    assign w_act_newda  = w_act_hi & reg_is_newda;
    assign w_act_setgrp = w_act_hi & reg_is_setgrp;

    // Reset action: broadcast at the defining byte, direct at the accepted write header
    assign w_act_rstact = (w_defb_now & reg_is_rstact_b
                           & ((i_ccc_byte == ENUM_DEFB_ZERO) | (i_ccc_byte == ENUM_DEFB_PER)
                              | ((i_ccc_byte == ENUM_DEFB_CHIP) & i_cfg_rst_chip)))
                          | (w_dir_wr & reg_is_rstact_d);

    // Action of the command
    assign w_rstact_val = w_in_dir ? reg_defb[3:0] : i_ccc_byte[3:0];
    assign w_act_vtdet  = w_act_rstact & (w_rstact_val == ENUM_DEFB_VTDET[3:0]);

    // Early end of a data transfer: set-up value, then its confirmation
    assign w_act_endx_new = w_act_hi & (w_defb == ENUM_DEFB_SETUP) & reg_is_endx;

    // Confirmation: the prepared value becomes active
    assign w_act_endx_go  = w_act_hi & (w_defb == ENUM_DEFB_CONFIRM) & (i_ccc_byte == ENUM_DEFB_CONFIRM)
                            & reg_is_endx;

    // A target reset with a reset action removes the addresses when the setting asks for it
    assign w_rst_clr = i_ccc_rst_patt & i_cfg_clr_da & (reg_rst_act != ENUM_DEFB_ZERO[3:0])
                       & (reg_rst_act != ENUM_DEFB_VTDET[3:0]);

    // Complete read of the device status
    assign w_sts_done = i_ccc_tx_end & (reg_fsm_tccc_current_state == ENUM_ST_TCCC_REPLY)
                           & (reg_code == ENUM_CCC_D_GETSTAT);

    // Enables, activity state and reset action. The reset action lives until the next START that is
    // not repeated. The first pattern without an action arms the escalation to a whole-chip reset.
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_settings
      if (!i_rst_n_scl) begin
        reg_ibi_on  <= 1'b1;
        reg_crr_on  <= 1'b1;
        reg_hj_on   <= 1'b1;
        reg_act_sts <= 2'd0;
        reg_rst_act <= LPARA_RST_NONE[3:0];
        reg_escal   <= 1'b0;
        reg_vtdet   <= 1'b0;
        reg_perr    <= 1'b0;
      end else if (i_tgt_clr) begin
        reg_ibi_on  <= 1'b1;
        reg_crr_on  <= 1'b1;
        reg_hj_on   <= 1'b1;
        reg_act_sts <= 2'd0;
        reg_rst_act <= LPARA_RST_NONE[3:0];
        reg_escal   <= 1'b0;
        reg_vtdet   <= 1'b0;
        reg_perr    <= 1'b0;
      end else begin
        reg_ibi_on  <= (w_act_events & i_ccc_byte[0]) ? ~reg_code[0] : reg_ibi_on;
        reg_crr_on  <= (w_act_events & i_ccc_byte[1]) ? ~reg_code[0] : reg_crr_on;
        reg_hj_on   <= (w_act_events & i_ccc_byte[3]) ? ~reg_code[0] : reg_hj_on;
        reg_act_sts <= w_act_ent ? ((w_in_code ? i_ccc_byte[1:0] : reg_code[1:0]) - LPARA_ENTAS[1:0]) : reg_act_sts;
        reg_rst_act <= i_ccc_fresh ? LPARA_RST_NONE[3:0] : (w_act_rstact ? w_rstact_val : reg_rst_act);
        reg_escal   <= ~w_act_rstact & ~w_sts_done
                       & (reg_escal | (i_ccc_rst_patt & (reg_rst_act == LPARA_RST_NONE[3:0])));
        reg_vtdet   <= (reg_vtdet | w_act_vtdet)
                       & ~(w_act_rstact & (w_rstact_val == ENUM_DEFB_ZERO[3:0]));
        reg_perr    <= (reg_perr & ~w_sts_done) | i_ccc_err;
      end
    end

    // Limits. Until the controller sets a limit, the software value is reported.
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_limits
      if (!i_rst_n_scl) begin
        reg_hi       <= 8'd0;
        reg_mwl_vld  <= 1'b0;
        reg_mrl_vld  <= 1'b0;
        reg_ibi_vld  <= 1'b0;
        reg_mwl      <= 16'd0;
        reg_mrl      <= 16'd0;
        reg_ibi_len  <= 8'd0;
        reg_endx_new <= LPARA_ENDX_RST[7:0];
        reg_endx     <= LPARA_ENDX_RST[7:0];
        reg_acc_nak  <= 1'b0;
      end else begin
        reg_hi       <= w_act_hi ? i_ccc_byte : reg_hi;
        reg_mwl_vld  <= ~i_tgt_clr & (reg_mwl_vld | w_act_mwl);
        reg_mrl_vld  <= ~i_tgt_clr & (reg_mrl_vld | w_act_mrl);
        reg_ibi_vld  <= ~i_tgt_clr & (reg_ibi_vld | w_act_ibi);
        reg_mwl      <= w_act_mwl ? {reg_hi, i_ccc_byte} : reg_mwl;
        reg_mrl      <= w_act_mrl ? {reg_hi, i_ccc_byte} : reg_mrl;
        reg_ibi_len  <= w_act_ibi ? i_ccc_byte : reg_ibi_len;
        // Early end and refusal of a DDR write are not supported, so their disable bits stay 1
        reg_endx_new <= w_act_endx_new ? {i_ccc_byte[7:6], 2'b11, 4'd0} : reg_endx_new;
        reg_endx     <= i_tgt_clr ? LPARA_ENDX_RST[7:0] : (w_act_endx_go ? reg_endx_new : reg_endx);
        reg_acc_nak  <= w_event[4] ? (reg_code == ENUM_CCC_D_GETACCR) : reg_acc_nak;
      end
    end

    // Events for the core
    assign w_event[0] = (|w_da_set) | (|(w_da_clr & w_da_vld));
    assign w_event[1] = w_act_setgrp | w_act_b_rstgrp | (w_dir_wr & reg_is_rstgrp);
    assign w_event[2] = w_act_events | w_act_ent | w_act_rstact | w_act_endx_go;
    assign w_event[3] = w_act_mwl | w_act_mrl;
    assign w_event[4] = w_in_dir & i_ccc_start & w_dyn_own & ~w_dir_ack;
    assign w_event[5] = i_ccc_tx_end & (reg_fsm_tccc_current_state == ENUM_ST_TCCC_REPLY)
                        & (reg_code == ENUM_CCC_D_GETACCR);

    // Event toggles
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_event
      if (!i_rst_n_scl)
        reg_event <= 6'd0;
      else
        reg_event <= reg_event ^ w_event;
    end

    // Dynamic addresses, one register for each virtual target
    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_da
      if (v < PARA_VTGT_NUM) begin : gen_used
        logic       reg_vld;
        logic [6:0] reg_addr;
        logic [6:0] w_addr;
        logic       w_pre;

        if (v == 32'd0) begin : gen_pre
          logic reg_pre_ack;

          // Address preset of entry 0 after a handoff. The core changes the toggle while the target
          // is off, so both inputs are stable long before the first SCL falling edge, which stores
          // the address. Until then the preset value is used directly (CDC-006).
          always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_pre
            if (!i_rst_n_scl)
              reg_pre_ack <= 1'b0;
            else
              reg_pre_ack <= i_da_pre_toggle;
          end

          // The preset waits for its first SCL falling edge
          assign w_pre = i_da_pre_toggle ^ reg_pre_ack;
        end else begin : gen_no_pre
          // Only entry 0 has a preset
          assign w_pre = 1'b0;
        end

        // Sources: assignment procedure, static address, data byte of a direct command
        assign w_da_clr[v] = i_tgt_clr | w_act_b_rstdaa | w_rst_clr
                             | (w_dir_wr & reg_is_rstda & i_ccc_dyn_hit[v]);

        // A new address
        assign w_da_set[v] = (w_daa_take & w_daa_1h[v]) | (w_act_newda & (reg_vt == v[1:0]))
                             | (w_act_b_aasa & i_cfg_ent_on[v] & i_cfg_sa_vld[v] & ~w_da_vld[v]);

        // Address of that source
        assign w_addr = w_act_b_aasa ? i_cfg_sa[v] : (w_daa_take ? reg_daa_sh[7:1] : i_ccc_byte[7:1]);

        // Address register
        always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_da
          if (!i_rst_n_scl) begin
            reg_vld  <= 1'b0;
            reg_addr <= 7'd0;
          end else begin
            reg_vld  <= (w_da_vld[v] | w_da_set[v]) & ~w_da_clr[v];
            reg_addr <= w_da_set[v] ? w_addr : o_dyn_addr[v][6:0];
          end
        end

        // An enabled target without an address takes part in the assignment
        assign w_da_vld[v]   = reg_vld | w_pre;
        assign w_da_need[v]  = i_cfg_ent_on[v] & ~w_da_vld[v] & i_cfg_daa_ent & i_daa_ok;
        assign o_dyn_addr[v] = {w_da_vld[v], w_pre ? i_da_pre_addr : reg_addr};
      end else begin : gen_unused
        logic w_unused_vt;

        // Entry that is not built
        assign w_da_clr[v]   = 1'b0;
        assign w_da_set[v]   = 1'b0;
        assign w_da_vld[v]   = 1'b0;
        assign w_da_need[v]  = 1'b0;
        assign o_dyn_addr[v] = 8'd0;
        assign w_unused_vt   = &{1'b0, i_cfg_ent_on[v], i_cfg_sa_vld[v], i_cfg_sa[v]};
      end
    end

    // Group addresses: PARA_GRP_NUM entries for each virtual target, filled from the lowest one
    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_grp_vt
      if ((v < PARA_VTGT_NUM) && (PARA_GRP_NUM != 32'd0)) begin : gen_used
        logic [PARA_GRP_NUM-1:0] w_vld;
        logic [PARA_GRP_NUM-1:0] w_same;
        logic [PARA_GRP_NUM-1:0] w_free;

        // The target is full when every entry is used; the lowest free entry takes the next address
        assign w_free       = ~w_vld & (w_vld + PARA_GRP_NUM'(1));
        assign w_vt_full[v] = &w_vld;

        for (genvar k = 0; k < PARA_GRP_NUM; k++) begin : gen_entry
          logic       reg_vld;
          logic [6:0] reg_addr;
          logic       w_set;
          logic       w_clr;

          // First free entry, but not when the target already is a member of the group
          assign w_vld[k]  = reg_vld;
          assign w_same[k] = reg_vld & (reg_addr == i_ccc_byte[7:1]);
          assign w_set     = w_act_setgrp & (reg_vt == v[1:0]) & w_free[k] & ~(|w_same);

          // Removed by a broadcast, by the group address or by the own address
          assign w_clr = i_tgt_clr | w_act_b_rstdaa | w_act_b_rstgrp | w_rst_clr
                         | (w_dir_wr & reg_is_rstgrp
                            & (i_ccc_grp_hit[(v*PARA_GRP_NUM)+k] | i_ccc_dyn_hit[v]));

          // Entry register
          always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_grp
            if (!i_rst_n_scl) begin
              reg_vld  <= 1'b0;
              reg_addr <= 7'd0;
            end else begin
              reg_vld  <= (reg_vld | w_set) & ~w_clr;
              reg_addr <= w_set ? i_ccc_byte[7:1] : reg_addr;
            end
          end

          // Entry number = target x groups of a target + group
          assign o_grp_addr[(v*PARA_GRP_NUM)+k] = {reg_vld, reg_addr};
        end
      end else begin : gen_unused
        // No group address can be stored
        assign w_vt_full[v] = 1'b1;
      end
    end

    // Entries above the built ones
    for (genvar e = LPARA_GRP_USED; e < LPARA_GRP_MAX; e++) begin : gen_grp_none
      // No storage behind this entry
      assign o_grp_addr[e] = 8'd0;
    end

    // Virtual target that takes part in the assignment, the lowest one without an address
    always_comb begin : p_com_daa_vt
      w_daa_vt = 2'd0;
      w_daa_1h = 4'b0000;
      casez (w_da_need)
        4'b???1: begin
          w_daa_vt = 2'd0;
          w_daa_1h = 4'b0001;
        end
        4'b??10: begin
          w_daa_vt = 2'd1;
          w_daa_1h = 4'b0010;
        end
        4'b?100: begin
          w_daa_vt = LPARA_VT2[1:0];
          w_daa_1h = 4'b0100;
        end
        4'b1000: begin
          w_daa_vt = LPARA_VT3[1:0];
          w_daa_1h = 4'b1000;
        end
        default: begin
          w_daa_vt = 2'd0;
          w_daa_1h = 4'b0000;
        end
      endcase
    end

    // Identification word, sent from its top bit. The counter is the number of finished steps:
    // 0 to 63 select a bit, 64 to 71 receive address and parity, 72 is the acknowledge. The counter
    // selects in the word of every target, and the late target number selects last (depth)
    for (genvar v = 0; v < LPARA_VT_MAX; v++) begin : gen_daa_id
      // Word of this target and its running bit
      assign w_daa_word[v] = {i_cfg_pid[v], i_cfg_bcr[v], i_cfg_dcr[v]};
      assign w_daa_wbit[v] = w_daa_word[v][~reg_daa_cnt[5:0]];
    end

    // Bit of the target that takes part, and the checks of the received address
    assign w_daa_bit   = w_daa_wbit[w_daa_vt];
    assign w_da_par_ok = (reg_daa_sh[0] == ~(^reg_daa_sh[7:1]));
    assign w_daa_take  = i_daa_step & w_in_daa & (reg_daa_cnt == LPARA_DAA_TAKE[6:0]) & w_da_par_ok
                         & ~reg_daa_lost;

    // No other virtual target waits for an address
    assign w_daa_done  = w_daa_take & ~(|(w_da_need & ~w_daa_1h));

    // SDA request of the procedure: low for a 0 of the identification, and for the acknowledge
    assign o_daa_low = reg_daa_cnt[6]
                       ? ((reg_daa_cnt == LPARA_DAA_TAKE[6:0]) & w_da_par_ok & ~reg_daa_lost & w_in_daa)
                       : (~reg_daa_bit & ~reg_daa_lost);

    // Step counter, and the note that a 1 was sent
    always_ff @(negedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_daa
      if (!i_rst_n_scl) begin
        reg_daa_on    <= 1'b0;
        reg_daa_cnt   <= 7'd0;
        reg_daa_sent1 <= 1'b0;
      end else begin
        reg_daa_on    <= ~i_tgt_clr & ~i_ccc_stop
                         & (reg_daa_on | (w_code_now & (i_ccc_byte == ENUM_CCC_B_ENTDAA)));
        reg_daa_cnt   <= i_ccc_rstart ? 7'd0 : (reg_daa_cnt + {6'd0, i_daa_step & ~(&reg_daa_cnt)});
        reg_daa_sent1 <= i_daa_step & ~reg_daa_cnt[6] & reg_daa_bit;
      end
    end

    // SCL rising edge: a sent 1 that reads as 0 loses the round; address and parity are shifted in.
    // The identification bit is taken half an SCL period before its use
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_daa_rise
      if (!i_rst_n_scl) begin
        reg_daa_bit  <= 1'b0;
        reg_daa_lost <= 1'b0;
        reg_daa_sh   <= 8'd0;
      end else begin
        reg_daa_bit  <= w_daa_bit;
        reg_daa_lost <= (|reg_daa_cnt) & (reg_daa_lost | (reg_daa_sent1 & ~i_sda_pin));
        reg_daa_sh   <= reg_daa_cnt[6] ? {reg_daa_sh[6:0], i_sda_pin} : reg_daa_sh;
      end
    end

    // Values that a reply can hold
    assign w_sel_vt  = w_in_dir ? w_hit_vt : reg_vt;
    assign w_mrl     = reg_mrl_vld ? reg_mrl : i_cfg_mrl;
    assign w_mwl     = reg_mwl_vld ? reg_mwl : i_cfg_mwl;
    assign w_ibi_len = reg_ibi_vld ? reg_ibi_len : i_cfg_ibi_len;
    assign w_bcr     = i_cfg_bcr[w_sel_vt];
    assign w_dcr     = i_cfg_dcr[w_sel_vt];
    assign w_pid     = i_cfg_pid[w_sel_vt];
    assign w_own_da  = o_dyn_addr[w_sel_vt][6:0];

    // Capability bytes 1 to 3; the DDR checksum after an early end is always supported
    assign w_ddr     = i_cfg_ddr_en & (PARA_EN_HDR_DDR != 32'd0);
    assign w_bt      = i_cfg_bt_en & (PARA_EN_HDR_BT != 32'd0);
    assign w_getcap1 = {4'd0, w_bt, 2'b00, w_ddr};
    assign w_getcap2 = {w_ddr, 1'b0, LPARA_GRP_CAP[1:0], 2'b00, w_ver};
    assign w_getcap3 = {2'b00, w_bt, 2'b11, 3'd0};

    // Answer of the reset action command and its supported defining bytes
    always_comb begin : p_com_rst_reply
      w_rst_get_ok = 1'b1;
      w_rst_reply  = 8'd0;
      case (w_defb)
        ENUM_DEFB_ZERO, ENUM_DEFB_PER, ENUM_DEFB_CHIP, ENUM_DEFB_VTDET: begin
          w_rst_reply = (reg_rst_act == LPARA_RST_NONE[3:0]) ? 8'd0 : {4'd0, reg_rst_act};
        end
        ENUM_DEFB_PER_TM:  w_rst_reply = i_cfg_per_time;
        ENUM_DEFB_CHIP_TM: w_rst_reply = i_cfg_chip_time;
        ENUM_DEFB_VT_FLAG: w_rst_reply = {7'd0, reg_vtdet};
        default:           w_rst_get_ok = 1'b0;
      endcase
    end

    // Answer of the capability command, left aligned, with the number of its last byte
    always_comb begin : p_com_caps
      w_caps_vec  = {w_getcap1, w_getcap2, w_getcap3, 24'd0};
      w_caps_last = w_v11 ? LPARA_LAST_B3[2:0] : LPARA_LAST_B0[2:0];
      case ({reg_defb_vld, w_defb})
        {1'b1, ENUM_DEFB_CR}: begin
          w_caps_vec  = {5'd0, i_cfg_gcap1, 4'd0, i_cfg_gcap2, 32'd0};
          w_caps_last = LPARA_LAST_B1[2:0];
        end
        {1'b1, ENUM_DEFB_VTCAPS}: begin
          w_caps_vec  = {LPARA_VTCAP1[7:0], 40'd0};
          w_caps_last = LPARA_LAST_B0[2:0];
        end
        {1'b1, ENUM_DEFB_TESTPAT}: begin
          w_caps_vec  = {LPARA_TESTPAT, 16'd0};
          w_caps_last = LPARA_LAST_B3[2:0];
        end
        default: begin
          w_caps_last = w_v11 ? LPARA_LAST_B3[2:0] : LPARA_LAST_B0[2:0];
        end
      endcase
    end

    // Function: one byte of a left aligned answer.
    // Inputs: answer of six bytes, byte index from 0; an index above 5 gives the last byte.
    function automatic logic [7:0] f_pick(input logic [47:0] ans, input logic [2:0] idx);
      case (idx)
        LPARA_LAST_B0[2:0]: return ans[47:40];
        LPARA_LAST_B1[2:0]: return ans[39:32];
        LPARA_LAST_B2[2:0]: return ans[31:24];
        LPARA_LAST_B3[2:0]: return ans[23:16];
        LPARA_LAST_B4[2:0]: return ans[15:8];
        default:            return ans[7:0];
      endcase
    endfunction

    // Byte of the running read command, one byte ahead of the line, and the number of the last
    // byte.
    // The index selects first and the command code last, because the code path is longer (depth)
    always_comb begin : p_com_reply
      w_byte = f_pick({w_bcr, 40'd0}, reg_idx);
      w_last = LPARA_LAST_B0[2:0];
      case (reg_code)
        ENUM_CCC_D_GETMWL: begin
          w_byte = f_pick({w_mwl, 32'd0}, reg_idx);
          w_last = LPARA_LAST_B1[2:0];
        end
        ENUM_CCC_D_GETMRL: begin
          w_byte = f_pick({w_mrl, w_ibi_len, 24'd0}, reg_idx);
          w_last = w_bcr[2] ? LPARA_LAST_B2[2:0] : LPARA_LAST_B1[2:0];
        end
        ENUM_CCC_D_GETPID: begin
          w_byte = f_pick(w_pid, reg_idx);
          w_last = LPARA_LAST_B5[2:0];
        end
        ENUM_CCC_D_GETDCR: begin
          w_byte = f_pick({w_dcr, 40'd0}, reg_idx);
        end
        ENUM_CCC_D_GETSTAT: begin
          w_byte = f_pick(w_defb_std ? {i_sts_vendor, i_sts_act_mode, reg_perr, 1'b0, i_sts_pend, 32'd0}
                              : {14'd0, i_sts_dly_nak, i_sts_slept, 32'd0}, reg_idx);
          w_last = LPARA_LAST_B1[2:0];
        end
        ENUM_CCC_D_GETACCR: begin
          w_byte = f_pick({w_own_da, ~(^w_own_da), 40'd0}, reg_idx);
        end
        ENUM_CCC_D_ENDXFER: begin
          w_byte = f_pick({(w_defb == ENUM_DEFB_SETUP) ? reg_endx_new : reg_endx, 40'd0}, reg_idx);
        end
        ENUM_CCC_D_GETMXDS: begin
          w_byte = f_pick(w_defb_std ? {4'd0, w_v11, i_cfg_wr_max, 5'd0, i_cfg_rd_max, i_cfg_turn[7:0],
                                 i_cfg_turn[15:8], 16'd0} : 48'd0, reg_idx);
          w_last = (w_defb_std & (|i_cfg_turn)) ? LPARA_LAST_B4[2:0]
                                                : (w_defb_std ? LPARA_LAST_B1[2:0] : LPARA_LAST_B0[2:0]);
        end
        ENUM_CCC_D_GETCAPS: begin
          w_byte = f_pick(w_caps_vec, reg_idx);
          w_last = w_caps_last;
        end
        ENUM_CCC_D_RSTACT: begin
          w_byte = f_pick({w_rst_reply, 40'd0}, reg_idx);
        end
        default: begin
          w_byte = f_pick({w_bcr, 40'd0}, reg_idx);
        end
      endcase
    end

    // The byte is ready half an SCL period before the falling edge that loads it. Its index changes
    // with the load of the byte before, its target with the seventh address bit
    always_ff @(posedge i_clk_scl, negedge i_rst_n_scl) begin : p_ff_byte
      if (!i_rst_n_scl)
        reg_byte <= 9'd0;
      else
        reg_byte <= {reg_idx == w_last, w_byte};
    end

    // Outputs for u_tgt_sdr
    assign o_ccc_tx_byte = reg_byte;
    assign o_ccc_code_st = w_in_code;
    assign o_ccc_dir_st  = w_in_dir;
    assign o_ccc_sw      = w_in_data & reg_is_sw;
    assign o_ccc_code    = reg_code;
    assign o_daa_on      = reg_daa_on;
    assign o_ccc_event   = reg_event;

    // Outputs for the core
    assign o_ccc_ibi_on  = reg_ibi_on;
    assign o_ccc_crr_on  = reg_crr_on;
    assign o_ccc_hj_on   = reg_hj_on;
    assign o_ccc_act_sts = reg_act_sts;
    assign o_ccc_rst_act = reg_rst_act;
    assign o_ccc_escal   = reg_escal;
    assign o_ccc_mrl     = w_mrl;
    assign o_ccc_mwl     = w_mwl;
    assign o_ccc_acc_nak = reg_acc_nak;
    assign o_ccc_end_crc = (reg_endx[7:6] != LPARA_ENDX_NO[1:0]);
  end else begin : gen_no_tgt
    // Without the target role the outputs keep the idle value
    assign o_ccc_tx_byte = 9'h0;
    assign o_ccc_ack     = 1'b0;
    assign o_ccc_code_st = 1'b0;
    assign o_ccc_dir_st  = 1'b0;
    assign o_ccc_sw      = 1'b0;
    assign o_ccc_code    = 8'h0;
    assign o_daa_on      = 1'b0;
    assign o_daa_low     = 1'b0;
    assign o_ccc_event   = 6'h0;
    assign o_dyn_addr    = 32'h0;
    assign o_grp_addr    = 128'h0;
    assign o_ccc_ibi_on  = 1'b0;
    assign o_ccc_crr_on  = 1'b0;
    assign o_ccc_hj_on   = 1'b0;
    assign o_ccc_act_sts = 2'h0;
    assign o_ccc_rst_act = 4'h0;
    assign o_ccc_escal   = 1'b0;
    assign o_ccc_mrl     = 16'h0;
    assign o_ccc_mwl     = 16'h0;
    assign o_ccc_acc_nak = 1'b0;
    assign o_ccc_end_crc = 1'b0;
  end

endmodule
