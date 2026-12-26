---
module: "m_i3c_ctrl_bit"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M05. m_i3c_ctrl_bit module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_ctrl_bit.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_ctrl_bit` |
| Parent and instance names | m_i3c_top / u_ctrl_bit |
| Purpose | Makes the SCL waveform, forms START, STOP, bits and patterns, and owns the controller role. |
| TOP requirements implemented | REQ-FUNC-003, REQ-FUNC-005, REQ-FUNC-010, REQ-FUNC-011, REQ-IF-003, REQ-IF-005, REQ-IF-006 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Separate times for each speed | Timing registers | REQ-FUNC-003 |
| MF-02 | I2C stretching, SCL synchronization and arbitration | I2C bus | REQ-FUNC-003 |
| MF-03 | Slow first header | I3C bus | REQ-FUNC-010 |
| MF-04 | Role handoff with overlap and test | `PARA_EN_HANDOFF` = 1 | REQ-FUNC-005 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | One bit | Bit request | One SCL period, sampled SDA | Programmed | REQ-FUNC-003 |
| MFN-02 | Stall | No request at the end of the low time | SCL stays low | Until the next request | REQ-FUNC-011 |
| MFN-03 | Stretch and arbitration | SCL or SDA held low by another device | Longer low time, or both lines released | 3 after the pin | REQ-FUNC-003 |
| MFN-04 | Patterns | Pattern request | SDA edges while SCL is low | Programmed | REQ-FUNC-001 |
| MFN-05 | Role change | Role operation | Role select, overlap, test | Programmed | REQ-FUNC-005 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Line sampler | function | Finds edges, START and STOP on the synchronized lines, samples SDA and compares it with the sent value. | Last levels (2), sampled bit, lost flag | `w_smp_en`, `w_sda_sent` (Bit state machine); port group SYNC | `w_scl_high`, `w_sda_smp`, `w_arb_lost` (Bit state machine) |
| Phase timer | function | Loads the time of the next phase from the selected register and counts down. The zero flag is registered (DP-002). | Counter (12), zero flag | `w_tmr_load`, `w_tmr_sel` (Bit state machine); port group CFGB | `reg_tmr_zero` (Bit state machine) |
| Bit state machine | function | State machine of one bit, START, STOP and pattern (section 7). | State (3), edge count (4) | `reg_tmr_zero` (Phase timer); `w_scl_high`, `w_sda_smp`, `w_arb_lost` (Line sampler); `w_role_run` (Controller role); port group BITRQ; port group HBIT | `w_tmr_load`, `w_tmr_sel` (Phase timer); `w_smp_en`, `w_sda_sent` (Line sampler); `w_scl_set`, `w_sda_set`, `w_mode_od` (Output former); `w_stop_sent`, `w_start_seen`, `w_scl_low` (Controller role); port group BITRQ; port group HBIT |
| Output former | function | Makes value, enable, pull-up and keeper requests of both lines in the order of PAD-01 and PAD-05. | Output request flops (10) | `w_scl_set`, `w_sda_set`, `w_mode_od` (Bit state machine) | port group CPAD |
| Long timers | function | Makes the 1 us tick and counts bus free, stretch, overlap, lock and test times (DP-001). | Prescaler (10), counter (16), zero flag | `w_long_load`, `w_long_sel` (Controller role) | `reg_long_zero` (Controller role) |
| Controller role | function | State machine of the role (section 7). | State (3), role select | `w_stop_sent`, `w_start_seen`, `w_scl_low` (Bit state machine); `reg_long_zero` (Long timers); port group ROLEC | `w_role_run` (Bit state machine); `w_long_load`, `w_long_sel` (Long timers); port group ROLEC |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_ctrl_bit](figures/m_i3c_ctrl_bit_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_ctrl_bit_block_diagram.drawio",
  "table_suffix": "M_I3C_CTRL_BIT",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_ctrl_bit",
      "(m_i3c_ctrl_bit)"
    ],
    "block_label": [
      "u_ctrl_bit",
      "(m_i3c_ctrl_bit)"
    ],
    "block_row": [
      "m_i3c_ctrl_bit",
      "Makes the SCL waveform, forms START, STOP, bits and patterns, and owns the controller role.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_ctrl_bit frame",
    "Makes the SCL waveform, forms START, STOP, bits and patterns, and owns the controller role.",
    "Section 1"
  ],
  "frame_interfaces": [
    "SYNC",
    "BITRQ",
    "HBIT",
    "CPAD",
    "CFGB",
    "ROLEC"
  ],
  "blocks": [
    {
      "key": "smp",
      "label": [
        "Line sampler",
        "(function)"
      ],
      "width": 160,
      "row": 0,
      "col": 1,
      "row_name": "Line sampler (function)",
      "function": "Finds edges, START and STOP on the synchronized lines, samples SDA and compares it with the sent value.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "tmr",
      "label": [
        "Phase timer",
        "(function)"
      ],
      "width": 160,
      "row": 1,
      "col": 0,
      "row_name": "Phase timer (function)",
      "function": "Loads the time of the next phase from the selected register and counts down. The zero flag is registered (DP-002).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "bit",
      "label": [
        "Bit state machine",
        "(function)"
      ],
      "width": 240,
      "row": 1,
      "col": 1,
      "row_name": "Bit state machine (function)",
      "function": "State machine of one bit, START, STOP and pattern (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "out",
      "label": [
        "Output former",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 2,
      "row_name": "Output former (function)",
      "function": "Makes value, enable, pull-up and keeper requests of both lines in the order of PAD-01 and PAD-05.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "lng",
      "label": [
        "Long timers",
        "(function)"
      ],
      "width": 160,
      "row": 2,
      "col": 0,
      "row_name": "Long timers (function)",
      "function": "Makes the 1 us tick and counts bus free, stretch, overlap, lock and test times (DP-001).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rol",
      "label": [
        "Controller role",
        "(function)"
      ],
      "width": 200,
      "row": 2,
      "col": 1,
      "row_name": "Controller role (function)",
      "function": "State machine of the role (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "TMR",
      "src": "tmr",
      "src_side": "R",
      "dst": "bit",
      "dst_side": "L"
    },
    {
      "id": "LINE",
      "src": "smp",
      "src_side": "B",
      "dst": "bit",
      "dst_side": "T"
    },
    {
      "id": "PHS",
      "src": "bit",
      "src_side": "R",
      "dst": "out",
      "dst_side": "L"
    },
    {
      "id": "ROL",
      "src": "bit",
      "src_side": "B",
      "dst": "rol",
      "dst_side": "T"
    },
    {
      "id": "LTM",
      "src": "lng",
      "src_side": "R",
      "dst": "rol",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "SYNC",
      "block": "smp",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "SYNC",
        "synced lines"
      ]
    },
    {
      "id": "BITRQ",
      "block": "bit",
      "side": "T",
      "dir": "in",
      "pos": -140,
      "text": [
        "BITRQ",
        "Bit requests"
      ]
    },
    {
      "id": "HBIT",
      "block": "bit",
      "side": "T",
      "dir": "in",
      "pos": 140,
      "text": [
        "HBIT",
        "HDR bit pairs"
      ]
    },
    {
      "id": "CPAD",
      "block": "out",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "CPAD",
        "Pad request"
      ]
    },
    {
      "id": "CFGB",
      "block": "tmr",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGB",
        "Timing settings"
      ]
    },
    {
      "id": "ROLEC",
      "block": "rol",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "ROLEC",
        "Role control"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "TMR",
      "name": "Phase time",
      "category": "Internal",
      "active": "Phase timer starts",
      "signals": "Phase timer -> Bit state machine: reg_tmr_zero; Bit state machine -> Phase timer: w_tmr_load, w_tmr_sel"
    },
    {
      "id": "LINE",
      "name": "Line events",
      "category": "Internal",
      "active": "Line sampler starts",
      "signals": "Line sampler -> Bit state machine: w_scl_high, w_sda_smp, w_arb_lost; Bit state machine -> Line sampler: w_smp_en, w_sda_sent"
    },
    {
      "id": "PHS",
      "name": "Phase control",
      "category": "Internal",
      "active": "Bit state machine starts",
      "signals": "Bit state machine -> Output former: w_scl_set, w_sda_set, w_mode_od"
    },
    {
      "id": "ROL",
      "name": "Role and bus events",
      "category": "Internal",
      "active": "Bit state machine starts",
      "signals": "Bit state machine -> Controller role: w_stop_sent, w_start_seen, w_scl_low; Controller role -> Bit state machine: w_role_run"
    },
    {
      "id": "LTM",
      "name": "Long times",
      "category": "Internal",
      "active": "Long timers starts",
      "signals": "Long timers -> Controller role: reg_long_zero; Controller role -> Long timers: w_long_load, w_long_sel"
    },
    {
      "id": "SYNC",
      "name": "Synchronized lines",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_scl_sync, i_sda_sync"
    },
    {
      "id": "BITRQ",
      "name": "Bit requests",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_bit_valid, i_bit_op, i_bit_data, i_bit_mode, i_bit_timing; out: o_bit_ready, o_bit_done, o_bit_rdata, o_bit_arb_lost, o_bus_state"
    },
    {
      "id": "HBIT",
      "name": "HDR bit pairs",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_pair_valid, i_pair_data, i_pair_oe; out: o_pair_ready, o_pair_rdata"
    },
    {
      "id": "CPAD",
      "name": "Pad request",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_ctrl_scl, o_ctrl_scl_oe, o_ctrl_sda, o_ctrl_sda_oe, o_ctrl_pu_en, o_ctrl_hk_en, o_drv_sel"
    },
    {
      "id": "CFGB",
      "name": "Timing settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_bit"
    },
    {
      "id": "ROLEC",
      "name": "Role control",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_role_op; out: o_role_state, o_role_sel"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_ctrl_bit. Source: `figures/m_i3c_ctrl_bit_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_bit_valid` | input | 1 | level | CLK-CORE | 0 | A bit operation is requested | u_ctrl_cmd `o_bit_valid` |
| `i_bit_op` | input | 3 | data, valid with bit_valid | CLK-CORE | 0 | START, bit, STOP, pattern or release | u_ctrl_cmd `o_bit_op` |
| `i_bit_data` | input | 2 | data, valid with bit_valid | CLK-CORE | 0 | Value and drive of SDA. In receive mode 10 is a recovery pulse: pull-up on, a 0 is held, a 1 becomes a START in the same high phase (TOP DEC-033) | u_ctrl_cmd `o_bit_data` |
| `i_bit_mode` | input | 2 | data, valid with bit_valid | CLK-CORE | 0 | Open drain, push-pull or receive. A START or STOP in receive mode leaves a high SDA to the pull-up (recovery, TOP DEC-033) | u_ctrl_cmd `o_bit_mode` |
| `i_bit_timing` | input | 4 | data, valid with bit_valid | CLK-CORE | 0 | Selects the timing register set | u_ctrl_cmd `o_bit_timing` |
| `i_role_op` | input | 2 | pulse, 1 cycle each | CLK-CORE | 0 | Take or give the controller role | u_ctrl_cmd `o_role_op` |
| `o_bit_ready` | output | 1 | level | CLK-CORE | 0 | The operation is accepted | u_ctrl_cmd `i_bit_ready` |
| `o_bit_done` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | The operation has ended | u_ctrl_cmd `i_bit_done` |
| `o_bit_rdata` | output | 1 | data, valid with bit_done | CLK-CORE | 0 | SDA sampled while SCL was high | u_ctrl_cmd `i_bit_rdata` |
| `o_bit_arb_lost` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | SDA was 0 while 1 was sent | u_ctrl_cmd `i_bit_arb_lost` |
| `o_bus_state` | output | 4 | level | CLK-CORE | 0 | Bus free, START seen, target request, stretch time-out | u_ctrl_cmd `i_bus_state` |
| `o_role_state` | output | 3 | level | CLK-CORE | 0 | State of the role machine | u_ctrl_cmd `i_role_state` |
| `i_pair_valid` | input | 1 | level | CLK-CORE | 0 | A pair of bits, or a pattern, is requested | u_ctrl_hdr `o_pair_valid` |
| `i_pair_data` | input | 2 | data, valid with pair_valid | CLK-CORE | 0 | SDA for the two halves of an SCL period | u_ctrl_hdr `o_pair_data` |
| `i_pair_oe` | input | 2 | data, valid with pair_valid | CLK-CORE | 0 | SDA enable for the two halves | u_ctrl_hdr `o_pair_oe` |
| `o_pair_ready` | output | 1 | level | CLK-CORE | 0 | The pair is accepted | u_ctrl_hdr `i_pair_ready` |
| `o_pair_rdata` | output | 2 | data, valid with pair_ready | CLK-CORE | 0 | SDA sampled in the two halves of the last period | u_ctrl_hdr `i_pair_rdata` |
| `o_ctrl_scl` | output | 1 | level | CLK-CORE | 0 | SCL value of the controller | u_pad `i_ctrl_scl` |
| `o_ctrl_scl_oe` | output | 1 | level | CLK-CORE | 0 | SCL enable of the controller | u_pad `i_ctrl_scl_oe` |
| `o_ctrl_sda` | output | 1 | level | CLK-CORE | 0 | SDA value of the controller | u_pad `i_ctrl_sda` |
| `o_ctrl_sda_oe` | output | 1 | level | CLK-CORE | 0 | SDA enable of the controller | u_pad `i_ctrl_sda_oe` |
| `o_ctrl_pu_en` | output | 2 | level | CLK-CORE | 0 | Open-drain pull-up request for SCL and SDA | u_pad `i_ctrl_pu_en` |
| `o_ctrl_hk_en` | output | 2 | level | CLK-CORE | 0 | High-Keeper request for SCL and SDA | u_pad `i_ctrl_hk_en` |
| `o_drv_sel` | output | 2 | static while the bus is busy | CLK-CORE | 0 | Drive select of section 6.5.1 | u_pad `i_drv_sel` |
| `o_role_sel` | output | 1 | level | CLK-CORE | 0 | 0 = target drives, 1 = controller drives | u_pad `i_role_sel` |
| `i_scl_sync` | input | 1 | level | CLK-CORE | 1 | SCL after two flops | u_pad `o_scl_sync` |
| `i_sda_sync` | input | 1 | level | CLK-CORE | 1 | SDA after two flops | u_pad `o_sda_sync` |
| `i_cfg_bit` | input | Fields | static | CLK-CORE | Workbook | Bus type, timing registers, pull-up options, slow header select | u_csr |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| SYNC, Synchronized lines | `i_scl_sync`, `i_sda_sync` | Peer | Levels, 2 to 3 cycles after the pin |
| BITRQ, Bit requests | `i_bit_valid`, `i_bit_op`, `i_bit_data`, `i_bit_mode`, `i_bit_timing`, `o_bit_ready`, `o_bit_done`, `o_bit_rdata`, `o_bit_arb_lost`, `o_bus_state` | Peer | Valid and ready; one done pulse for each operation |
| HBIT, HDR bit pairs | `i_pair_valid`, `i_pair_data`, `i_pair_oe`, `o_pair_ready`, `o_pair_rdata` | Peer | Valid and ready, one pair for each SCL period |
| CPAD, Pad request | `o_ctrl_scl`, `o_ctrl_scl_oe`, `o_ctrl_sda`, `o_ctrl_sda_oe`, `o_ctrl_pu_en`, `o_ctrl_hk_en`, `o_drv_sel` | This module | Registered levels, TOP section 6.5 |
| CFGB, Timing settings | `i_cfg_bit` | Peer | Quasi-static |
| ROLEC, Role control | `i_role_op`, `o_role_state`, `o_role_sel` | Peer | One-cycle operation, level state |

- **Order of a bit request:** the engine takes a request while SCL is low. Its condition `w_req_bit` is 1 when the frame is open and no START or STOP is waiting, so SCL goes low also without a request. `w_stall` then holds SCL low until a request has been taken and the SDA setup time is over.

### 5.3 As-built ports

In 5.1 the rows `i_cfg_bit` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_soft_rst` | input | 1 bit | Clock and reset | u_host `o_soft_rst`, u_ctrl_cmd `i_soft_rst`, u_ctrl_hdr `i_soft_rst` |
| `o_role_ce3` | output | 1 bit | Role: bit 0 = accept the role at the next STOP, bit 1 = give the role at the next STOP | u_ctrl_cmd `i_role_ce3` |
| `i_pair_patt` | input | 1 bit | Bit pairs of the HDR engine | u_ctrl_hdr `o_pair_patt` |
| `i_pair_pu` | input | 1 bit | Bit pairs of the HDR engine | u_ctrl_hdr `o_pair_pu` |
| `o_pair_done` | output | 1 bit | Bit pairs of the HDR engine | u_ctrl_hdr `i_pair_done` |
| `i_cfg_bus_en` | input | 1 bit | Settings: role, bus and pad | u_host `o_bus_en`, u_ctrl_cmd `i_bus_en` |
| `i_cfg_sc_en` | input | [1:0] | Settings: role, bus and pad | u_csr `o_i3c_sc_ctrl_en`, u_host `i_cfg_sc_en`, u_tgt_core `i_cfg_sc_en` |
| `i_cfg_bus_type` | input | [1:0] | Settings: role, bus and pad | u_csr `o_i3c_config_bus_type`, u_ctrl_cmd `i_cfg_bus_type`, u_pad `i_cfg_bus_type` |
| `i_cfg_slow_hdr` | input | [1:0] | Settings: role, bus and pad | u_csr `o_i3c_config_slow_hdr` |
| `i_cfg_fmp_drv` | input | 1 bit | Settings: role, bus and pad | u_csr `o_i3c_pad_ctrl_fmp_drv` |
| `i_cfg_idle_pu_off` | input | 1 bit | Settings: role, bus and pad | u_csr `o_i3c_pad_ctrl_idle_pu_off` |
| `i_cfg_od_high` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_od_high` |
| `i_cfg_od_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_od_low` |
| `i_cfg_pp_high` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_pp_high` |
| `i_cfg_pp_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_pp_low` |
| `i_cfg_sdr1_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sdr12_sdr1_low` |
| `i_cfg_sdr2_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sdr12_sdr2_low` |
| `i_cfg_sdr3_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sdr34_sdr3_low` |
| `i_cfg_sdr4_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sdr34_sdr4_low` |
| `i_cfg_fm_high` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_fm_high` |
| `i_cfg_fm_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_fm_low` |
| `i_cfg_fmp_high` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_fmp_high` |
| `i_cfg_fmp_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_fmp_low` |
| `i_cfg_sm_high` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sm_high` |
| `i_cfg_sm_low` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_sm_low` |
| `i_cfg_cbp` | input | [7:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_start_cbp` |
| `i_cfg_cas` | input | [7:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_start_cas` |
| `i_cfg_i2c_hold` | input | [11:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_data_i2c_hold` |
| `i_cfg_smp_dly` | input | [7:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_data_smp_dly` |
| `i_cfg_pp_hold` | input | [7:0] | Settings: phase times in core cycles | u_csr `o_i3c_tm_data_pp_hold` |
| `i_cfg_free` | input | [15:0] | Settings: long times | u_csr `o_i3c_tm_free_free` |
| `i_cfg_tick` | input | [9:0] | Settings: long times | u_csr `o_i3c_tm_tick_tick`, u_tgt_core `i_cfg_tick` |
| `i_cfg_str_limit` | input | [15:0] | Settings: long times | u_csr `o_i3c_tm_str_limit` |
| `i_cfg_lock` | input | [15:0] | Settings: long times | u_csr `o_i3c_tm_hand_lock` |
| `i_cfg_ovl` | input | [15:0] | Settings: long times | u_csr `o_i3c_tm_hand_ovl` |
| `i_cfg_test_wait` | input | [15:0] | Settings: long times | u_csr `o_i3c_tm_test_wait` |
| `o_tick` | output | 1 bit | 1 us tick for the stall timer of the command engine | u_ctrl_cmd `i_tick` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_CTRL` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Bit engine

Makes the SCL waveform and the SDA change points from the timing registers. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_BIT_IDLE | SCL high or released; waits for a START request | None | START: `w_req_start && w_bus_free` |
| ENUM_ST_BIT_START | SDA falls while SCL is high; counts the hold time. After a target reset pattern it waits for the STOP request with SCL high | SDA low | LOW: `w_tmr_zero && !reg_patt_rst`<br>STOP: `reg_patt_rst && w_req_stop` |
| ENUM_ST_BIT_LOW | Changes SDA after the hold time; counts the low time; waits for a stretch or stall to end | SCL low | HIGH: `w_tmr_zero && !w_stall && !w_req_patt`<br>PATT: `w_req_patt` |
| ENUM_ST_BIT_HIGH | Counts the high time; samples SDA | SCL high, sample pulse | LOW: `w_tmr_zero && w_req_bit`<br>START: `w_tmr_zero && w_req_start`<br>STOP: `w_tmr_zero && w_req_stop`<br>FREE: `w_arb_lost` |
| ENUM_ST_BIT_PATT | Toggles SDA with SCL low for restart, exit or target reset | Edge counter | HIGH: `w_edge_last && w_tmr_zero` |
| ENUM_ST_BIT_STOP | SDA rises while SCL is high | SDA high, then released | FREE: `w_tmr_zero` |
| ENUM_ST_BIT_FREE | Counts the bus free time | Both lines released, pull-up on | IDLE: `w_tmr_zero && w_scl_high && w_sda_high` |

![FSM state diagram: Bit engine](figures/i3c_fsm_bit.svg)

```json
{
  "page_name": "FSM_BIT",
  "out_name": "i3c_fsm_bit.drawio",
  "function": "Bit engine",
  "initial": "ENUM_ST_BIT_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_BIT_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_START",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_LOW",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_HIGH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_PATT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_STOP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_BIT_FREE",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_BIT_IDLE",
      "dst": "ENUM_ST_BIT_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_START",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_PATT",
      "dst": "ENUM_ST_BIT_PATT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_STOP",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_FREE",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_IDLE",
      "dst": "ENUM_ST_BIT_START",
      "label": "START request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "hold time over",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_START",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "STOP after reset pattern",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "low time over",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_LOW",
      "dst": "ENUM_ST_BIT_PATT",
      "label": "pattern request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_PATT",
      "dst": "ENUM_ST_BIT_HIGH",
      "label": "pattern sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_LOW",
      "label": "next bit",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_START",
      "label": "repeated START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_STOP",
      "label": "STOP request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_HIGH",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "arbitration lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_STOP",
      "dst": "ENUM_ST_BIT_FREE",
      "label": "STOP sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_BIT_FREE",
      "dst": "ENUM_ST_BIT_IDLE",
      "label": "free time over",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "START request",
      "expression": "w_req_start && w_bus_free"
    },
    {
      "label": "hold time over",
      "expression": "w_tmr_zero && !reg_patt_rst"
    },
    {
      "label": "STOP after reset pattern",
      "expression": "reg_patt_rst && w_req_stop"
    },
    {
      "label": "low time over",
      "expression": "w_tmr_zero && !w_stall && !w_req_patt"
    },
    {
      "label": "pattern request",
      "expression": "w_req_patt"
    },
    {
      "label": "pattern sent",
      "expression": "w_edge_last && w_tmr_zero"
    },
    {
      "label": "next bit",
      "expression": "w_tmr_zero && w_req_bit"
    },
    {
      "label": "repeated START",
      "expression": "w_tmr_zero && w_req_start"
    },
    {
      "label": "STOP request",
      "expression": "w_tmr_zero && w_req_stop"
    },
    {
      "label": "arbitration lost",
      "expression": "w_arb_lost"
    },
    {
      "label": "STOP sent",
      "expression": "w_tmr_zero"
    },
    {
      "label": "free time over",
      "expression": "w_tmr_zero && w_scl_high && w_sda_high"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_BIT_IDLE": [
        300,
        300
      ],
      "ENUM_ST_BIT_START": [
        760,
        300
      ],
      "ENUM_ST_BIT_LOW": [
        1312,
        300
      ],
      "ENUM_ST_BIT_HIGH": [
        1082,
        960
      ],
      "ENUM_ST_BIT_PATT": [
        1680,
        760
      ],
      "ENUM_ST_BIT_FREE": [
        300,
        960
      ],
      "ENUM_ST_BIT_STOP": [
        560,
        600
      ]
    }
  }
}
```

*Figure 7-1. FSM state diagram: Bit engine. Source: `figures/i3c_fsm_bit.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

