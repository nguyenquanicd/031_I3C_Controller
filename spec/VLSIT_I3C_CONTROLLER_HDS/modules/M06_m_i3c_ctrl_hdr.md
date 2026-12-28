---
module: "m_i3c_ctrl_hdr"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M06. m_i3c_ctrl_hdr module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_ctrl_hdr.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_ctrl_hdr` |
| Parent and instance names | m_i3c_top / u_ctrl_hdr |
| Purpose | Builds and checks HDR-DDR words and HDR-BT blocks for the controller. |
| TOP requirements implemented | REQ-FUNC-006, REQ-FUNC-007 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | HDR-DDR framing with parity and CRC-5 | `PARA_EN_HDR_DDR` = 1 | REQ-FUNC-006 |
| MF-02 | HDR-BT framing with CRC-16 and CRC-32 on one line | `PARA_EN_HDR_BT` = 1 | REQ-FUNC-007 |
| MF-03 | The module is removed | Both parameters 0 | REQ-FUNC-006 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Send a word or block | Byte available | Bit pairs to the bit engine | 2 to the first pair | REQ-FUNC-006 |
| MFN-02 | Receive and check | Read accepted | Bytes to the command engine | 2 after the last pair | REQ-FUNC-006 |
| MFN-03 | Report an error | Parity or checksum wrong | Error code with the done pulse | 1 | REQ-FUNC-006 |
| MFN-04 | Error injection | `i_inj_hdr` = 1 while a read runs | The next parity or checksum check fails, reported as in MFN-03 | 1 | REQ-FUNC-006 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Checksum unit | function | Computes CRC-5 over 16 bits, or CRC-16 and CRC-32 over 8 bits, one step for each cycle (DP-004). | Checksum (32) | `w_crc_clr`, `w_crc_en` (HDR engine); port group INJH | `w_crc_ok`, `reg_crc` (HDR engine) |
| Word builder | function | Joins bytes into words, adds preamble and parity, and splits received words into bytes. | Word (20), byte count (16) | `w_word_next` (HDR engine); port group STRM; port group INJH | `w_word_ready`, `w_par_err`, `w_last_word` (HDR engine); port group STRM |
| HDR engine | function | State machine of the frame (section 7). | State (3) | `w_crc_ok`, `reg_crc` (Checksum unit); `w_word_ready`, `w_par_err`, `w_last_word` (Word builder); `w_word_done` (Pair shifter); port group CTL | `w_crc_clr`, `w_crc_en` (Checksum unit); `w_word_next` (Word builder); `w_shift_load`, `w_patt_sel` (Pair shifter); port group CTL |
| Pair shifter | function | Shifts two bits for each SCL period in both directions and keeps the enable for each half. | Shift register (20), count (4) | `w_shift_load`, `w_patt_sel` (HDR engine); port group HBIT | `w_word_done` (HDR engine); port group HBIT |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_ctrl_hdr](figures/m_i3c_ctrl_hdr_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_ctrl_hdr_block_diagram.drawio",
  "table_suffix": "M_I3C_CTRL_HDR",
  "layout": {
    "gap_h": 170,
    "gap_v": 190,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_ctrl_hdr",
      "(m_i3c_ctrl_hdr)"
    ],
    "block_label": [
      "u_ctrl_hdr",
      "(m_i3c_ctrl_hdr)"
    ],
    "block_row": [
      "m_i3c_ctrl_hdr",
      "Builds and checks HDR-DDR words and HDR-BT blocks for the controller.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_ctrl_hdr frame",
    "Builds and checks HDR-DDR words and HDR-BT blocks for the controller.",
    "Section 1"
  ],
  "frame_interfaces": [
    "STRM",
    "CTL",
    "HBIT",
    "INJH"
  ],
  "blocks": [
    {
      "key": "crc",
      "label": [
        "Checksum unit",
        "(function)"
      ],
      "width": 180,
      "row": 0,
      "col": 1,
      "row_name": "Checksum unit (function)",
      "function": "Computes CRC-5 over 16 bits, or CRC-16 and CRC-32 over 8 bits, one step for each cycle (DP-004).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "wrd",
      "label": [
        "Word builder",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Word builder (function)",
      "function": "Joins bytes into words, adds preamble and parity, and splits received words into bytes.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "fsm",
      "label": [
        "HDR engine",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 1,
      "row_name": "HDR engine (function)",
      "function": "State machine of the frame (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "shf",
      "label": [
        "Pair shifter",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 2,
      "row_name": "Pair shifter (function)",
      "function": "Shifts two bits for each SCL period in both directions and keeps the enable for each half.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "CRCV",
      "src": "crc",
      "src_side": "B",
      "dst": "fsm",
      "dst_side": "T"
    },
    {
      "id": "WRD",
      "src": "wrd",
      "src_side": "R",
      "dst": "fsm",
      "dst_side": "L"
    },
    {
      "id": "SHF",
      "src": "fsm",
      "src_side": "R",
      "dst": "shf",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "STRM",
      "block": "wrd",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "STRM",
        "Byte stream"
      ]
    },
    {
      "id": "CTL",
      "block": "fsm",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "CTL",
        "Transfer control"
      ]
    },
    {
      "id": "HBIT",
      "block": "shf",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "HBIT",
        "Bit pairs"
      ]
    },
    {
      "id": "INJH",
      "block": "crc",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "INJH",
        "Error injection"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "CRCV",
      "name": "Checksum",
      "category": "Internal",
      "active": "Checksum unit starts",
      "signals": "Checksum unit -> HDR engine: w_crc_ok, reg_crc; HDR engine -> Checksum unit: w_crc_clr, w_crc_en"
    },
    {
      "id": "WRD",
      "name": "Word control",
      "category": "Internal",
      "active": "Word builder starts",
      "signals": "Word builder -> HDR engine: w_word_ready, w_par_err, w_last_word; HDR engine -> Word builder: w_word_next"
    },
    {
      "id": "SHF",
      "name": "Shift control",
      "category": "Internal",
      "active": "HDR engine starts",
      "signals": "HDR engine -> Pair shifter: w_shift_load, w_patt_sel; Pair shifter -> HDR engine: w_word_done"
    },
    {
      "id": "STRM",
      "name": "Byte stream",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_hdr_tx_valid, i_hdr_tx_data, i_hdr_rx_ready; out: o_hdr_tx_ready, o_hdr_rx_valid, o_hdr_rx_data"
    },
    {
      "id": "CTL",
      "name": "Transfer control",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_hdr_start, i_hdr_mode, i_hdr_cmd, i_hdr_len; out: o_hdr_done, o_hdr_err"
    },
    {
      "id": "HBIT",
      "name": "Bit pairs",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_pair_ready, i_pair_rdata; out: o_pair_valid, o_pair_data, o_pair_oe"
    },
    {
      "id": "INJH",
      "name": "Error injection",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_inj_hdr (also used by the parity check of the Word builder)"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_ctrl_hdr. Source: `figures/m_i3c_ctrl_hdr_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_hdr_start` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Enters HDR framing after the enter command | u_ctrl_cmd `o_hdr_start` |
| `i_hdr_mode` | input | 1 | static during a transfer | CLK-CORE | 0 | 0 = HDR-DDR, 1 = HDR-BT | u_ctrl_cmd `o_hdr_mode` |
| `i_hdr_cmd` | input | 40 | data, stable during a transfer | CLK-CORE | 0 | Address, direction and command bytes | u_ctrl_cmd `o_hdr_cmd` |
| `i_hdr_len` | input | 16 | data, stable during a transfer | CLK-CORE | 0 | Length in bytes | u_ctrl_cmd `o_hdr_len` |
| `i_hdr_tx_valid` | input | 1 | level | CLK-CORE | 0 | A byte to send is available | u_ctrl_cmd `o_hdr_tx_valid` |
| `i_hdr_tx_data` | input | 8 | data, valid with hdr_tx_valid | CLK-CORE | 0 | Byte to send | u_ctrl_cmd `o_hdr_tx_data` |
| `i_hdr_rx_ready` | input | 1 | level | CLK-CORE | 0 | A received byte can be taken | u_ctrl_cmd `o_hdr_rx_ready` |
| `o_hdr_tx_ready` | output | 1 | level | CLK-CORE | 0 | Takes the byte | u_ctrl_cmd `i_hdr_tx_ready` |
| `o_hdr_rx_valid` | output | 1 | level | CLK-CORE | 0 | A received byte is offered | u_ctrl_cmd `i_hdr_rx_valid` |
| `o_hdr_rx_data` | output | 8 | data, valid with hdr_rx_valid | CLK-CORE | 0 | Received byte | u_ctrl_cmd `i_hdr_rx_data` |
| `o_hdr_done` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | The exit pattern has been sent | u_ctrl_cmd `i_hdr_done` |
| `o_hdr_err` | output | 4 | data, valid with hdr_done | CLK-CORE | 0 | Error code of section 12 | u_ctrl_cmd `i_hdr_err` |
| `o_pair_valid` | output | 1 | level | CLK-CORE | 0 | A pair of bits, or a pattern, is requested | u_ctrl_bit `i_pair_valid` |
| `o_pair_data` | output | 2 | data, valid with pair_valid | CLK-CORE | 0 | SDA for the two halves of an SCL period | u_ctrl_bit `i_pair_data` |
| `o_pair_oe` | output | 2 | data, valid with pair_valid | CLK-CORE | 0 | SDA enable for the two halves | u_ctrl_bit `i_pair_oe` |
| `i_pair_ready` | input | 1 | level | CLK-CORE | 0 | The pair is accepted | u_ctrl_bit `o_pair_ready` |
| `i_pair_rdata` | input | 2 | data, valid with pair_ready | CLK-CORE | 0 | SDA sampled in the two halves of the last period | u_ctrl_bit `o_pair_rdata` |
| `i_inj_hdr` | input | 1 | level | CLK-CORE | 0 | Error injection: 1 inverts one received check bit in front of the parity and checksum checks | Parent, injection level of the safety monitor |

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| STRM, Byte stream | `i_hdr_tx_valid`, `i_hdr_tx_data`, `o_hdr_tx_ready`, `o_hdr_rx_valid`, `o_hdr_rx_data`, `i_hdr_rx_ready` | Peer | Valid and ready |
| CTL, Transfer control | `i_hdr_start`, `i_hdr_mode`, `i_hdr_cmd`, `i_hdr_len`, `o_hdr_done`, `o_hdr_err` | Peer | Start pulse, one done pulse with the error |
| HBIT, Bit pairs | `o_pair_valid`, `o_pair_data`, `o_pair_oe`, `i_pair_ready`, `i_pair_rdata` | This module | Valid and ready, one pair for each SCL period |
| INJH, Error injection | `i_inj_hdr` | Peer | Level; 0 in normal operation |

### 5.3 As-built ports

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_soft_rst` | input | 1 bit | Clock and reset | u_host `o_soft_rst`, u_ctrl_cmd `i_soft_rst`, u_ctrl_bit `i_soft_rst` |
| `i_hdr_leave` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_leave` |
| `i_hdr_keep` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_keep` |
| `i_hdr_crc32` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_crc32` |
| `i_hdr_dly_off` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_dly_off` |
| `i_hdr_old_frm` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_old_frm` |
| `i_hdr_end_cfg` | input | [2:0] | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_end_cfg` |
| `i_hdr_abort` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_abort` |
| `i_hdr_blk_ok` | input | 1 bit | Transfer control of the command engine; the fields are stable during a transfer | u_ctrl_cmd `o_hdr_blk_ok` |
| `o_hdr_stall` | output | 1 bit | Byte stream | u_ctrl_cmd `i_hdr_stall` |
| `o_hdr_kept` | output | 1 bit | Result | u_ctrl_cmd `i_hdr_kept` |
| `o_hdr_cnt` | output | [15:0] | Result | u_ctrl_cmd `i_hdr_cnt` |
| `o_pair_patt` | output | 1 bit | Bit pairs of the bit engine | u_ctrl_bit `i_pair_patt` |
| `o_pair_pu` | output | 1 bit | Bit pairs of the bit engine | u_ctrl_bit `i_pair_pu` |
| `i_pair_done` | input | 1 bit | Bit pairs of the bit engine | u_ctrl_bit `o_pair_done` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_CTRL` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Controller HDR engine

