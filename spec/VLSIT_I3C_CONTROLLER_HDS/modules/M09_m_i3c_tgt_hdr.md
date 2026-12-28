---
module: "m_i3c_tgt_hdr"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M09. m_i3c_tgt_hdr module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_tgt_hdr.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_hdr` |
| Parent and instance names | m_i3c_top / u_tgt_hdr |
| Purpose | Receives and sends HDR-DDR words and HDR-BT blocks on both SCL edges. |
| TOP requirements implemented | REQ-FUNC-006, REQ-FUNC-007, REQ-IF-010 |
| Clock and reset domains | CLK-SCL both edges, `i_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | HDR-DDR | `PARA_EN_HDR_DDR` = 1 | REQ-FUNC-006 |
| MF-02 | HDR-BT on one line, SCL from the controller | `PARA_EN_HDR_BT` = 1 | REQ-FUNC-007 |
| MF-03 | The module is removed | Both parameters 0 | REQ-FUNC-006 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Receive words | Write to an own address | Bytes pushed | Half an SCL period | REQ-FUNC-006 |
| MFN-02 | Send words | Read from an own address | SDA on both edges | 12 ns at the pad | REQ-IF-010 |
| MFN-03 | Report an error | Parity or checksum wrong | `o_hdr_crc_err`, engine waits for a pattern | One SCL period | REQ-FUNC-006 |
| MFN-04 | Error injection | `i_inj_hdr` = 1 while a write runs | The next parity or checksum check fails, reported as in MFN-03 | One SCL period | REQ-FUNC-006 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Checksum unit | function | Computes the checksum over two bits for each SCL period. | Checksum (32) | `w_crc_en`, `w_crc_clr` (HDR engine); port group INJT | `w_crc_ok` (HDR engine); port group HERR |
| Pair sampler | function | Samples SDA on each edge and joins two bits in the falling-edge domain. | Edge flops (2), pair (2) | port group HIN | `reg_pair` (HDR engine) |
| HDR engine | function | State machine of the frame (section 7). | State (3), bit count (5) | `w_crc_ok` (Checksum unit); `reg_pair` (Pair sampler); `w_tx_word` (Byte packer) | `w_crc_en`, `w_crc_clr` (Checksum unit); `w_pair_out`, `w_pair_en` (Output former); `w_word_last`, `w_word_data` (Byte packer) |
| Output former | function | One value flop and one enable flop for each edge, joined by library XOR cells in the pad stage (PAD-03). | Value (2), enable (2) | `w_pair_out`, `w_pair_en` (HDR engine) | port group HOUT |
| Byte packer | function | Moves bytes between the 20-bit word or block and the byte crossing. Mark 3 of an entry is a data byte that also ends the message; bit 10 then tells a framing error from an early end (DEC-031). | Word (20), byte count (6) | `w_word_last`, `w_word_data` (HDR engine); port group HBYTE; port group CFGH | `w_tx_word` (HDR engine); port group HBYTE |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_tgt_hdr](figures/m_i3c_tgt_hdr_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_tgt_hdr_block_diagram.drawio",
  "table_suffix": "M_I3C_TGT_HDR",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_tgt_hdr",
      "(m_i3c_tgt_hdr)"
    ],
    "block_label": [
      "u_tgt_hdr",
      "(m_i3c_tgt_hdr)"
    ],
    "block_row": [
      "m_i3c_tgt_hdr",
      "Receives and sends HDR-DDR words and HDR-BT blocks on both SCL edges.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_hdr frame",
    "Receives and sends HDR-DDR words and HDR-BT blocks on both SCL edges.",
    "Section 1"
  ],
  "frame_interfaces": [
    "HIN",
    "HOUT",
    "HBYTE",
    "HERR",
    "CFGH",
    "INJT"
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
      "function": "Computes the checksum over two bits for each SCL period.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "inp",
      "label": [
        "Pair sampler",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Pair sampler (function)",
      "function": "Samples SDA on each edge and joins two bits in the falling-edge domain.",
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
      "key": "out",
      "label": [
        "Output former",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 2,
      "row_name": "Output former (function)",
      "function": "One value flop and one enable flop for each edge, joined by library XOR cells in the pad stage (PAD-03).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "byt",
      "label": [
        "Byte packer",
        "(function)"
      ],
      "width": 160,
      "row": 2,
      "col": 1,
      "row_name": "Byte packer (function)",
      "function": "Moves bytes between the 20-bit word or block and the byte crossing.",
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
      "id": "PAIR",
      "src": "inp",
      "src_side": "R",
      "dst": "fsm",
      "dst_side": "L"
    },
    {
      "id": "ODRV",
      "src": "fsm",
      "src_side": "R",
      "dst": "out",
      "dst_side": "L"
    },
    {
      "id": "WORD",
      "src": "fsm",
      "src_side": "B",
      "dst": "byt",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "HIN",
      "block": "inp",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "HIN",
        "Mode and pin"
      ]
    },
    {
      "id": "HOUT",
      "block": "out",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "HOUT",
        "SDA request"
      ]
    },
    {
      "id": "HBYTE",
      "block": "byt",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "HBYTE",
        "Bytes"
      ]
    },
    {
      "id": "HERR",
      "block": "crc",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "HERR",
        "Error"
      ]
    },
    {
      "id": "CFGH",
      "block": "byt",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGH",
        "Settings"
      ]
    },
    {
      "id": "INJT",
      "block": "crc",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "INJT",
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
      "signals": "Checksum unit -> HDR engine: w_crc_ok; HDR engine -> Checksum unit: w_crc_en, w_crc_clr"
    },
    {
      "id": "PAIR",
      "name": "Bit pairs",
      "category": "Internal",
      "active": "Pair sampler starts",
      "signals": "Pair sampler -> HDR engine: reg_pair"
    },
    {
      "id": "ODRV",
      "name": "Output bits",
      "category": "Internal",
      "active": "HDR engine starts",
      "signals": "HDR engine -> Output former: w_pair_out, w_pair_en"
    },
    {
      "id": "WORD",
      "name": "Words",
      "category": "Internal",
      "active": "HDR engine starts",
      "signals": "HDR engine -> Byte packer: w_word_last, w_word_data; Byte packer -> HDR engine: w_tx_word"
    },
    {
      "id": "HIN",
      "name": "Mode and pin",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_hdr_active, i_hdr_mode_sel, i_hdr_sda_in, i_hdr_restart, i_clk_scl, i_rst_n_scl"
    },
    {
      "id": "HOUT",
      "name": "SDA request",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_hdr_sda_pair, o_hdr_oe"
    },
    {
      "id": "HBYTE",
      "name": "Bytes",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_hdr_tx_byte; out: o_hdr_rx_push, o_hdr_rx_byte, o_hdr_tx_pop"
    },
    {
      "id": "HERR",
      "name": "Error",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_hdr_crc_err"
    },
    {
      "id": "CFGH",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_hdr"
    },
    {
      "id": "INJT",
      "name": "Error injection",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_inj_hdr (also used by the parity checks of the HDR engine)"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_tgt_hdr. Source: `figures/m_i3c_tgt_hdr_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_scl` | input | 1 | clock | CLK-SCL | Stopped | SCL clock after the scan multiplexer | u_pad `o_clk_scl` |
| `i_rst_n_scl` | input | 1 | reset | CLK-SCL | 0 in reset | Reset of the SCL and SDA domains, active low | u_pad `o_rst_n_scl` |
| `i_hdr_active` | input | 1 | level | CLK-SCL | 0 | An HDR mode runs on the bus | u_tgt_sdr `o_hdr_active` |
| `i_hdr_mode_sel` | input | 1 | static during the mode | CLK-SCL | 0 | 0 = HDR-DDR, 1 = HDR-BT | u_tgt_sdr `o_hdr_mode_sel` |
| `i_hdr_tx_byte` | input | 8 + 1 | data, valid when a read runs | CLK-SCL | 0 | Byte to send and last mark | u_tgt_sdr `o_hdr_tx_byte` |
| `i_hdr_sda_in` | input | 1 | level | CLK-SCL | 0 | SDA pin | u_tgt_sdr `o_hdr_sda_in` |
| `i_hdr_restart` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | HDR restart pattern seen | u_tgt_sdr `o_hdr_restart` |
| `o_hdr_sda_pair` | output | 2 | level | CLK-SCL | 0 | SDA for the two SCL halves | u_tgt_sdr `i_hdr_sda_pair` |
| `o_hdr_oe` | output | 2 | level | CLK-SCL | 0 | SDA enable for the two halves | u_tgt_sdr `i_hdr_oe` |
| `o_hdr_rx_push` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte was received | u_tgt_sdr `i_hdr_rx_push` |
| `o_hdr_rx_byte` | output | 8 + 2 | data, valid with hdr_rx_push | CLK-SCL | 0 | Byte and marks | u_tgt_sdr `i_hdr_rx_byte` |
| `o_hdr_tx_pop` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | Takes the byte | u_tgt_sdr `i_hdr_tx_pop` |
| `o_hdr_crc_err` | output | 1 | level | CLK-SCL | 0 | The checksum or a parity was wrong | u_tgt_sdr `i_hdr_crc_err` |
| `i_cfg_hdr` | input | Fields | static | CLK-SCL | Workbook | Mode enables, address, checksum type support | u_csr |
| `i_inj_hdr` | input | 1 | level | CLK-SCL | 0 | Error injection: 1 inverts one received check bit in front of the parity and checksum checks | u_tgt_cdc `o_inj_hdr_scl` |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| HIN, Mode and pin | `i_hdr_active`, `i_hdr_mode_sel`, `i_hdr_sda_in`, `i_hdr_restart`, `i_clk_scl`, `i_rst_n_scl` | Peer | Level; restart is a pulse |
| HOUT, SDA request | `o_hdr_sda_pair`, `o_hdr_oe` | This module | Registered on SCL edges |
| HBYTE, Bytes | `o_hdr_rx_push`, `o_hdr_rx_byte`, `i_hdr_tx_byte`, `o_hdr_tx_pop` | This module | One pulse for each byte, no back-pressure |
| HERR, Error | `o_hdr_crc_err` | This module | Level until the next header |
| CFGH, Settings | `i_cfg_hdr` | Peer | Quasi-static, CDC-006 |
| INJT, Error injection | `i_inj_hdr` | Peer | Level, synchronized to SCL; 0 in normal operation |

### 5.3 As-built ports

In 5.1 the rows `i_cfg_hdr` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `o_hdr_addr` | output | [6:0] | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | u_tgt_sdr `i_hdr_addr` |
| `o_hdr_rnw` | output | 1 bit | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | u_tgt_sdr `i_hdr_rnw` |
| `i_hdr_match` | input | 1 bit | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | u_tgt_sdr `o_hdr_match` |
| `i_hdr_rd_ok` | input | 1 bit | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | u_tgt_sdr `o_hdr_rd_ok` |
| `i_hdr_tx_empty` | input | 1 bit | Bytes to send | u_tgt_sdr `o_hdr_tx_empty` |
| `i_hdr_tx_len` | input | [15:0] | Bytes to send | u_tgt_core `o_tx_len` |
| `i_cfg_ddr_en` | input | 1 bit | Settings, quasi-static | u_host `o_tgt_ddr_en`, u_tgt_sdr `i_cfg_ddr_en`, u_tgt_ccc `i_cfg_ddr_en` |
| `i_cfg_bt_en` | input | 1 bit | Settings, quasi-static | u_host `o_tgt_bt_en`, u_tgt_sdr `i_cfg_bt_en`, u_tgt_ccc `i_cfg_bt_en` |
| `i_cfg_end_crc` | input | 1 bit | Settings, quasi-static | u_tgt_ccc `o_ccc_end_crc` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Target HDR engine

Receives and sends HDR-DDR words and HDR-BT blocks. Clock CLK-SCL, both edges. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_THDR_IDLE | Waits for an HDR mode that is enabled | None | HEAD: `w_hdr_mode_on` |
| ENUM_ST_THDR_HEAD | Receives the command word or header | Checksum preset | TURN: `w_word_last && w_addr_match && !w_par_err && w_can_answer`<br>SKIP: `w_word_last && !(w_addr_match && !w_par_err && w_can_answer)` |
| ENUM_ST_THDR_TURN | Drives the accept bit | SDA low | WRITE: `!reg_rnw`<br>READ: `reg_rnw` |
| ENUM_ST_THDR_WRITE | Receives words or blocks | Pushes bytes | CRC: `w_word_last && w_crc_next`<br>SKIP: `w_word_last && w_par_err` |
| ENUM_ST_THDR_READ | Sends words or blocks | Pops bytes | CRC: `w_word_last && (w_last_word \|\| w_ctrl_abort)` |
| ENUM_ST_THDR_CRC | Checks or sends the checksum | Error event | SKIP: `w_word_last` |
| ENUM_ST_THDR_SKIP | Ignores the bus until a pattern | SDA released | HEAD: `w_restart_seen` |

From any state to ENUM_ST_THDR_IDLE: `w_exit_seen`. The exit pattern ends every state.

![FSM state diagram: Target HDR engine](figures/i3c_fsm_thdr.svg)

```json
{
  "page_name": "FSM_THDR",
  "out_name": "i3c_fsm_thdr.drawio",
  "function": "Target HDR engine",
  "initial": "ENUM_ST_THDR_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_THDR_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_HEAD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_TURN",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_WRITE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_READ",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_CRC",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_THDR_SKIP",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_THDR_IDLE",
      "dst": "ENUM_ST_THDR_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_WRITE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_READ",
      "dst": "ENUM_ST_THDR_READ",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_CRC",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_SKIP",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_IDLE",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_TURN",
      "label": "own header",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_HEAD",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "other or error",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_THDR_TURN",
      "dst": "ENUM_ST_THDR_WRITE",
      "label": "write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_TURN",
      "dst": "ENUM_ST_THDR_READ",
      "label": "read",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "checksum next",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_WRITE",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "parity error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_READ",
      "dst": "ENUM_ST_THDR_CRC",
      "label": "last word",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_CRC",
      "dst": "ENUM_ST_THDR_SKIP",
      "label": "checksum done",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_THDR_SKIP",
      "dst": "ENUM_ST_THDR_HEAD",
      "label": "restart pattern",
      "route_type": "curved"
    }
  ],
  "condition_aliases": [
    {
      "label": "HDR entered",
      "expression": "w_hdr_mode_on"
    },
    {
      "label": "own header",
      "expression": "w_word_last && w_addr_match && !w_par_err && w_can_answer"
    },
    {
      "label": "other or error",
      "expression": "w_word_last && !(w_addr_match && !w_par_err && w_can_answer)"
    },
    {
      "label": "write",
      "expression": "!reg_rnw"
    },
    {
      "label": "read",
      "expression": "reg_rnw"
    },
    {
      "label": "checksum next",
      "expression": "w_word_last && w_crc_next"
    },
    {
      "label": "parity error",
      "expression": "w_word_last && w_par_err"
    },
    {
      "label": "last word",
      "expression": "w_word_last && (w_last_word || w_ctrl_abort)"
    },
    {
      "label": "checksum done",
      "expression": "w_word_last"
    },
    {
      "label": "restart pattern",
      "expression": "w_restart_seen"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_THDR_IDLE": [
        300,
        300
      ],
      "ENUM_ST_THDR_HEAD": [
        760,
        300
      ],
      "ENUM_ST_THDR_TURN": [
        1266,
        300
      ],
      "ENUM_ST_THDR_WRITE": [
        1266,
        630
      ],
      "ENUM_ST_THDR_READ": [
        1772,
        630
      ],
      "ENUM_ST_THDR_CRC": [
        1312,
        960
      ],
      "ENUM_ST_THDR_SKIP": [
        714,
        795
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_THDR_IDLE",
      "expression": "w_exit_seen",
      "note": "The exit pattern ends every state."
    }
  ]
}
```

*Figure 7-1. FSM state diagram: Target HDR engine. Source: `figures/i3c_fsm_thdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: end of an HDR-DDR data word | i_clk_scl, bit on SDA, HDR engine, o_hdr_rx_push, o_hdr_rx_byte, o_hdr_crc_err | [MWF-01](figures/i3c_tgt_hdr_wf_rx.svg) |
| MWF-02 | MFN-03 | error: parity: data word with wrong parity, then a restart | i_clk_scl, bit on SDA, HDR engine, o_hdr_rx_push, o_hdr_rx_byte, o_hdr_crc_err, i_hdr_restart | [MWF-02](figures/i3c_tgt_hdr_wf_rx_par.svg) |
| WF-013 | MFN-02 | TOP section 10.3: HDR-DDR read, the CRC check fails | HDR word, SDA driver, HDR engine state, receive queue push, CRC error, response error, o_int_hci | [WF-013](../figures/i3c_wf_ddr_read_crc.svg) |

![MWF-01: end of an HDR-DDR data word](figures/i3c_tgt_hdr_wf_rx.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "1010101010"
   },
   {
    "name": "bit on SDA",
    "wave": "==========",
    "data": [
     "D1",
     "D0",
     "P1",
     "P0",
     "1",
     "1 ",
     "D15",
     "D14",
     "D13",
     "D12"
    ]
   }
  ],
  [
   "State",
   {
    "name": "HDR engine",
    "wave": "=.........",
    "data": [
     "WRITE"
    ]
   }
  ],
  [
   "Output",
   {
    "name": "o_hdr_rx_push",
    "wave": "0...1...0."
   },
   {
    "name": "o_hdr_rx_byte",
    "wave": "x...=.=.x.",
    "data": [
     "byte 0",
     "byte 1"
    ]
   },
   {
    "name": "o_hdr_crc_err",
    "wave": "0........."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: end of an HDR-DDR data word"
 },
 "foot": {
  "text": "One cell is half an SCL period. Bits change on both edges."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: data word with wrong parity, then a restart](figures/i3c_tgt_hdr_wf_rx_par.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "101010|..1010"
   },
   {
    "name": "bit on SDA",
    "wave": "=====.|=..=..",
    "data": [
     "D1",
     "D0",
     "P1",
     "P0",
     "ignored",
     "pattern",
     "header"
    ]
   }
  ],
  [
   "State",
   {
    "name": "HDR engine",
    "wave": "=....=|...=..",
    "data": [
     "WRITE",
     "SKIP",
     "HEAD"
    ]
   }
  ],
  [
   "Output",
   {
    "name": "o_hdr_rx_push",
    "wave": "0.....|......"
   },
   {
    "name": "o_hdr_rx_byte",
    "wave": "x.....|......"
   },
   {
    "name": "o_hdr_crc_err",
    "wave": "0....1|...0.."
   }
  ],
  [
   "Input",
   {
    "name": "i_hdr_restart",
    "wave": "0.....|..1.0."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: data word with wrong parity, then a restart"
 },
 "foot": {
  "text": "One cell is half an SCL period. Nothing is pushed. The error level falls at the next header."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_t_ctrl.ddr_en`, `i3c_t_ctrl.bt_en` | rw | Mode enables |
| `i3c_t_cmd` | ro | Received command bytes |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-SCL | 12.9 MHz, 24 ns shortest half period | 15 gates | Pair to checksum compare: about 9 levels, counted from the structure | Half an SCL period (24 ns or more) is available; within target |

Area and power estimate: about 120 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- The exit pattern ends every state.
- A byte that is not accepted by the crossing FIFO is lost and reported as overflow.
- A read without a ready byte is not accepted.
- A wrong parity stops the data at once; the checksum is not compared.
- The error injection acts only on received check bits, so it has an effect only in writes. In HDR-DDR it inverts one parity bit of a data word and bit 0 of the received CRC-5. In HDR-BT it enters the parity of the control byte and inverts bit 0 of each received checksum byte.
- The parity of the command word or header is not injected, because a header with wrong parity is refused without an error report.
- A level that is held from the start of a write gives a parity error at the first word or block. It gives a checksum error when it rises after the last parity check.
- The injection does not touch the data bytes. A real error in the inverted bit is hidden while the level is 1.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-007 | Write to an own address: bytes pushed |
| MFN-02 | Simulation: TEST-015 | Read from an own address: SDA on both edges |
| MFN-03 | Simulation: TEST-007 | Parity or checksum wrong: `o_hdr_crc_err`, engine waits for a pattern |
| MFN-04 | Simulation of the engine pair (controller and target) outside the test list of the IP | HDR-DDR and HDR-BT writes with CRC-5, CRC-16 and CRC-32: `o_hdr_crc_err` and the parity or checksum mark of the end entry; a read is not affected |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
