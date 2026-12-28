---
module: "m_i3c_sfty_mon"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M16. m_i3c_sfty_mon module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. Section 18 there defines the safety mechanisms. The RTL is `rtl/m_i3c_sfty_mon.sv`. The safety functions are not verified yet; the tests are in TOP section 15.2.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_sfty_mon` |
| Parent and instance names | m_i3c_top / u_sfty_mon |
| Purpose | APB code check and access replay, pad monitor, progress watchdog, alarm collector, lock of the safety settings and test errors. It holds all synchronizers of the safety logic except those of m_i3c_sfty_tgt. |
| TOP requirements implemented | REQ-SAFE-001, REQ-SAFE-002, REQ-SAFE-003, REQ-SAFE-008 to REQ-SAFE-012 |
| Clock and reset domains | CLK-APB with `i_rst_n_apb`; CLK-CORE with `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | APB code check and read code (SM-03) | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-002 |
| MF-02 | Access replay and access check for the register copy (SM-04B) | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-003 |
| MF-03 | Pad monitor (SM-09) | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-008 |
| MF-04 | Progress watchdog (SM-10) | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-009 |
| MF-05 | Alarm, stop and release (SM-11) | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-010 |
| MF-06 | Lock and test errors | `PARA_ASIL_TARGET` > 0 | REQ-SAFE-009, REQ-SAFE-011 |
| MF-07 | Record of queue misuse | Always | REQ-SAFE-012 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Check the APB code | Setup phase of a transfer | Status bit 0 | 2 CLK-APB and 4 CLK-CORE | REQ-SAFE-002 |
| MFN-02 | Replay an access | Access event of the first register block | Setup cycle for the copy | 1 | REQ-SAFE-003 |
| MFN-03 | Check the access | Own request and event | Status bit 1 after a wrong direction, a second event, an event without a request for 1024 cycles, or a lost access | 4 | REQ-SAFE-003 |
| MFN-04 | Watch the pads | Every cycle | Status bit 6 | 4 to 4095 | REQ-SAFE-008 |
| MFN-05 | Watch the progress | Time base of 1024 cycles | Status bit 7 | `i_cfg_wdg` x 1024 | REQ-SAFE-009 |
| MFN-06 | Raise the alarm | Enabled error or status bit | `o_sfty_alarm`, `o_sfty_stop`, `o_sfty_release` | 2 | REQ-SAFE-010 |
| MFN-07 | Arm a test error | `i_cfg_inj_arm` = 1 | `o_inj_*`, `o_sts_inj` | 2 | REQ-SAFE-011 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| APB side | function | Captures each access in the setup phase, checks both codes and makes an own request toggle. Holds the read code for the SoC. | Access (56), syndromes, toggle, read code | port group APB; read code (Replay) | port group APB; request, access (Replay) |
| Replay | function | Starts the same access in the copy when the first block reports it. Checks that request and event belong together. A write to an address without a register gives no event; it is replayed later, and the copy must not report one. | Request state, wait counter, read code | request, access (APB side); port group REP | port group REP; access error (Alarm collector) |
| Pad monitor | function | Reads both lines and the four pad controls back and compares them (TOP section 18.5). | 6 synchronizers, delay line, phase counters | port group PADM | pad error (Alarm collector); lines (Watchdog) |
| Watchdog | function | Time base and five timers (TOP section 18.5). | Prescaler (10), 5 timers (12) | lines (Pad monitor); port group PRG | time-out (Alarm collector) |
| Settings lock | function | Two copies of lock, enables and limit. After the lock it loads the registers with the locked values. | 2 x 22 | port group CFG | enables (Alarm collector) |
| Injection control | function | Accepts one test error with the key on a free bus and ends it with its use. | Armed, done, refused, selection | port group CFG | port group INJ |
| Alarm collector | function | Status loads, two rails with own enables, stop, release and the count of corrected words. | Event (11), alarm (2), stop, release, count (8) | errors of all blocks; port group ERRI | port group ALM |

The port groups are listed in section 5.2.


### 4.2 Block diagram