Frames HDR-DDR words and HDR-BT blocks and checks parity and checksum. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_CHDR_IDLE | Waits for the HDR start | None | HEAD: `w_hdr_start` |
| ENUM_ST_CHDR_HEAD | Sends the HDR-DDR command word or the HDR-BT header | Checksum preset | TURN: `w_word_done` |
| ENUM_ST_CHDR_TURN | Releases SDA and samples the answer of the target | None | DATA: `w_bit_done && w_accept && w_has_data`<br>EXIT: `w_bit_done && (!w_accept \|\| !w_has_data)` |
| ENUM_ST_CHDR_DATA | Moves words or blocks | Queue pop or push, checksum update | CRC: `w_word_done && (w_last_word \|\| w_early_end \|\| w_abort)` |
| ENUM_ST_CHDR_CRC | Sends or checks the checksum | Error flags | RSTRT: `w_word_done && w_keep_hdr && !w_abort`<br>EXIT: `w_word_done && (!w_keep_hdr \|\| w_abort)` |
| ENUM_ST_CHDR_RSTRT | Sends the HDR restart pattern | Pattern request | HEAD: `w_patt_done` |
| ENUM_ST_CHDR_EXIT | Sends the HDR exit pattern | Pattern request | IDLE: `w_patt_done` |