### 7.2 Controller role

Decides whether this IP drives SCL. It owns the select of the pad role multiplexer. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_ROLE_OFF | No role on the bus | Both lines released | ACTIVE: `w_role_en && !w_start_stby`<br>STBY: `w_role_en && w_start_stby` |
| ENUM_ST_ROLE_STBY | Target role; the controller engine is held in idle | Role select = target | LOCK: `w_accept_ok && w_stop_seen` |
| ENUM_ST_ROLE_LOCK | Drives SCL high and waits before the first START | SCL high, SDA pull-up on | ACTIVE: `w_tmr_zero` |
| ENUM_ST_ROLE_ACTIVE | Controller role | `i3c_hc_state.own` = 1 | OVLP: `w_handoff_ack && w_stop_sent` |
| ENUM_ST_ROLE_OVLP | Keeps SCL high while the new controller takes it | SCL high | WATCH: `w_tmr_zero` |
| ENUM_ST_ROLE_WATCH | Waits for a START of the new controller | SCL released, High-Keeper on | STBY: `w_start_seen`<br>TEST: `w_tmr_zero && w_bus_free` |
| ENUM_ST_ROLE_TEST | Pulls SDA low and lets SCL stay on the keeper, so that a slow new controller can still answer | SDA low, SCL released | STBY: `w_scl_low`<br>ACTIVE: `w_tmr_zero` |

