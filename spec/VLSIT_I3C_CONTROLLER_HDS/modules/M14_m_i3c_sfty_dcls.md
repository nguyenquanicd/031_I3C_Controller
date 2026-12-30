---
module: "m_i3c_sfty_dcls"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M14. m_i3c_sfty_dcls module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. Section 18 there defines the safety mechanisms. The RTL is `rtl/m_i3c_sfty_dcls.sv`. The safety functions are not verified yet; the tests are in TOP section 15.2.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_sfty_dcls` |
| Parent and instance names | m_i3c_top / u_sfty_dcls |
| Purpose | Second copy of the core-clock logic, 2 cycles behind the main logic, with the comparators for the settings (SM-04B), the host and controller logic (SM-06) and the target core side (SM-07). |
| TOP requirements implemented | REQ-SAFE-003, REQ-SAFE-005, REQ-SAFE-006 |
| Clock and reset domains | CLK-CORE; `i_rst_n_core` for delay and compare flops, `i_rst_n_copy` for the copy |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Copy of the register block, host and controller engines | `PARA_ASIL_TARGET` = 1 or 2 | REQ-SAFE-003, REQ-SAFE-005 |
| MF-02 | Copy of the target core side | `PARA_ASIL_TARGET` = 2 and `PARA_EN_TGT` = 1 | REQ-SAFE-005 |
| MF-04 | Copy of the controller stage of m_i3c_pad | `PARA_ASIL_TARGET` = 1 or 2 | REQ-SAFE-005 |
| MF-03 | Test error for each comparator group | `PARA_ASIL_TARGET` = 1 or 2 | REQ-SAFE-011 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Compare settings | Always | `o_err_csr` after a difference of 32 cycles | 33 | REQ-SAFE-003 |
| MFN-02 | Compare host and controller | Every cycle | `o_err_lck` | 4 from the main output | REQ-SAFE-005 |
| MFN-03 | Compare target core side | Every cycle | `o_err_tlk` | 4 from the main output | REQ-SAFE-005 |
| MFN-05 | Compare the controller stage of the pads | Every cycle | `o_err_lck` | 4 from the flop of m_i3c_pad | REQ-SAFE-005 |
| MFN-04 | Test error | `i_inj_*` = 1 | Error of the selected group | 2 | REQ-SAFE-011 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Input delay | function | Two flops for every signal from logic that exists once. Signals of the SCL domain are sampled only with their event. | 2 flops for each input bit | port group MAIN | delayed inputs (all copies) |
| u_csr_copy, u_tie_version_copy | instance (`m_vlsit_csr_i3c`, `m_vlsit_tie`) | Register copy in synchronous mode. It receives the replayed access. | Registers | port group REP | settings (all copies, Settings compare) |
| u_host_copy | instance (`m_i3c_host`) | Host copy without queue memories (`PARA_COPY` = 1). | See M01 | settings; delayed inputs | outputs (Lockstep compare) |
| u_ctrl_cmd_copy, u_ctrl_bit_copy, u_ctrl_hdr_copy | instance (`m_i3c_ctrl_cmd`, `m_i3c_ctrl_bit`, `m_i3c_ctrl_hdr`) | Copies of the controller engines. | See M04, M05, M06 | settings; delayed inputs | outputs (Lockstep compare) |
| u_tgt_core_copy | instance (`m_i3c_tgt_core`) | Copy of the target core side, with value 2 only. | See M10 | settings; delayed inputs | outputs (Lockstep compare) |
| Pad stage copy | function | Second copy of the value, enable, pull-up, keeper, drive select, role, bus type and filter flops of the controller stage of m_i3c_pad (TOP DEC-051). Requests come from u_ctrl_bit_copy and u_ctrl_cmd_copy. The settings `i_pad_cfg`, the lines and the enable of the target come from the input delay. | 22 flops | outputs of the engine copies; delayed inputs | outputs (Lockstep compare) |
| Settings compare | function | Exclusive OR of both settings in 16 groups. A counter of 5 bits for each group gives an error after 32 cycles. | 16 differences, 16 counters | settings of both blocks | port group ERR |
| Lockstep compare | function | Main outputs delayed by 2 against the copy, in 16 groups for the controller side and 16 for the target side. The compare starts 4 cycles after reset. | 2 flops for each output bit, 32 differences | port group MAIN; outputs of the copies | port group ERR |

The port groups are listed in section 5.2.

**Rules for a later change.**

- This file is generated from the instances of m_i3c_top, so that no output of the copied logic is forgotten. When a port of a copied module changes, the file has to be written again.
- No synchronizer and no second clock is allowed in this module.
- The copy of the host and of the controller engines always receives the delayed outputs of the main target core, not those of the target copy. An error of the target side then does not appear as an error of the controller side.
- Not compared: the memory word of the queues, because the code covers it, and the report that a test error was used.

### 4.2 Block diagram

![Block diagram of m_i3c_sfty_dcls](figures/m_i3c_sfty_dcls_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_sfty_dcls_block_diagram.drawio",
  "table_suffix": "M_I3C_SFTY_DCLS",
  "layout": {
    "gap_h": 170,
    "gap_v": 170,
    "margin": 60,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_sfty_dcls",
      "(m_i3c_sfty_dcls)"
    ],
    "block_label": [
      "u_sfty_dcls",
      "(m_i3c_sfty_dcls)"
    ],
    "block_row": [
      "m_i3c_sfty_dcls",
      "Second copy of the core-clock logic with comparators.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_sfty_dcls frame",
    "Second copy of the core-clock logic with comparators.",
    "Section 1"
  ],
  "frame_interfaces": [
    "MAIN",
    "REP",
    "SETS",
    "ECSR",
    "ERR"
  ],
  "blocks": [
    {
      "key": "dly",
      "label": [
        "Input delay",
        "(function)"
      ],
      "width": 140,
      "row": 0,
      "col": 0,
      "row_name": "Input delay (function)",
      "function": "Two flops for every input from logic that exists once.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "copy",
      "label": [
        "Copies",
        "(copied modules)"
      ],
      "width": 200,
      "row": 0,
      "col": 1,
      "row_name": "Copies (copied modules)",
      "function": "Register block, host, controller engines and target core side.",
      "source": "Section 4.1"
    },
    {
      "key": "cset",
      "label": [
        "Settings compare",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Settings compare (function)",
      "function": "Settings in 16 groups, error after 32 cycles.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "clck",
      "label": [
        "Lockstep compare",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 1,
      "row_name": "Lockstep compare (function)",
      "function": "Main outputs delayed by 2 against the copy, 32 groups.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "DIN",
      "src": "dly",
      "src_side": "R",
      "dst": "copy",
      "dst_side": "L"
    },
    {
      "id": "COUT",
      "src": "copy",
      "src_side": "B",
      "dst": "clck",
      "dst_side": "T"
    },
    {
      "id": "CSET",
      "src": "copy",
      "src_side": "B",
      "dst": "cset",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "MAIN",
      "block": "dly",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "MAIN",
        "Main logic"
      ]
    },
    {
      "id": "REP",
      "block": "copy",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "REP",
        "Replayed access"
      ]
    },
    {
      "id": "SETS",
      "block": "cset",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "SETS",
        "Settings"
      ]
    },
    {
      "id": "ECSR",
      "block": "cset",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "ECSR",
        "Settings error"
      ]
    },
    {
      "id": "ERR",
      "block": "clck",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "ERR",
        "Lockstep errors"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "DIN",
      "name": "Delayed inputs",
      "category": "Internal",
      "active": "Input delay starts",
      "signals": "Input delay -> Copies: all inputs from logic that exists once"
    },
    {
      "id": "COUT",
      "name": "Outputs of the copies",
      "category": "Internal",
      "active": "Copies starts",
      "signals": "Copies -> Lockstep compare: outputs of all copied modules"
    },
    {
      "id": "CSET",
      "name": "Settings of the copy",
      "category": "Internal",
      "active": "Copies starts",
      "signals": "Copies -> Settings compare: settings of the register copy"
    },
    {
      "id": "MAIN",
      "name": "Main logic",
      "category": "Port",
      "active": "Peer",
      "signals": "in: inputs of the copied logic"
    },
    {
      "id": "REP",
      "name": "Replayed access",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_rep_sel, i_rep_wr, i_rep_addr, i_rep_wdata, i_rep_strb, i_rep_prot; out: access events and read data"
    },
    {
      "id": "SETS",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg, i_ent"
    },
    {
      "id": "ECSR",
      "name": "Settings error",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_err_csr"
    },
    {
      "id": "ERR",
      "name": "Lockstep errors",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_err_lck, o_err_tlk"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_sfty_dcls. Source: `figures/m_i3c_sfty_dcls_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 bit | clock | CLK-CORE | Running | Clock, reset of the first copy, reset of the second copy (it ends two cycles later) | Parent |