![FSM state diagram: Controller HDR engine](figures/i3c_fsm_chdr.svg)

```json
{
  "page_name": "FSM_CHDR",
  "out_name": "i3c_fsm_chdr.drawio",
  "function": "Controller HDR engine",
  "initial": "ENUM_ST_CHDR_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_CHDR_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_HEAD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_TURN",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_CRC",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_RSTRT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CHDR_EXIT",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_CHDR_IDLE",
      "dst": "ENUM_ST_CHDR_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_HEAD",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_TURN",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_DATA",
      "dst": "ENUM_ST_CHDR_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_CRC",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_RSTRT",
      "dst": "ENUM_ST_CHDR_RSTRT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_EXIT",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CHDR_IDLE",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_HEAD",
      "dst": "ENUM_ST_CHDR_TURN",
      "label": "header sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_DATA",
      "label": "accepted",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_TURN",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "refused or empty",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_DATA",
      "dst": "ENUM_ST_CHDR_CRC",
      "label": "data ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_RSTRT",
      "label": "next transfer",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_CRC",
      "dst": "ENUM_ST_CHDR_EXIT",
      "label": "last transfer",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_RSTRT",
      "dst": "ENUM_ST_CHDR_HEAD",
      "label": "restart sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CHDR_EXIT",
      "dst": "ENUM_ST_CHDR_IDLE",
      "label": "exit sent",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "HDR entered",
      "expression": "w_hdr_start"
    },
    {
      "label": "header sent",
      "expression": "w_word_done"
    },
    {
      "label": "accepted",
      "expression": "w_bit_done && w_accept && w_has_data"
    },
    {
      "label": "refused or empty",
      "expression": "w_bit_done && (!w_accept || !w_has_data)"
    },
    {
      "label": "data ended",
      "expression": "w_word_done && (w_last_word || w_early_end || w_abort)"
    },
    {
      "label": "next transfer",
      "expression": "w_word_done && w_keep_hdr && !w_abort"
    },
    {
      "label": "last transfer",
      "expression": "w_word_done && (!w_keep_hdr || w_abort)"
    },
    {
      "label": "restart sent",
      "expression": "w_patt_done"
    },
    {
      "label": "exit sent",
      "expression": "w_patt_done"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_CHDR_IDLE": [
        300,
        630
      ],
      "ENUM_ST_CHDR_HEAD": [
        760,
        300
      ],
      "ENUM_ST_CHDR_TURN": [
        760,
        630
      ],
      "ENUM_ST_CHDR_DATA": [
        1220,
        630
      ],
      "ENUM_ST_CHDR_CRC": [
        1680,
        630
      ],
      "ENUM_ST_CHDR_RSTRT": [
        1404,
        300
      ],
      "ENUM_ST_CHDR_EXIT": [
        1128,
        960
      ]
    }
  }
}
```