From any state to ENUM_ST_ROLE_OFF: `!w_role_en && !w_frame_busy`. Software disable takes effect only between frames.

![FSM state diagram: Controller role](figures/i3c_fsm_role.svg)

```json
{
  "page_name": "FSM_ROLE",
  "out_name": "i3c_fsm_role.drawio",
  "function": "Controller role",
  "initial": "ENUM_ST_ROLE_OFF",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_ROLE_OFF",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_STBY",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_LOCK",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_ACTIVE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_OVLP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_WATCH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_ROLE_TEST",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_OFF",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_STBY",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_LOCK",
      "dst": "ENUM_ST_ROLE_LOCK",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_ACTIVE",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_OVLP",
      "dst": "ENUM_ST_ROLE_OVLP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_WATCH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_TEST",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "start as active",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_OFF",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "start as standby",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_ACTIVE",
      "dst": "ENUM_ST_ROLE_OVLP",
      "label": "role given",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_OVLP",
      "dst": "ENUM_ST_ROLE_WATCH",
      "label": "overlap over",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "START seen",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_WATCH",
      "dst": "ENUM_ST_ROLE_TEST",
      "label": "no START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_STBY",
      "label": "SCL low seen",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_TEST",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "new one silent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_STBY",
      "dst": "ENUM_ST_ROLE_LOCK",
      "label": "role accepted",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_ROLE_LOCK",
      "dst": "ENUM_ST_ROLE_ACTIVE",
      "label": "lock time over",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "start as active",
      "expression": "w_role_en && !w_start_stby"
    },
    {
      "label": "start as standby",
      "expression": "w_role_en && w_start_stby"
    },
    {
      "label": "role given",
      "expression": "w_handoff_ack && w_stop_sent"
    },
    {
      "label": "overlap over",
      "expression": "w_tmr_zero"
    },
    {
      "label": "START seen",
      "expression": "w_start_seen"
    },
    {
      "label": "no START",
      "expression": "w_tmr_zero && w_bus_free"
    },
    {
      "label": "SCL low seen",
      "expression": "w_scl_low"
    },
    {
      "label": "new one silent",
      "expression": "w_tmr_zero"
    },
    {
      "label": "role accepted",
      "expression": "w_accept_ok && w_stop_seen"
    },
    {
      "label": "lock time over",
      "expression": "w_tmr_zero"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_ROLE_OFF": [
        760,
        300
      ],
      "ENUM_ST_ROLE_STBY": [
        300,
        630
      ],
      "ENUM_ST_ROLE_LOCK": [
        760,
        630
      ],
      "ENUM_ST_ROLE_ACTIVE": [
        1220,
        630
      ],
      "ENUM_ST_ROLE_TEST": [
        760,
        960
      ],
      "ENUM_ST_ROLE_WATCH": [
        760,
        1290
      ],
      "ENUM_ST_ROLE_OVLP": [
        1220,
        1290
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_ROLE_OFF",
      "expression": "!w_role_en && !w_frame_busy",
      "note": "Software disable takes effect only between frames."
    }
  ]
}
```