![Block diagram of m_i3c_sfty_mon](figures/m_i3c_sfty_mon_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_sfty_mon_block_diagram.drawio",
  "table_suffix": "M_I3C_SFTY_MON",
  "layout": {
    "gap_h": 170,
    "gap_v": 170,
    "margin": 60,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_sfty_mon",
      "(m_i3c_sfty_mon)"
    ],
    "block_label": [
      "u_sfty_mon",
      "(m_i3c_sfty_mon)"
    ],
    "block_row": [
      "m_i3c_sfty_mon",
      "Safety monitor with alarm collector.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_sfty_mon frame",
    "Safety monitor with alarm collector.",
    "Section 1"
  ],
  "frame_interfaces": [
    "APB",
    "REP",
    "PADM",
    "PRG",
    "ALM",
    "INJ",
    "CFGI",
    "CFG"
  ],
  "blocks": [
    {
      "key": "apb",
      "label": [
        "APB side",
        "(function)"
      ],
      "width": 120,
      "row": 0,
      "col": 0,
      "row_name": "APB side (function)",
      "function": "Capture, code check and own request.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rep",
      "label": [
        "Replay",
        "(function)"
      ],
      "width": 100,
      "row": 0,
      "col": 1,
      "row_name": "Replay (function)",
      "function": "Access for the register copy and access check.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "pad",
      "label": [
        "Pad monitor",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 0,
      "row_name": "Pad monitor (function)",
      "function": "Lines and pad controls against the request.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "wdg",
      "label": [
        "Watchdog",
        "(function)"
      ],
      "width": 120,
      "row": 1,
      "col": 1,
      "row_name": "Watchdog (function)",
      "function": "Time base and five timers.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "alm",
      "label": [
        "Alarm collector",
        "(function)"
      ],
      "width": 160,
      "row": 1,
      "col": 2,
      "row_name": "Alarm collector (function)",
      "function": "Status, two rails, stop and release.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "inj",
      "label": [
        "Injection control",
        "(function)"
      ],
      "width": 180,
      "row": 2,
      "col": 0,
      "row_name": "Injection control (function)",
      "function": "One test error with key.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "lock",
      "label": [
        "Settings lock",
        "(function)"
      ],
      "width": 140,
      "row": 2,
      "col": 2,
      "row_name": "Settings lock (function)",
      "function": "Two copies of the safety settings.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "REQ",
      "src": "apb",
      "src_side": "R",
      "dst": "rep",
      "dst_side": "L"
    },
    {
      "id": "EACC",
      "src": "rep",
      "src_side": "R",
      "dst": "alm",
      "dst_side": "T"
    },
    {
      "id": "LINE",
      "src": "pad",
      "src_side": "R",
      "dst": "wdg",
      "dst_side": "L"
    },
    {
      "id": "EWDG",
      "src": "wdg",
      "src_side": "R",
      "dst": "alm",
      "dst_side": "L"
    },
    {
      "id": "IPAD",
      "src": "inj",
      "src_side": "T",
      "dst": "pad",
      "dst_side": "B"
    },
    {
      "id": "ENA",
      "src": "lock",
      "src_side": "T",
      "dst": "alm",
      "dst_side": "B"
    }
  ],
  "externals": [
    {
      "id": "APB",
      "block": "apb",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "APB",
        "APB4 with codes"
      ]
    },
    {
      "id": "REP",
      "block": "rep",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "REP",
        "Register copy"
      ]
    },
    {
      "id": "PADM",
      "block": "pad",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "PADM",
        "Pads and request"
      ]
    },
    {
      "id": "PRG",
      "block": "wdg",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "PRG",
        "Progress"
      ]
    },
    {
      "id": "ALM",
      "block": "alm",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "ALM",
        "Alarm and status"
      ]
    },
    {
      "id": "INJ",
      "block": "inj",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "INJ",
        "Test errors"
      ]
    },
    {
      "id": "CFGI",
      "block": "inj",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGI",
        "Injection register"
      ]
    },
    {
      "id": "CFG",
      "block": "lock",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFG",
        "Settings"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "REQ",
      "name": "Request and access",
      "category": "Internal",
      "active": "APB side starts",
      "signals": "APB side -> Replay: reg_acc_tgl, reg_acc_addr, reg_acc_wr, reg_acc_wdata, reg_acc_strb, reg_acc_prot; Replay -> APB side: read code"
    },
    {
      "id": "EACC",
      "name": "Access error",
      "category": "Internal",
      "active": "Replay starts",
      "signals": "Replay -> Alarm collector: reg_err_acc"
    },
    {
      "id": "LINE",
      "name": "Levels of the lines",
      "category": "Internal",
      "active": "Pad monitor starts",
      "signals": "Pad monitor -> Watchdog: w_scl, w_sda. The pad error goes to the alarm collector"
    },
    {
      "id": "EWDG",
      "name": "Time-out",
      "category": "Internal",
      "active": "Watchdog starts",
      "signals": "Watchdog -> Alarm collector: reg_wdg_hit"
    },
    {
      "id": "IPAD",
      "name": "Test error of the pad monitor and the watchdog",
      "category": "Internal",
      "active": "Injection control starts",
      "signals": "Injection control -> Pad monitor, Watchdog and APB side: reg_armed, reg_sel; use: reg_err_pad, reg_wdg_hit"
    },
    {
      "id": "ENA",
      "name": "Enables of both rails",
      "category": "Internal",
      "active": "Settings lock starts",
      "signals": "Settings lock -> Alarm collector: reg_en_a, reg_en_b"
    },
    {
      "id": "APB",
      "name": "APB4 with codes",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_apb_psel, i_apb_penable, i_apb_pwrite, i_apb_paddr, i_apb_pwdata, i_apb_pstrb, i_apb_pprot, i_apb_pslverr, i_apb_addr_code, i_apb_wdata_code; out: o_apb_rdata_code"
    },
    {
      "id": "REP",
      "name": "Register copy",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_rep_sel, o_rep_wr, o_rep_addr, o_rep_wdata, o_rep_strb, o_rep_prot, o_rst_n_copy; in: i_reg_wr_en, i_reg_rd_en, i_rep_wr_en, i_rep_rd_en, i_rep_rdata"
    },
    {
      "id": "PADM",
      "name": "Pads and request",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_pad_scl, i_pad_sda, i_pad_scl_val, i_pad_scl_oe, i_pad_sda_val, i_pad_sda_oe, i_ctrl_hdr_done, i_ctrl_hdr_err, i_ctrl_scl, i_ctrl_scl_oe, i_ctrl_sda, i_ctrl_sda_oe, i_ctrl_busy, i_role_ctrl"
    },
    {
      "id": "PRG",
      "name": "Progress",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_ctrl_busy, i_bit_done, i_pair_done, i_role_state, i_tgt_en, i_req_pend"
    },
    {
      "id": "ALM",
      "name": "Alarm and status",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_sfty_stop, o_sfty_release, o_sfty_alarm, o_we_sts, o_sts_cnt; in: i_err_csr, i_err_lck, i_err_tlk, i_err_chk, i_ecc_event, i_que_event"
    },
    {
      "id": "INJ",
      "name": "Test errors",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_inj_csr, o_inj_ecc, o_inj_lck, o_inj_tlk, o_inj_chk, o_inj_grp, o_inj_tgt_par, o_inj_tgt_hdr, o_inj_ctrl_hdr, o_sts_inj, o_clr_inj"
    },
    {
      "id": "CFGI",
      "name": "Injection register",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_inj_key, i_cfg_inj_arm, i_cfg_inj_two, i_cfg_inj_grp, i_cfg_inj_sel"
    },
    {
      "id": "CFG",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_lock, i_cfg_wdg, i_cfg_en; out: o_we_lock, o_ld_wdg, o_ld_en"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_sfty_mon. Source: `figures/m_i3c_sfty_mon_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 bit | clock | CLK-CORE | Running | Clocks and resets, and the reset of the second copy | Parent |
| `i_rst_n_core` | input | 1 bit | reset | CLK-CORE | 0 | Clocks and resets, and the reset of the second copy | Parent |
| `i_clk_apb` | input | 1 bit | clock | CLK-APB | Running | Clocks and resets, and the reset of the second copy | Parent |
| `i_rst_n_apb` | input | 1 bit | reset | CLK-APB | 0 | Clocks and resets, and the reset of the second copy | Parent |
| `o_rst_n_copy` | output | 1 bit | reset | CLK-CORE | 0 | Clocks and resets, and the reset of the second copy | u_sfty_dcls |
| `i_apb_psel` | input | 1 bit | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_penable` | input | 1 bit | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_pwrite` | input | 1 bit | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_paddr` | input | [15:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_pwdata` | input | [31:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_pstrb` | input | [3:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_pprot` | input | [2:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_pslverr` | input | 1 bit | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_addr_code` | input | [6:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_apb_wdata_code` | input | [6:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `o_apb_rdata_code` | output | [6:0] | level | CLK-APB | 0 | APB4 port with the codes of address and control, write data and read data | Port of m_i3c_top |
| `i_reg_wr_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_csr |
| `i_reg_rd_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_csr |
| `o_rep_sel` | output | 1 bit | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `o_rep_wr` | output | 1 bit | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `o_rep_addr` | output | [15:0] | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `o_rep_wdata` | output | [31:0] | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `o_rep_strb` | output | [3:0] | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `o_rep_prot` | output | [2:0] | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `i_rep_wr_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `i_rep_rd_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `i_rep_rdata` | input | [31:0] | level | CLK-CORE | 0 | Access events of the first register block, and the replayed access of the copy | u_sfty_dcls |
| `i_cfg_lock` | input | 1 bit | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_wdg` | input | [11:0] | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_en` | input | [8:0] | pulse, 1 cycle | CLK-CORE | 0 | Safety registers | u_csr |
| `o_we_lock` | output | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Safety registers | u_csr |
| `o_ld_wdg` | output | [11:0] | level | CLK-CORE | 0 | Safety registers | u_csr |
| `o_ld_en` | output | [8:0] | pulse, 1 cycle | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_sts` | input | [10:0] | static | CLK-CORE | 0 | Safety registers | u_csr |
| `o_we_sts` | output | [10:0] | pulse, 1 cycle | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_inj_key` | input | [7:0] | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_inj_arm` | input | 1 bit | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_inj_two` | input | 1 bit | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_inj_grp` | input | [3:0] | static | CLK-CORE | 0 | Safety registers | u_csr |
| `i_cfg_inj_sel` | input | [3:0] | static | CLK-CORE | 0 | Safety registers | u_csr |
| `o_clr_inj` | output | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Safety registers | u_csr |
| `o_sts_inj` | output | [2:0] | level | CLK-CORE | 0 | Safety registers | u_csr |
| `o_sts_cnt` | output | [7:0] | level | CLK-CORE | 0 | Safety registers | u_csr |
| `o_sts_cap` | output | [9:0] | level | CLK-CORE | 0 | Safety registers | u_csr |
| `i_err_csr` | input | 1 bit | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_sfty_dcls |
| `i_err_lck` | input | 1 bit | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_sfty_dcls |
| `i_err_tlk` | input | 1 bit | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_sfty_dcls |
| `i_err_chk` | input | 1 bit | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_sfty_tgt |
| `i_ecc_event` | input | [1:0] | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_host |
| `i_que_event` | input | [1:0] | level | CLK-CORE | 0 | Errors of the other mechanisms, and events of the queues | u_host |
| `o_inj_csr` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_dcls |
| `o_inj_ecc` | output | [8:0] | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_host |
| `o_inj_lck` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_dcls |
| `o_inj_tlk` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_dcls |
| `o_inj_chk` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_tgt |
| `o_inj_grp` | output | [3:0] | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_dcls, u_sfty_tgt |
| `o_inj_tgt_par` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_tgt_cdc |
| `o_inj_tgt_hdr` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_tgt_cdc |
| `o_inj_ctrl_hdr` | output | 1 bit | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_ctrl_hdr |
| `i_inj_ecc_use` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_host |
| `i_inj_chk_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_sfty_tgt |
| `i_tgt_bus_err` | input | [1:0] | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_tgt_core |
| `i_ctrl_hdr_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_ctrl_hdr |
| `i_ctrl_hdr_err` | input | [3:0] | level | CLK-CORE | 0 | Test errors: level while armed, and the reports of their use | u_ctrl_hdr |
| `i_pad_scl` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_pad_sda` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_pad_scl_val` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_pad_scl_oe` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_pad_sda_val` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_pad_sda_oe` | input | 1 bit | level | Asynchronous | 0 | Pads as they are at the pins, and the request of the controller | Pad nets of m_i3c_top |
| `i_role_ctrl` | input | 1 bit | level | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_pad |
| `i_ctrl_scl` | input | 1 bit | level | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_ctrl_bit, u_ctrl_cmd |
| `i_ctrl_scl_oe` | input | 1 bit | level | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_ctrl_bit, u_ctrl_cmd |
| `i_ctrl_sda` | input | 1 bit | level | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_ctrl_bit, u_ctrl_cmd |
| `i_ctrl_sda_oe` | input | 1 bit | level | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_ctrl_bit, u_ctrl_cmd |
| `i_cfg_bus_type` | input | [1:0] | static | CLK-CORE | 0 | Pads as they are at the pins, and the request of the controller | u_csr |
| `i_ctrl_busy` | input | 1 bit | level | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_ctrl_bit, u_ctrl_cmd |
| `i_cmd_valid` | input | 1 bit | level | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_host |
| `i_bit_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_ctrl_bit, u_ctrl_cmd |
| `i_pair_done` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_ctrl_bit, u_ctrl_cmd |
| `i_role_state` | input | [2:0] | level | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_ctrl_bit, u_ctrl_cmd |
| `i_tgt_en` | input | 1 bit | pulse, 1 cycle | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_csr |
| `i_req_pend` | input | 1 bit | level | CLK-CORE | 0 | Progress of the transfers, requests and handoffs | u_tgt_core |
| `o_sfty_stop` | output | 1 bit | level | CLK-CORE | 0 | Safe state and alarm | u_ctrl_cmd |
| `o_sfty_release` | output | 1 bit | level | CLK-CORE | 0 | Safe state and alarm | u_pad |
| `o_sfty_alarm` | output | [1:0] | level | CLK-CORE | 2'b01 | Safe state and alarm | Port of m_i3c_top |
| `i_dft_scan_mode` | input | 1 bit | level | CLK-CORE | 0 | Scan | Parent |
| `i_dft_scan_rst_n` | input | 1 bit | reset | CLK-CORE | 0 | Scan | Parent |

The table is read from the port list of the RTL; the function is the comment of the port group.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| APB, APB4 with codes | `i_apb_*`, `o_apb_rdata_code` | Peer | The monitor only listens; it never delays a transfer |
| REP, Register copy | `i_reg_*`, `o_rep_*`, `i_rep_*`, `o_rst_n_copy` | This module | One setup cycle for each access |
| CFG, Settings and status | `i_cfg_*`, `o_we_*`, `o_ld_*`, `o_sts_*`, `o_clr_inj` | Peer | Hardware loads of the register block |
| ERRI, Errors | `i_err_*`, `i_ecc_event`, `i_que_event` | Peer | Pulse or level; an error is held in the status register |
| INJ, Test errors | `o_inj_*`, `i_inj_*`, `i_tgt_bus_err`, `i_ctrl_hdr_*` | This module | Level until the use is reported |
| PADM, Pads | `i_pad_*`, `i_ctrl_scl`, `i_ctrl_scl_oe`, `i_ctrl_sda`, `i_ctrl_sda_oe`, `i_role_ctrl` | Peer | Synchronized here (CDC-010); the request is delayed by 5 cycles |
| PRG, Progress | `i_ctrl_busy`, `i_cmd_valid`, `i_bit_done`, `i_pair_done`, `i_role_state`, `i_tgt_en`, `i_req_pend` | Peer | Levels and one-cycle pulses |
| ALM, Reaction | `o_sfty_alarm`, `o_sfty_stop`, `o_sfty_release` | This module | Registered levels |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_ASIL_TARGET` | 0 | 0 to 2 | Safety target, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D |
| `PARA_EN_TGT` | 1 | 0 or 1 | Target role is built in |

With `PARA_ASIL_TARGET` = 0 only the two queue events are recorded; all other outputs keep their idle value. The port list does not change.

## 7. FSMs

None: the module holds counters and flags. The state of a test error is the flag set {refused, done, armed}.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-06 | error: difference in the lockstep | i_clk_core, i_err_lck, i_cfg_sts, o_sfty_alarm, o_sfty_stop, o_sfty_release | [MWF-01](figures/i3c_sfty_mon_wf_alarm.svg) |
| MWF-02 | MFN-02 | success: register write | i_clk_core, i_reg_wr_en, o_rep_sel, o_rep_addr, i_rep_wr_en | [MWF-02](figures/i3c_sfty_mon_wf_replay.svg) |
| MWF-03 | MFN-07 | success: start-up test | i_clk_core, i_cfg_inj_arm, o_sts_inj, i_cfg_sts, o_sfty_alarm | [MWF-03](figures/i3c_sfty_mon_wf_inj.svg) |

![MWF-01: error, alarm and release](figures/i3c_sfty_mon_wf_alarm.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p........."
  },
  {
   "name": "i_err_lck",
   "wave": "010......."
  },
  {
   "name": "i_cfg_sts",
   "wave": "=..=....=.",
   "data": [
    "0",
    "0x008",
    "0"
   ]
  },
  {
   "name": "o_sfty_alarm",
   "wave": "=..=.....=",
   "data": [
    "01",
    "10",
    "01"
   ]
  },
  {
   "name": "o_sfty_stop",
   "wave": "0..1.....0"
  },
  {
   "name": "o_sfty_release",
   "wave": "0..1.....0"
  }
 ],
 "head": {
  "text": "MWF-01: error, alarm and release"
 },
 "foot": {
  "text": "Software clears the status bit before the alarm returns to 01."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: replay of an access for the register copy](figures/i3c_sfty_mon_wf_replay.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p......."
  },
  {
   "name": "i_reg_wr_en",
   "wave": "010....."
  },
  {
   "name": "o_rep_sel",
   "wave": "0.10...."
  },
  {
   "name": "o_rep_addr",
   "wave": "x.=.....",
   "data": [
    "address"
   ]
  },
  {
   "name": "i_rep_wr_en",
   "wave": "0..10..."
  }
 ],
 "head": {
  "text": "MWF-02: replay of an access for the register copy"
 },
 "foot": {
  "text": "The copy performs the write 2 cycles after the first block."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-03: test error of the pad monitor](figures/i3c_sfty_mon_wf_inj.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p..........."
  },
  {
   "name": "i_cfg_inj_arm",
   "wave": "010........."
  },
  {
   "name": "o_sts_inj",
   "wave": "=.=.....=...",
   "data": [
    "000",
    "001",
    "010"
   ]
  },
  {
   "name": "i_cfg_sts",
   "wave": "=.......=...",
   "data": [
    "0",
    "0x040"
   ]
  },
  {
   "name": "o_sfty_alarm",
   "wave": "=........=..",
   "data": [
    "01",
    "10"
   ]
  }
 ],
 "head": {
  "text": "MWF-03: test error of the pad monitor"
 },
 "foot": {
  "text": "Shortened: the monitor waits four cycles with a wrong drive before it reports."
 },
 "config": {
  "hscale": 1
 }
}
```


## 9. Registers used

`i3c_sfty_cap`, `i3c_sfty_ctrl`, `i3c_sfty_en`, `i3c_sfty_sts`, `i3c_sfty_inj`, `i3c_sfty_inj_sts`, `i3c_sfty_cnt`. The fields are in the workbook; the use is in TOP section 11.2.11.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Timer compare: 12-bit compare with the limit, 7 gates; counted from the structure | Hits are registered |
| CLK-APB | 600 MHz | 15 gates | Port to syndrome: parity tree of 16 bits, 6 gates after half of the period outside the IP | The syndrome is registered in the setup phase |

Area estimate: about 500 flops. Nothing has been synthesized for this estimate.

## 11. Reset, errors and corner cases

- An access that ends with PSLVERR is not replayed, because the first block does not execute it.
- A read code is 0 in the setup phase and valid with PREADY.
- Clearing a status bit while its error lasts sets it again in the next cycle.
- When one copy of an enable bit changes after the lock, both rails get equal values at the next alarm, and status bit 1 is set.
- A phase of the line that is shorter than 8 cycles proves nothing and is not counted.
- One wrong phase is not an error. The second one of the same level is, when the line was not seen at this level between them.
- After a release the pad monitor pauses, because the lines are no longer driven.
- `i_cfg_wdg` = 0 gives an error at the next time base for every running timer.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 to MFN-03 | Simulation: TEST-024 | Correct and wrong codes, unmapped addresses, clock ratios from 1:3 to 3:1 |
| MFN-04, MFN-05 | Simulation: TEST-028 | Stuck lines, wrong driver, stopped operations |
| MFN-06, MFN-07 | Simulation: TEST-029 | Start-up test for each mechanism |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. None of them has been run for this module yet.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