*Figure 7-1. FSM state diagram: Controller HDR engine. Source: `figures/i3c_fsm_chdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: HDR-DDR write: command word, first data word | i_hdr_start, HDR engine, i_hdr_tx_valid, o_hdr_tx_ready, o_pair_valid, o_pair_data, i_pair_ready | [MWF-01](figures/i3c_ctrl_hdr_wf_word.svg) |
| MWF-02 | MFN-03 | error: 0x2: read word with wrong parity | HDR engine, i_pair_ready, i_pair_rdata, w_par_err, o_hdr_rx_valid, o_hdr_done, o_hdr_err | [MWF-02](figures/i3c_ctrl_hdr_wf_parity.svg) |
| WF-013 | MFN-02, MFN-03 | TOP section 10.3: HDR-DDR read, the CRC check fails | HDR word, SDA driver, HDR engine state, receive queue push, CRC error, response error, o_int_hci | [WF-013](../figures/i3c_wf_ddr_read_crc.svg) |
| WF-014 | MFN-01 | TOP section 10.3: HDR-BT write of one block of 32 bytes | i3c_bt_ctrl.start, i3c_bt_sts.busy, i3c_irq_raw.bt_done, i3c_bt_sts.err, frame, SDA driver, HDR engine state | [WF-014](../figures/i3c_wf_bt_write.svg) |

![MWF-01: HDR-DDR write: command word, first data word](figures/i3c_ctrl_hdr_wf_word.svg)

```wavedrom
{
 "signal": [
  [
   "Control",
   {
    "name": "i_hdr_start",
    "wave": "010...|........|."
   }
  ],
  [
   "State",
   {
    "name": "HDR engine",
    "wave": "=.=...|...=.=..|.",
    "data": [
     "IDLE",
     "HEAD",
     "TURN",
     "DATA"
    ]
   }
  ],
  [
   "Stream",
   {
    "name": "i_hdr_tx_valid",
    "wave": "0.....|...1....|."
   },
   {
    "name": "o_hdr_tx_ready",
    "wave": "0.....|....1010|."
   }
  ],
  [
   "Pairs",
   {
    "name": "o_pair_valid",
    "wave": "0..1..|........|."
   },
   {
    "name": "o_pair_data",
    "wave": "x..=.=|.=.=.=..|.",
    "data": [
     "preamble",
     "command",
     "parity",
     "turn",
     "bytes 0, 1"
    ]
   },
   {
    "name": "i_pair_ready",
    "wave": "0...10|10101010|."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: HDR-DDR write: command word, first data word"
 },
 "foot": {
  "text": "Cells show order. One pair takes one SCL period."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: read word with wrong parity](figures/i3c_ctrl_hdr_wf_parity.svg)

```wavedrom
{
 "signal": [
  [
   "State",
   {
    "name": "HDR engine",
    "wave": "=....=|=|.=.",
    "data": [
     "DATA",
     "CRC",
     "EXIT",
     "IDLE"
    ]
   }
  ],
  [
   "Pairs",
   {
    "name": "i_pair_ready",
    "wave": "01010.|.|..."
   },
   {
    "name": "i_pair_rdata",
    "wave": "=.=.x.|.|...",
    "data": [
     "data",
     "parity"
    ]
   }
  ],
  [
   "Check",
   {
    "name": "w_par_err",
    "wave": "0...10|.|..."
   }
  ],
  [
   "Stream",
   {
    "name": "o_hdr_rx_valid",
    "wave": "0.....|.|..."
   }
  ],
  [
   "Result",
   {
    "name": "o_hdr_done",
    "wave": "0.....|.|.10"
   },
   {
    "name": "o_hdr_err",
    "wave": "x.....|.|.=x",
    "data": [
     "0x2"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-02: read word with wrong parity"
 },
 "foot": {
  "text": "Cells show order. The transfer ends with the exit pattern."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

None. The parent supplies all settings.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | CRC-32 over 8 bits, DP-004: about 8 levels, counted from the structure | Within target |

Area and power estimate: about 150 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset clears the state; the checksum is preset at each header.
- An early end by the target goes to the checksum state at once, and the bytes that were not sent are not covered.
- With HDR-BT and a length of 0 there is no checksum block.
- A missing byte stalls SCL only at the points that REF-003 section 6.2.3.4.7 allows.
- The error injection acts only on received check bits, so it has an effect only in reads. In HDR-DDR it inverts parity bit 0 of a data word and bit 0 of the received CRC-5. In HDR-BT it enters the parity of the control byte and inverts bit 0 of each received checksum byte.
- A level that is held from the start of a read gives a parity error at the first word or block. It gives a checksum error when it rises after the last parity check.
- The injection does not touch the data bytes. A real error in the inverted bit is hidden while the level is 1.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-007 | Byte available: bit pairs to the bit engine |
| MFN-02 | Simulation: TEST-007 | Read accepted: bytes to the command engine |
| MFN-03 | Simulation: TEST-007 | Parity or checksum wrong: error code with the done pulse |
| MFN-04 | Simulation of the engine pair (controller and target) outside the test list of the IP | HDR-DDR and HDR-BT reads with CRC-5, CRC-16 and CRC-32: error code 2 for parity, 1 for the checksum; a write is not affected |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