*Figure 7-2. FSM state diagram: Controller role. Source: `figures/i3c_fsm_role.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: one push-pull bit with value 1 | i_clk_core, i_bit_valid, o_bit_ready, bit engine, phase timer, o_ctrl_scl, o_ctrl_sda, o_bit_done, o_bit_rdata | [MWF-01](figures/i3c_ctrl_bit_wf_bit.svg) |
| MWF-02 | MFN-02 | corner: no request in the low time: SCL stays low until a request comes | i_clk_core, i_bit_valid, o_bit_ready, bit engine, phase timer, o_ctrl_scl, o_ctrl_sda, w_stall | [MWF-02](figures/i3c_ctrl_bit_wf_stall.svg) |
| WF-002 | MFN-03 | TOP section 10.3: I2C write byte, the target stretches SCL after the acknowledge | phase, SCL, SDA, o_pad_scl, o_pad_scl_oe, o_pad_sda, o_pad_sda_oe, high timer runs, stretch timer runs | [WF-002](../figures/i3c_wf_i2c_stretch.svg) |
| WF-003 | MFN-03 | TOP section 10.3: I2C arbitration loss in address bit A5 | phase, SCL, SDA, o_pad_scl_oe, o_pad_sda_oe, bit engine state, arbitration lost, i3c_irq_raw.arb_los, o_int_hci | [WF-003](../figures/i3c_wf_i2c_arb_loss.svg) |
| WF-005 | MFN-01 | TOP section 10.3: SDR write: open-drain header, push-pull data | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-005](../figures/i3c_wf_sdr_write.svg) |
| WF-012 | MFN-05 | TOP section 10.3: controller role handoff after GETACCCR | phase, SCL, SDA, role state (old), o_pad_scl_oe (old), o_pad_scl_hk_en (old), o_pad_sda_pu_en (old), role state (new), o_pad_scl_oe (new) | [WF-012](../figures/i3c_wf_role_handoff.svg) |
| WF-016 | MFN-04 | TOP section 10.3: HDR exit pattern and target reset pattern | pattern, SCL, SDA, SDA edges, exit seen, reset pattern seen, o_ctrl_rst_per_req | [WF-016](../figures/i3c_wf_patterns.svg) |
| WF-018 | MFN-02 | TOP section 10.3: the transmit queue is empty in the middle of a write | phase, SCL, SDA, transmit words, sequencer state, stall timer runs, transmit queue push, response error | [WF-018](../figures/i3c_wf_tx_underrun.svg) |
| WF-020 | MFN-05 | TOP section 10.3: the new controller stays silent, the old one takes the role back | phase, SCL, SDA, role state, o_pad_scl_oe, o_pad_scl_hk_en, o_pad_sda_pu_en, o_pad_sda_oe, i3c_sc_int.ho_ce3 | [WF-020](../figures/i3c_wf_handoff_ce3.svg) |

![MWF-01: one push-pull bit with value 1](figures/i3c_ctrl_bit_wf_bit.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p..........."
   }
  ],
  [
   "Request",
   {
    "name": "i_bit_valid",
    "wave": "1..0........"
   },
   {
    "name": "o_bit_ready",
    "wave": "0.10........"
   }
  ],
  [
   "Engine",
   {
    "name": "bit engine",
    "wave": "=.=...=...=.",
    "data": [
     "HIGH",
     "LOW",
     "HIGH",
     "LOW"
    ]
   },
   {
    "name": "phase timer",
    "wave": "============",
    "data": [
     "1",
     "0",
     "3",
     "2",
     "1",
     "0",
     "3",
     "2",
     "1",
     "0",
     "3",
     "2"
    ]
   }
  ],
  [
   "Lines",
   {
    "name": "o_ctrl_scl",
    "wave": "1.0...1...0."
   },
   {
    "name": "o_ctrl_sda",
    "wave": "0..1........"
   }
  ],
  [
   "Result",
   {
    "name": "o_bit_done",
    "wave": "0.........10"
   },
   {
    "name": "o_bit_rdata",
    "wave": "x.........=x",
    "data": [
     "1"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-01: one push-pull bit with value 1"
 },
 "foot": {
  "text": "One cell is one clock cycle. Low and high time are 4 cycles in this example."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: SCL stays low until a request comes](figures/i3c_ctrl_bit_wf_stall.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p....|......"
   }
  ],
  [
   "Request",
   {
    "name": "i_bit_valid",
    "wave": "0....|.10..."
   },
   {
    "name": "o_bit_ready",
    "wave": "0....|.10..."
   }
  ],
  [
   "Engine",
   {
    "name": "bit engine",
    "wave": "==...|....=.",
    "data": [
     "HIGH",
     "LOW",
     "HIGH"
    ]
   },
   {
    "name": "phase timer",
    "wave": "=====|..====",
    "data": [
     "0",
     "3",
     "2",
     "1",
     "0",
     "1",
     "0",
     "3",
     "2"
    ]
   }
  ],
  [
   "Lines",
   {
    "name": "o_ctrl_scl",
    "wave": "10...|....1."
   },
   {
    "name": "o_ctrl_sda",
    "wave": "0....|..1..."
   }
  ],
  [
   "Engine",
   {
    "name": "w_stall",
    "wave": "01...|..0..."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: SCL stays low until a request comes"
 },
 "foot": {
  "text": "One cell is one clock cycle. After the late request the setup time of SDA is still kept."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_config.bus_type`, `i3c_config.slow_hdr` | rw | Electrical mode and first header |
| `i3c_tm_*` | rw | All times |
| `i3c_pad_ctrl` | rw | Pull-up and drive options |
| `i3c_hc_state.own` | ro | Role |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Phase counter to state, DP-002: about 9 levels, counted from the structure | Registered zero flag; within target |

Area and power estimate: about 120 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset releases both lines and selects the target side of the role multiplexer.
- Arbitration loss wins over every other exit of the high phase.
- A time value of 0 acts as 1.
- On an I2C bus the high time starts only when SCL is seen high. On an I3C bus it starts at the SCL output.
- In the role test SCL is not driven until the second wait has ended, so a late new controller causes no contention.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-003, TEST-021 | Bit request: one SCL period, sampled SDA |
| MFN-02 | Simulation: TEST-012 | No request at the end of the low time: SCL stays low |
| MFN-03 | Simulation: TEST-003, TEST-021 | SCL or SDA held low by another device: longer low time, or both lines released |
| MFN-04 | Simulation: TEST-001, TEST-021 | Pattern request: SDA edges while SCL is low |
| MFN-05 | Simulation: TEST-005, TEST-006 | Role operation: role select, overlap, test |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