| `i_rst_n_core` | input | 1 bit | reset | CLK-CORE | 0 | Clock, reset of the first copy, reset of the second copy (it ends two cycles later) | Parent |
| `i_rst_n_copy` | input | 1 bit | reset | CLK-CORE | 0 | Clock, reset of the first copy, reset of the second copy (it ends two cycles later) | u_sfty_mon |
| `i_rep_sel` | input | 1 bit | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_rep_wr` | input | 1 bit | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_rep_addr` | input | [15:0] | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_rep_wdata` | input | [31:0] | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_rep_strb` | input | [3:0] | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_rep_prot` | input | [2:0] | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `o_rep_wr_en` | output | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `o_rep_rd_en` | output | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `o_rep_rdata` | output | [31:0] | level | CLK-CORE | 0 | Replayed register access, one SETUP cycle, and its result | u_sfty_mon |
| `i_cfg` | input | [LPARA_CFG_W-1:0] | level | CLK-CORE | 0 | Settings of the first register block, effective identity of the target | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ent` | input | [LPARA_ENT_W-1:0] | level | CLK-CORE | 0 | Settings of the first register block, effective identity of the target | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_mem_word` | input | [LPARA_WORD_W-1:0] | level | CLK-CORE | 0 | Words that leave the queue memories of the first copy | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_rx_entry` | input | [11:0] | level | CLK-CORE | 0 | Entry of the receive crossing of the target | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_rx_ack` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tgt_rx_ack` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tgt_tx_ack` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tx_ack` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_pad_drv_sel` | input | [1:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_clr_sfty_inj` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | u_sfty_mon |
| `i_csr_act` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_act_sts` | input | [1:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_busy` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_crr_on` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_da` | input | [3:0][6:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_da_vld` | input | [3:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_dly_nak_we` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_grp` | input | [15:0][6:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_grp_vld` | input | [15:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_hc_addr` | input | [7:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_hc_addr_we` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_hdr_mode` | input | [1:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_hj_on` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_ibi_on` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_max_we` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_mrl` | input | [15:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_mwl` | input | [15:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_per_req_we` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_req_pend` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_req_result` | input | [2:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_rst_act` | input | [3:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_rx_nak_we` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_sc_action` | input | [7:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_sc_crr` | input | [2:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_csr_sc_hj_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_inj_ctrl_hdr` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | u_sfty_mon |
| `i_ld_sfty_en` | input | [8:0] | pulse, 1 cycle | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ld_sfty_wdg` | input | [11:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_role_take_req` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sc_da_vld` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sc_event_tgt` | input | [5:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_scl_sync` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sda_sync` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sfty_stop` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_flt_dis` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_scl_oe` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_sda_oe` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_sfty_cap` | input | [9:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_sfty_cnt` | input | [7:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_sts_sfty_inj` | input | [2:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | u_sfty_mon |
| `i_tgt_event` | input | [11:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_msg` | input | [63:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_rx_data` | input | [31:0] | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_rx_valid` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_tx_ready` | input | 1 bit | level | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_we_sfty_lock` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_we_sfty_sts` | input | [10:0] | pulse, 1 cycle | CLK-CORE | 0 | Signals of the core domain that come from logic without a copy, or from the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_pad_cfg` | input | [5:0] | level | CLK-CORE | 0 | Settings of the pad stage: bus type [5:4], filter kept [3], keeper off [2], I2C pull-up of SDA [1] and SCL [0] | u_csr |
| `i_ver_eff` | input | [1:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_ddr_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_bt_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_cmd_valid` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_tx_valid` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_tx_data` | input | [31:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_rx_ready` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_arm` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tx_req` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_rx_req` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tgt_tx_req` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dma_tgt_rx_req` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_int_hci` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_int_tgt` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ecc_event` | input | [1:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_que_event` | input | [1:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_busy` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_role_give_req` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_role_active` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_bit_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_role_state` | input | [2:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_pair_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_scl` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_scl_oe` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_sda` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_sda_oe` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_pu_en` | input | [1:0] | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_hk_en` | input | [1:0] | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_drv_sel` | input | [1:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_role_sel` | input | 1 bit | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_hdr_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_hdr_err` | input | [3:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_mem_ctl` | input | [7:0][25:0] | level | CLK-CORE | 0 | Outputs of the first copy that leave the copied logic | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_pad_tap` | input | [14:0] | level | CLK-CORE | 0x0004 | Synchronized enable of the target [14] and the output flops of the controller stage: value [13:12], enable [11:10], pull-up [9:8], keeper [7:6], drive select [5:4], role [3], I2C bus [2], filter off [1], was controller [0] | u_pad `o_tap_set`, `o_tap_drv` |
| `i_rx_rptr` | input | [1:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_mem` | input | [3:0][8:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_base` | input | [2:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_wgray` | input | [2:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_vt` | input | [1:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_len` | input | [15:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tgt_clr` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_start_toggle` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_pend` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_type` | input | [1:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_vt` | input | [1:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_mdb_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_mdb` | input | [7:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_plen` | input | [2:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_req_data` | input | [31:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_daa_ok` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_da_pre_toggle` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_da_pre_addr` | input | [6:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_live` | input | [16:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_live_req` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_rst_per_req` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ctrl_rst_chip_req` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tap_rx_pop` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tap_tx_wr` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tap_tx_byte` | input | [8:0] | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tap_tx_flush` | input | 1 bit | level | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tap_evt` | input | [11:0] | pulse, 1 cycle | CLK-CORE | 0 | Other outputs of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_rx_wsync` | input | [2:0] | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_tx_rsync` | input | [2:0] | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_evt_sync` | input | [11:0] | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_mode_sync` | input | [1:0] | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_busy_sync` | input | 1 bit | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_val_sync` | input | [1:0] | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_live_ack_sync` | input | 1 bit | level | CLK-CORE | 0 | Synchronized signals of the target core | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_dyn_addr` | input | [3:0][7:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_grp_addr` | input | [15:0][7:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_ibi_on` | input | 1 bit | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_crr_on` | input | 1 bit | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_hj_on` | input | 1 bit | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_act_sts` | input | [1:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_rst_act` | input | [3:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_escal` | input | 1 bit | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_mrl` | input | [15:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_mwl` | input | [15:0] | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_ccc_acc_nak` | input | 1 bit | level | CLK-CORE | 0 | Values of the target engines, stable while their event is reported | Net of the main logic with the same name (`w_...` in m_i3c_top) |
| `i_inj_csr` | input | 1 bit | level | CLK-CORE | 0 | Test errors: inverted compare input in the selected group | u_sfty_mon |
| `i_inj_lck` | input | 1 bit | level | CLK-CORE | 0 | Test errors: inverted compare input in the selected group | u_sfty_mon |
| `i_inj_tlk` | input | 1 bit | level | CLK-CORE | 0 | Test errors: inverted compare input in the selected group | u_sfty_mon |
| `i_inj_grp` | input | [3:0] | level | CLK-CORE | 0 | Test errors: inverted compare input in the selected group | u_sfty_mon |
| `o_err_csr` | output | 1 bit | level | CLK-CORE | 0 | Errors: settings, controller side, target core | u_sfty_mon |
| `o_err_lck` | output | 1 bit | level | CLK-CORE | 0 | Errors: settings, controller side, target core | u_sfty_mon |
| `o_err_tlk` | output | 1 bit | level | CLK-CORE | 0 | Errors: settings, controller side, target core | u_sfty_mon |

The table is read from the port list of the RTL; the function is the comment of the port group.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| REP, Replayed access | `i_rep_*`, `o_rep_*` | Peer | One setup cycle for each access; the copy answers with its event 1 cycle later |
| MAIN, Signals of the main logic | All `i_*` ports of the main logic | Peer | Level or pulse of CLK-CORE; 2 cycles of delay are added here |
| ERR, Errors and test errors | `i_inj_*`, `o_err_csr`, `o_err_lck`, `o_err_tlk` | This module | Registered levels while the difference lasts |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_ASIL_TARGET` | 0 | 0 to 2 | Safety mechanisms, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D |
| `PARA_DEV_NUM` | 16 | 4, 8, 16 or 32 | Number of entries of the device tables |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Number of target addresses (virtual targets) |
| `PARA_MAX_VER` | 2 | 0 = v1.0, 1 = v1.1.1, 2 = v1.2 | Highest I3C Basic version of the build |
| `PARA_EN_CTRL` | 1 | 0 or 1 | 1 builds the controller role |
| `PARA_EN_TGT` | 1 | 0 or 1 | 1 builds the target role |
| `PARA_EN_HANDOFF` | 1 | 0 or 1 | 1 builds the controller role handoff; needs both roles |
| `PARA_EN_HOT_JOIN` | 1 | 0 or 1 | 1 builds the Hot-Join request of the target |
| `PARA_EN_HDR_DDR` | 1 | 0 or 1 | 1 builds HDR-DDR in every enabled role |
| `PARA_EN_HDR_BT` | 1 | 0 or 1 | 1 builds HDR-BT in every enabled role |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Number of group addresses of each target |
| `PARA_CMD_DEPTH` | 16 | 4 to 128, power of two | Depth of the command queue |
| `PARA_RESP_DEPTH` | 16 | 4 to 128, power of two | Depth of the response queue |
| `PARA_IBI_DEPTH` | 16 | 4 to 128, power of two | Depth of the in-band interrupt queue |
| `PARA_TX_DEPTH` | 64 | 8 to 256, power of two | Depth of the controller transmit queue |
| `PARA_RX_DEPTH` | 64 | 8 to 256, power of two | Depth of the controller receive queue |
| `PARA_TGT_TX_DEPTH` | 64 | 8 to 256, power of two | Depth of the target transmit queue |
| `PARA_TGT_RX_DEPTH` | 64 | 8 to 256, power of two | Depth of the target receive queue |
| `PARA_MEM_TYPE` | 0 | 0 or 1 | Storage type of the data queues, 0 = flops, 1 = SRAM macro |

The parameters have the values of m_i3c_top. The port list does not change with a parameter. With `PARA_ASIL_TARGET` = 0 the module has no logic and all outputs are 0.

## 7. FSMs

None in this module. The copied modules hold the state machines of M04, M05, M06 and M10.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-02 | error: transient fault in one copy | i_clk_core, main output, main output delayed by 2, copy output, group difference, o_err_lck | [MWF-01](figures/i3c_sfty_dcls_wf_fault.svg) |
| MWF-02 | MFN-01 | success: write of a setting | i_clk_core, setting, main, setting, copy, difference, time counter, o_err_csr | [MWF-02](figures/i3c_sfty_dcls_wf_set.svg) |

![MWF-01: transient fault in the main logic](figures/i3c_sfty_dcls_wf_fault.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p........."
  },
  {
   "name": "main output",
   "wave": "0.1.0....."
  },
  {
   "name": "main output delayed by 2",
   "wave": "0...1.0..."
  },
  {
   "name": "copy output",
   "wave": "0........."
  },
  {
   "name": "group difference",
   "wave": "0....1.0.."
  },
  {
   "name": "o_err_lck",
   "wave": "0.....1.0."
  }
 ],
 "head": {
  "text": "MWF-01: transient fault in the main logic"
 },
 "foot": {
  "text": "The main logic gives a wrong 1 for two cycles. The copy keeps 0."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: software write reaches both register blocks](figures/i3c_sfty_dcls_wf_set.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p..........."
  },
  {
   "name": "setting, main",
   "wave": "=.=.........",
   "data": [
    "old",
    "new"
   ]
  },
  {
   "name": "setting, copy",
   "wave": "=...=.......",
   "data": [
    "old",
    "new"
   ]
  },
  {
   "name": "difference",
   "wave": "0.1.0......."
  },
  {
   "name": "time counter",
   "wave": "=..=.=......",
   "data": [
    "0",
    "1",
    "0"
   ]
  },
  {
   "name": "o_err_csr",
   "wave": "0..........."
  }
 ],
 "head": {
  "text": "MWF-02: software write reaches both register blocks"
 },
 "foot": {
  "text": "The difference ends long before the limit of 32 cycles, so there is no error."
 },
 "config": {
  "hscale": 1
 }
}
```


## 9. Registers used

The complete register map as a copy. No register belongs to this module alone.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates; 16 accepted (DEC-037) | Compare: exclusive OR and an OR tree over at most about 90 bits, 9 gates; counted from the structure. The copied modules have the paths of their own specifications | Groups are registered before they are joined |

Area estimate: about the area of the copied modules without queue memories, and 4 flops for each compared or delayed bit. Nothing has been synthesized for this estimate.

## 11. Reset, errors and corner cases

- The copy leaves reset 2 cycles after the main logic, so that both start from the same state with the same distance.
- The compare is off for 4 cycles after reset, until the delay flops hold valid values.
- A transient fault that changes a state in one copy gives a lasting difference. It ends only with a reset (TOP DEC-049).
- A software write changes the settings of the two blocks at different times. The limit of 32 cycles covers this distance.
- The copy of the pad stage uses the settings of the first register block, not those of the second. A write that reaches the two blocks in different cycles then gives no false error.
- A command code changes target settings in the SCL domain. The copy takes them with their event, when they are stable.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-024 | One register copy forced: error after 32 cycles; writes at any clock ratio: no error |
| MFN-02, MFN-03 | Fault injection: TEST-026; assertion SVA-011 | Each fault that reaches an output is reported |
| MFN-05 | Fault injection: TEST-026 | A wrong bit of the pad stage for one cycle, or stuck, is reported when it has an effect |
| MFN-04 | Simulation: TEST-029 | Each group reports its test error |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. None of them has been run for this module yet.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
| MOI-02 | Detection rate is a literature value until the fault injection campaign has been run | Author | Open |
