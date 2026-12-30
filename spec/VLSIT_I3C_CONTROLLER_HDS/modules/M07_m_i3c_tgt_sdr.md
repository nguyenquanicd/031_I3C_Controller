---
module: "m_i3c_tgt_sdr"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M07. m_i3c_tgt_sdr module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_tgt_sdr.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_sdr` |
| Parent and instance names | m_i3c_top / u_tgt_sdr |
| Purpose | Receives and sends SDR and I2C bytes with SCL as its clock, and detects bus events. |
| TOP requirements implemented | REQ-FUNC-004, REQ-FUNC-008, REQ-IF-008, REQ-IF-010 |
| Clock and reset domains | CLK-SCL and CLK-SDA, `i_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Works without the core clock during a frame | Always | REQ-FUNC-004 |
| MF-02 | Address match for static, dynamic and group addresses | `PARA_VTGT_NUM`, `PARA_GRP_NUM` | REQ-FUNC-008 |
| MF-03 | Spike filter off after the first header | I3C bus | REQ-IF-008 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Receive a byte | Write to an own address | Byte pushed at the ninth bit | Same SCL edge | REQ-FUNC-004 |
| MFN-02 | Send a byte | Read from an own address | SDA after SCL falls | 12 ns at the pad | REQ-IF-010 |
| MFN-03 | Drop after an error | Wrong parity | Error mark, no more bytes | Same SCL edge | REQ-FUNC-004 |
| MFN-04 | Error injection | `i_inj_par` = 1 at the ninth bit of a byte with parity | The parity check fails, handled as in MFN-03 | Same SCL edge | REQ-FUNC-004 |
| MFN-04 | Bus events | SDA edge | Event toggle | One SDA edge | REQ-FUNC-004 |
| MFN-05 | Filter control | First 7'h7E header acknowledged | Filter bypass request | SCL rising edge of the acknowledge bit (DEC-036) | REQ-IF-008 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Shift register | function | Shifts received bits in on the rising edge and sent bits out on the falling edge. The next byte is loaded one bit early (DP-005). | Shift in (8), shift out (9), bit count (4) | `w_load`, `w_dir` (SDR engine); port group TBYTE; port group INJP | `w_bit_last`, `w_byte_last`, `w_par_err` (SDR engine); port group TBYTE |
| Bus event detector | function | Finds START, STOP, HDR restart, HDR exit and target reset patterns from SDA edges, as in TOP section 7.2. | Toggles (5), edge count (4), SCL copy (1) | port group PINS; port group TEVT | `w_start_seen`, `w_stop_seen`, `w_exit_seen` (SDR engine); port group TEVT |
| SDR engine | function | State machine of the frame (section 7). | State (3), direction, match index | `w_start_seen`, `w_stop_seen`, `w_exit_seen` (Bus event detector); `w_bit_last`, `w_byte_last`, `w_par_err` (Shift register); `w_addr_match`, `w_match_idx`, `w_hdr_7e` (Address match) | `w_load`, `w_dir` (Shift register); `w_ack_en`, `w_read_en`, `w_src_sel` (Output select); `w_cmp_en` (Address match) |
| Output select | function | Selects SDA value and enable from the SDR engine, the command code engine or the HDR engine, one flop for each SCL edge. | Value flops (2), enable flops (2), wait flag (1), first-bit mark (2) | `w_ack_en`, `w_read_en`, `w_src_sel` (SDR engine); port group THDR | port group TPAD; port group THDR |
| Address match | function | Compares the shifted address with all enabled addresses in the half period before the acknowledge (DP-006). | Match flags (21) | `w_cmp_en` (SDR engine); port group TCCC; port group CFGT | `w_addr_match`, `w_match_idx`, `w_hdr_7e` (SDR engine); port group TCCC |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_tgt_sdr](figures/m_i3c_tgt_sdr_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_tgt_sdr_block_diagram.drawio",
  "table_suffix": "M_I3C_TGT_SDR",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_tgt_sdr",
      "(m_i3c_tgt_sdr)"
    ],
    "block_label": [
      "u_tgt_sdr",
      "(m_i3c_tgt_sdr)"
    ],
    "block_row": [
      "m_i3c_tgt_sdr",
      "Receives and sends SDR and I2C bytes with SCL as its clock, and detects bus events.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_sdr frame",
    "Receives and sends SDR and I2C bytes with SCL as its clock, and detects bus events.",
    "Section 1"
  ],
  "frame_interfaces": [
    "PINS",
    "TBYTE",
    "TEVT",
    "TPAD",
    "THDR",
    "TCCC",
    "CFGT",
    "INJP"
  ],
  "blocks": [
    {
      "key": "shf",
      "label": [
        "Shift register",
        "(function)"
      ],
      "width": 200,
      "row": 0,
      "col": 1,
      "row_name": "Shift register (function)",
      "function": "Shifts received bits in on the rising edge and sent bits out on the falling edge. The next byte is loaded one bit early (DP-005).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "det",
      "label": [
        "Bus event detector",
        "(function)"
      ],
      "width": 240,
      "row": 1,
      "col": 0,
      "row_name": "Bus event detector (function)",
      "function": "Finds START, STOP, HDR restart, HDR exit and target reset patterns from SDA edges, as in TOP section 7.2.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "fsm",
      "label": [
        "SDR engine",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 1,
      "row_name": "SDR engine (function)",
      "function": "State machine of the frame (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "sel",
      "label": [
        "Output select",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 2,
      "row_name": "Output select (function)",
      "function": "Selects SDA value and enable from the SDR engine, the command code engine or the HDR engine, one flop for each SCL edge.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "adr",
      "label": [
        "Address match",
        "(function)"
      ],
      "width": 180,
      "row": 2,
      "col": 1,
      "row_name": "Address match (function)",
      "function": "Compares the shifted address with all enabled addresses in the half period before the acknowledge (DP-006).",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "EVT",
      "src": "det",
      "src_side": "R",
      "dst": "fsm",
      "dst_side": "L"
    },
    {
      "id": "BITS",
      "src": "shf",
      "src_side": "B",
      "dst": "fsm",
      "dst_side": "T"
    },
    {
      "id": "DRV",
      "src": "fsm",
      "src_side": "R",
      "dst": "sel",
      "dst_side": "L"
    },
    {
      "id": "ADM",
      "src": "adr",
      "src_side": "T",
      "dst": "fsm",
      "dst_side": "B"
    }
  ],
  "externals": [
    {
      "id": "PINS",
      "block": "det",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "PINS",
        "pins"
      ]
    },
    {
      "id": "TBYTE",
      "block": "shf",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "TBYTE",
        "Bytes"
      ]
    },
    {
      "id": "TEVT",
      "block": "det",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "TEVT",
        "Events"
      ]
    },
    {
      "id": "TPAD",
      "block": "sel",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "TPAD",
        "Pad request"
      ]
    },
    {
      "id": "THDR",
      "block": "sel",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "THDR",
        "HDR engine"
      ]
    },
    {
      "id": "TCCC",
      "block": "adr",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "TCCC",
        "CCC engine"
      ]
    },
    {
      "id": "CFGT",
      "block": "adr",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGT",
        "Settings"
      ]
    },
    {
      "id": "INJP",
      "block": "shf",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "INJP",
        "Error injection"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "EVT",
      "name": "Bus events",
      "category": "Internal",
      "active": "Bus event detector starts",
      "signals": "Bus event detector -> SDR engine: w_start_seen, w_stop_seen, w_exit_seen"
    },
    {
      "id": "BITS",
      "name": "Bits and count",
      "category": "Internal",
      "active": "Shift register starts",
      "signals": "Shift register -> SDR engine: w_bit_last, w_byte_last, w_par_err; SDR engine -> Shift register: w_load, w_dir"
    },
    {
      "id": "DRV",
      "name": "Drive control",
      "category": "Internal",
      "active": "SDR engine starts",
      "signals": "SDR engine -> Output select: w_ack_en, w_read_en, w_src_sel"
    },
    {
      "id": "ADM",
      "name": "Match result",
      "category": "Internal",
      "active": "Address match starts",
      "signals": "Address match -> SDR engine: w_addr_match, w_match_idx, w_hdr_7e; SDR engine -> Address match: w_cmp_en"
    },
    {
      "id": "PINS",
      "name": "Pin clocks and data",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_clk_scl, i_clk_sda, i_rst_n_scl, i_sda_pin"
    },
    {
      "id": "TBYTE",
      "name": "Bytes",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tx_byte, i_tx_empty; out: o_rx_push, o_rx_byte, o_tx_pop"
    },
    {
      "id": "TEVT",
      "name": "Events",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_start_toggle, i_tgt_en, i_tgt_clr; out: o_event_toggle, o_tgt_state"
    },
    {
      "id": "TPAD",
      "name": "Pad request",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_tgt_sda, o_tgt_sda_oe, o_tgt_flt_dis, o_start_set, o_start_clr"
    },
    {
      "id": "THDR",
      "name": "HDR engine",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_hdr_tx_pop, i_hdr_sda_pair, i_hdr_oe, i_hdr_rx_push, i_hdr_rx_byte, i_hdr_crc_err; out: o_hdr_active, o_hdr_mode_sel, o_hdr_tx_byte, o_hdr_sda_in, o_hdr_restart"
    },
    {
      "id": "TCCC",
      "name": "Command code engine",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_ccc_tx_byte, i_ccc_ack, i_dyn_addr, i_grp_addr, i_ccc_state; out: o_ccc_valid, o_ccc_byte, o_ccc_start, o_ccc_hdr"
    },
    {
      "id": "CFGT",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_tgt"
    },
    {
      "id": "INJP",
      "name": "Error injection",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_inj_par"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_tgt_sdr. Source: `figures/m_i3c_tgt_sdr_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `o_rx_push` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte was received | u_tgt_cdc `i_rx_push` |
| `o_rx_byte` | output | 8 + 4 | data, valid with rx_push | CLK-SCL | 0 | Byte, first and last mark, parity and address flags | u_tgt_cdc `i_rx_byte` |
| `o_tx_pop` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | The byte was sent | u_tgt_cdc `i_tx_pop` |
| `o_event_toggle` | output | 12 | level, each change is one event | CLK-SCL or CLK-SDA | 0 | Toggles for START, STOP, patterns, address and request results | u_tgt_cdc `i_event_toggle` |
| `o_tgt_state` | output | Fields | data, stable after its toggle | CLK-SCL | 0 | Address, length limits, enables and group addresses | u_tgt_core `i_tgt_state` |
| `i_tx_byte` | input | 8 + 1 | data, valid when tx_empty is 0 | CLK-SCL | 0 | Next byte and its last mark | u_tgt_cdc `o_tx_byte` |
| `i_tx_empty` | input | 1 | level | CLK-SCL | 1 | No byte is ready | u_tgt_cdc `o_tx_empty` |
| `i_start_toggle` | input | 1 | level, each change is one request | CLK-CORE | 0 | Asks to pull SDA low for a START | u_tgt_core `o_start_toggle` |
| `i_tgt_en` | input | 1 | static | CLK-CORE | 0 | Target enable | u_tgt_core `o_tgt_en` |
| `i_tgt_clr` | input | 1 | level | CLK-CORE | 1 | Clear after a switch-off, until the first SCL clock after the switch-on | u_tgt_core `o_tgt_clr` |
| `o_tgt_sda` | output | 2 | level | CLK-SCL | 0 | Value of SDA from the rising-edge and the falling-edge flop | u_pad `i_tgt_sda`, u_tgt_cdc `i_tgt_sda` |
| `o_tgt_sda_oe` | output | 2 | level | CLK-SCL | 0 | Enable of SDA from the two flops | u_pad `i_tgt_sda_oe` |
| `o_tgt_flt_dis` | output | 1 | level | CLK-SCL | 0 | The target asks to bypass the spike filter | u_pad `i_tgt_flt_dis` |
| `o_start_set` | output | 1 | level | CLK-CORE | 0 | Feed-through of start_toggle | u_pad `i_start_set` |
| `o_start_clr` | output | 1 | level | CLK-SCL | 0 | Toggle that ends the request at the first SCL falling edge | u_pad `i_start_clr` |
| `i_clk_scl` | input | 1 | clock | CLK-SCL | Pin level | SCL after the scan multiplexer | u_pad `o_clk_scl` |
| `i_clk_sda` | input | 1 | clock | CLK-SDA | Pin level | SDA after the scan multiplexer | u_pad `o_clk_sda` |
| `i_rst_n_scl` | input | 1 | reset | CLK-SCL | 0 | Reset of the SCL and SDA domains, active low | u_pad `o_rst_n_scl` |
| `i_sda_pin` | input | 1 | level | Asynchronous | Pin level | SDA pin, used as data | u_pad `o_sda_pin` |
| `o_ccc_valid` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte of a command was received | u_tgt_ccc `i_ccc_valid` |
| `o_ccc_byte` | output | 8 | data, valid with ccc_valid | CLK-SCL | 0 | Received byte | u_tgt_ccc `i_ccc_byte` |
| `o_ccc_start` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A header was received | u_tgt_ccc `i_ccc_start` |
| `o_ccc_hdr` | output | 3 | data, valid with ccc_start | CLK-SCL | 0 | Header is 7'h7E, own address, or read | u_tgt_ccc `i_ccc_hdr` |
| `i_ccc_tx_byte` | input | 8 + 1 | data, valid during a reply | CLK-SCL | 0 | Reply byte and last mark | u_tgt_ccc `o_ccc_tx_byte` |
| `i_ccc_ack` | input | 1 | level | CLK-SCL | 0 | The command allows an acknowledge | u_tgt_ccc `o_ccc_ack` |
| `i_dyn_addr` | input | 4 x 8 | level | CLK-SCL | 0 | Dynamic address and valid bit of each virtual target | u_tgt_ccc `o_dyn_addr` |
| `i_grp_addr` | input | 16 x 8 | level | CLK-SCL | 0 | Group addresses and valid bits | u_tgt_ccc `o_grp_addr` |
| `i_ccc_state` | input | Fields | level | CLK-SCL | 0 | Enables, limits, activity state, reset action | u_tgt_ccc `o_ccc_state` |
| `o_hdr_active` | output | 1 | level | CLK-SCL | 0 | An HDR mode runs on the bus | u_tgt_hdr `i_hdr_active` |
| `o_hdr_mode_sel` | output | 1 | static during the mode | CLK-SCL | 0 | 0 = HDR-DDR, 1 = HDR-BT | u_tgt_hdr `i_hdr_mode_sel` |
| `o_hdr_tx_byte` | output | 8 + 1 | data, valid when a read runs | CLK-SCL | 0 | Byte to send and last mark | u_tgt_hdr `i_hdr_tx_byte` |
| `o_hdr_sda_in` | output | 1 | level | CLK-SCL | 0 | SDA pin | u_tgt_hdr `i_hdr_sda_in` |
| `o_hdr_restart` | output | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | HDR restart pattern seen | u_tgt_hdr `i_hdr_restart` |
| `i_hdr_sda_pair` | input | 2 | level | CLK-SCL | 0 | SDA for the two SCL halves | u_tgt_hdr `o_hdr_sda_pair` |
| `i_hdr_oe` | input | 2 | level | CLK-SCL | 0 | SDA enable for the two halves | u_tgt_hdr `o_hdr_oe` |
| `i_hdr_rx_push` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte was received | u_tgt_hdr `o_hdr_rx_push` |
| `i_hdr_rx_byte` | input | 8 + 2 | data, valid with hdr_rx_push | CLK-SCL | 0 | Byte and marks | u_tgt_hdr `o_hdr_rx_byte` |
| `i_hdr_tx_pop` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | Takes the byte | u_tgt_hdr `o_hdr_tx_pop` |
| `i_hdr_crc_err` | input | 1 | level | CLK-SCL | 0 | The checksum or a parity was wrong | u_tgt_hdr `o_hdr_crc_err` |
| `i_cfg_tgt` | input | Fields | static | CLK-SCL | Workbook | Static addresses, enables of modes and virtual targets | u_csr |
| `i_inj_par` | input | 1 | level | CLK-SCL | 0 | Error injection: 1 inverts the received parity bit in front of its check | u_tgt_cdc `o_inj_par_scl` |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| PINS, Pin clocks and data | `i_clk_scl`, `i_clk_sda`, `i_rst_n_scl`, `i_sda_pin` | Peer | Pins; the order of the edges is fixed by the bus protocol |
| TBYTE, Bytes | `o_rx_push`, `o_rx_byte`, `o_tx_pop`, `i_tx_byte`, `i_tx_empty` | This module | Push and pop on SCL edges, no back-pressure |
| TEVT, Events | `o_event_toggle`, `o_tgt_state`, `i_start_toggle`, `i_tgt_en`, `i_tgt_clr` | This module | Each change of a toggle is one event; the state is stable after its toggle |
| TPAD, Pad request | `o_tgt_sda`, `o_tgt_sda_oe`, `o_tgt_flt_dis`, `o_start_set`, `o_start_clr` | This module | Registered on SCL edges, PAD-02 to PAD-04 |
| THDR, HDR engine | `o_hdr_active`, `o_hdr_mode_sel`, `o_hdr_tx_byte`, `o_hdr_sda_in`, `o_hdr_restart`, `i_hdr_tx_pop`, `i_hdr_sda_pair`, `i_hdr_oe`, `i_hdr_rx_push`, `i_hdr_rx_byte`, `i_hdr_crc_err` | This module | Active level, bytes on SCL edges |
| TCCC, Command code engine | `o_ccc_valid`, `o_ccc_byte`, `o_ccc_start`, `o_ccc_hdr`, `i_ccc_tx_byte`, `i_ccc_ack`, `i_dyn_addr`, `i_grp_addr`, `i_ccc_state` | This module | One pulse for each byte |
| CFGT, Settings | `i_cfg_tgt` | Peer | Quasi-static, CDC-006 |
| INJP, Error injection | `i_inj_par` | Peer | Level, synchronized to SCL; 0 in normal operation |

### 5.3 As-built ports

In 5.1 the rows `o_tgt_state`, `i_ccc_state`, `i_cfg_tgt` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `o_tx_load` | output | 1 bit | Bytes to and from the crossing FIFOs of u_tgt_cdc. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge | u_tgt_cdc `i_tx_load` |
| `i_tx_vt` | input | [1:0] | Bytes to and from the crossing FIFOs of u_tgt_cdc. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge | u_tgt_core `o_tx_vt` |
| `o_tgt_hdr_mode` | output | [1:0] | Events and state for the core | u_tgt_cdc `i_tgt_hdr_mode` |
| `o_tgt_busy` | output | 1 bit | Events and state for the core | u_tgt_cdc `i_tgt_busy` |
| `i_req_pend` | input | 1 bit | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_pend` |
| `i_req_type` | input | [1:0] | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_type` |
| `i_req_vt` | input | [1:0] | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_vt` |
| `i_req_mdb_en` | input | 1 bit | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_mdb_en` |
| `i_req_mdb` | input | [7:0] | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_mdb` |
| `i_req_plen` | input | [2:0] | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_plen` |
| `i_req_data` | input | [31:0] | Requests of the core: enable, start request, and the request for the next header | u_tgt_core `o_req_data` |
| `o_tgt_oe_wait` | output | 1 bit | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | u_pad `i_tgt_oe_wait` |
| `o_tgt_one_n` | output | [1:0] | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | u_pad `i_tgt_one_n` |
| `o_ccc_dyn_hit` | output | [3:0] | Command code engine | u_tgt_ccc `i_ccc_dyn_hit` |
| `o_ccc_sa_hit` | output | [3:0] | Command code engine | u_tgt_ccc `i_ccc_sa_hit` |
| `o_ccc_grp_hit` | output | [15:0] | Command code engine | u_tgt_ccc `i_ccc_grp_hit` |
| `o_ccc_rstart` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_rstart` |
| `o_ccc_fresh` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_fresh` |
| `o_ccc_stop` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_stop` |
| `o_ccc_hdr_on` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_hdr_on` |
| `o_ccc_tx_pop` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_tx_pop` |
| `o_ccc_tx_end` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_tx_end` |
| `o_ccc_err` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_err` |
| `o_ccc_rst_patt` | output | 1 bit | Command code engine | u_tgt_ccc `i_ccc_rst_patt` |
| `o_daa_step` | output | 1 bit | Command code engine | u_tgt_ccc `i_daa_step` |
| `i_ccc_code_st` | input | 1 bit | Command code engine | u_tgt_ccc `o_ccc_code_st` |
| `i_ccc_dir_st` | input | 1 bit | Command code engine | u_tgt_ccc `o_ccc_dir_st` |
| `i_ccc_sw` | input | 1 bit | Command code engine | u_tgt_ccc `o_ccc_sw` |
| `i_ccc_code` | input | [7:0] | Command code engine | u_tgt_ccc `o_ccc_code` |
| `i_daa_on` | input | 1 bit | Command code engine | u_tgt_ccc `o_daa_on` |
| `i_daa_low` | input | 1 bit | Command code engine | u_tgt_ccc `o_daa_low` |
| `i_ccc_event` | input | [5:0] | Command code engine | u_tgt_ccc `o_ccc_event` |
| `o_hdr_tx_empty` | output | 1 bit | HDR engine | u_tgt_hdr `i_hdr_tx_empty` |
| `o_hdr_match` | output | 1 bit | HDR engine | u_tgt_hdr `i_hdr_match` |
| `o_hdr_rd_ok` | output | 1 bit | HDR engine | u_tgt_hdr `i_hdr_rd_ok` |
| `i_hdr_addr` | input | [6:0] | HDR engine | u_tgt_hdr `o_hdr_addr` |
| `i_hdr_rnw` | input | 1 bit | HDR engine | u_tgt_hdr `o_hdr_rnw` |
| `i_cfg_ent_on` | input | [3:0] | Settings | u_tgt_ccc `i_cfg_ent_on`, u_tgt_core `o_ent_on` |
| `i_cfg_sa_vld` | input | [3:0] | Settings | u_tgt_ccc `i_cfg_sa_vld`, u_tgt_core `o_ent_sa_vld` |
| `i_cfg_sa` | input | [3:0][6:0] | Settings | u_tgt_ccc `i_cfg_sa`, u_tgt_core `o_ent_sa` |
| `i_cfg_nack_priv` | input | 1 bit | Settings | u_tgt_core `o_ent_nack_priv` |
| `i_cfg_i2c_en` | input | 1 bit | Settings | u_csr `o_i3c_t_ctrl_i2c_en` |
| `i_cfg_ddr_en` | input | 1 bit | Settings | u_host `o_tgt_ddr_en`, u_tgt_ccc `i_cfg_ddr_en`, u_tgt_hdr `i_cfg_ddr_en` |
| `i_cfg_bt_en` | input | 1 bit | Settings | u_host `o_tgt_bt_en`, u_tgt_ccc `i_cfg_bt_en`, u_tgt_hdr `i_cfg_bt_en` |
| `i_cfg_flt_keep` | input | 1 bit | Settings | u_csr `o_i3c_pad_ctrl_flt_keep`, u_pad `i_cfg_flt_keep` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Address comparators |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Address and identity registers |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Target SDR engine

Follows SDR frames with SCL as the only clock. Clock CLK-SCL, falling edge. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_TSDR_WAIT | Ignores bits until a START | SDA released | ADDR: `w_start_seen` |
| ENUM_ST_TSDR_ADDR | Shifts in the address and takes part in arbitration | Match flags | ACK: `w_bit_last && w_addr_match && w_can_answer`<br>WAIT: `w_bit_last && !(w_addr_match && w_can_answer)` |
| ENUM_ST_TSDR_ACK | Drives the acknowledge for one bit | SDA low | WRITE: `!reg_rnw`<br>READ: `reg_rnw` |
| ENUM_ST_TSDR_WRITE | Shifts in data and checks parity | Pushes a byte at each ninth bit | HDR: `w_byte_last && w_is_enthdr`<br>WAIT: `w_byte_last && w_par_err` |
| ENUM_ST_TSDR_READ | Shifts out data and the end-of-data bit | Pops a byte, SDA push-pull | WAIT: `w_byte_last && (w_last_byte \|\| w_ctrl_abort)` |
| ENUM_ST_TSDR_HDR | Leaves the bus to the HDR engine | Exit detector on | WAIT: `w_exit_seen` |

From any state to ENUM_ST_TSDR_ADDR: `w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`. A START has priority over every other exit.

From any state to ENUM_ST_TSDR_WAIT: `w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`. STOP and START are both seen on the next SCL falling edge; START wins.

![FSM state diagram: Target SDR engine](figures/i3c_fsm_tsdr.svg)

```json
{
  "page_name": "FSM_TSDR",
  "out_name": "i3c_fsm_tsdr.drawio",
  "function": "Target SDR engine",
  "initial": "ENUM_ST_TSDR_WAIT",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_TSDR_WAIT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_ADDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_ACK",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_WRITE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_READ",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TSDR_HDR",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_TSDR_WAIT",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_ADDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_WRITE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_READ",
      "dst": "ENUM_ST_TSDR_READ",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_HDR",
      "dst": "ENUM_ST_TSDR_HDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_WAIT",
      "dst": "ENUM_ST_TSDR_ADDR",
      "label": "START",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_ACK",
      "label": "address match",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_ADDR",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "no match",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TSDR_ACK",
      "dst": "ENUM_ST_TSDR_WRITE",
      "label": "write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_ACK",
      "dst": "ENUM_ST_TSDR_READ",
      "label": "read",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_HDR",
      "label": "HDR entered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_WRITE",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "parity error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_READ",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "read ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TSDR_HDR",
      "dst": "ENUM_ST_TSDR_WAIT",
      "label": "exit pattern",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "START",
      "expression": "w_start_seen"
    },
    {
      "label": "address match",
      "expression": "w_bit_last && w_addr_match && w_can_answer"
    },
    {
      "label": "no match",
      "expression": "w_bit_last && !(w_addr_match && w_can_answer)"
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
      "label": "HDR entered",
      "expression": "w_byte_last && w_is_enthdr"
    },
    {
      "label": "parity error",
      "expression": "w_byte_last && w_par_err"
    },
    {
      "label": "read ended",
      "expression": "w_byte_last && (w_last_byte || w_ctrl_abort)"
    },
    {
      "label": "exit pattern",
      "expression": "w_exit_seen"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_TSDR_WAIT": [
        300,
        696
      ],
      "ENUM_ST_TSDR_ADDR": [
        622,
        300
      ],
      "ENUM_ST_TSDR_ACK": [
        1220,
        300
      ],
      "ENUM_ST_TSDR_READ": [
        944,
        696
      ],
      "ENUM_ST_TSDR_WRITE": [
        1358,
        1026
      ],
      "ENUM_ST_TSDR_HDR": [
        622,
        1158
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TSDR_ADDR",
      "expression": "w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR",
      "note": "A START has priority over every other exit."
    },
    {
      "id": "G2",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TSDR_WAIT",
      "expression": "w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR",
      "note": "STOP and START are both seen on the next SCL falling edge; START wins."
    }
  ]
}
```

*Figure 7-1. FSM state diagram: Target SDR engine. Source: `figures/i3c_fsm_tsdr.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: end of a written byte | i_clk_scl, bit on SDA, SDR engine, o_rx_push, o_rx_byte | [MWF-01](figures/i3c_tgt_sdr_wf_rx.svg) |
| MWF-02 | MFN-03 | error: TE2: written byte with wrong parity | i_clk_scl, bit on SDA, SDR engine, o_rx_push, o_rx_byte, parity error mark | [MWF-02](figures/i3c_tgt_sdr_wf_rx_par.svg) |
| WF-004 | MFN-05 | TOP section 10.3: first 7'h7E header with slow SCL, then the target filter goes off | phase, SCL, SDA, o_pad_sda_oe, o_pad_sda_pu_en, SCL timing, filtered SCL, o_pad_sda_oe (tgt), o_pad_flt_dis (tgt) | [WF-004](../figures/i3c_wf_first_header.svg) |
| WF-005 | MFN-01 | TOP section 10.3: SDR write: open-drain header, push-pull data | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-005](../figures/i3c_wf_sdr_write.svg) |
| WF-006 | MFN-02 | TOP section 10.3: SDR read: the target drives data and ends with T = 0 | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-006](../figures/i3c_wf_sdr_read.svg) |
| WF-007 | MFN-02 | TOP section 10.3: the controller ends a read early in the T bit | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt), bit engine state | [WF-007](../figures/i3c_wf_read_abort.svg) |
| WF-016 | MFN-04 | TOP section 10.3: HDR exit pattern and target reset pattern | pattern, SCL, SDA, SDA edges, exit seen, reset pattern seen, o_ctrl_rst_per_req | [WF-016](../figures/i3c_wf_patterns.svg) |

![MWF-01: end of a written byte](figures/i3c_tgt_sdr_wf_rx.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "0101010101"
   },
   {
    "name": "bit on SDA",
    "wave": "=.=.=.=.=.",
    "data": [
     "D1",
     "D0",
     "T",
     "D7",
     "D6"
    ]
   }
  ],
  [
   "State",
   {
    "name": "SDR engine",
    "wave": "=.........",
    "data": [
     "WRITE"
    ]
   }
  ],
  [
   "Output",
   {
    "name": "o_rx_push",
    "wave": "0....1.0.."
   },
   {
    "name": "o_rx_byte",
    "wave": "x....=.x..",
    "data": [
     "0x5A"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-01: end of a written byte"
 },
 "foot": {
  "text": "One cell is half an SCL period. The byte is pushed on the rising edge of the ninth bit."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: written byte with wrong parity](figures/i3c_tgt_sdr_wf_rx_par.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "01010101|010"
   },
   {
    "name": "bit on SDA",
    "wave": "=.=.=.=.|=.=",
    "data": [
     "D1",
     "D0",
     "T",
     "D7",
     "T",
     "D7"
    ]
   }
  ],
  [
   "State",
   {
    "name": "SDR engine",
    "wave": "=.....=.|...",
    "data": [
     "WRITE",
     "WAIT"
    ]
   }
  ],
  [
   "Output",
   {
    "name": "o_rx_push",
    "wave": "0....1.0|..."
   },
   {
    "name": "o_rx_byte",
    "wave": "x....=.x|...",
    "data": [
     "0x5A"
    ]
   },
   {
    "name": "parity error mark",
    "wave": "0....1.0|..."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: written byte with wrong parity"
 },
 "foot": {
  "text": "One cell is half an SCL period. The byte is pushed with its error mark; the rest of the message is dropped."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_t_ctrl.en`, `i3c_t_ctrl.i2c_en`, `i3c_t_ctrl.nack_all` | rw | Enables |
| `i3c_t_addr` | as in the workbook | Static and dynamic address |
| `i3c_pad_ctrl.flt_keep` | rw | Keeps the filter on |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-SCL | 12.9 MHz, 24 ns shortest half period | 15 gates | SCL falling to SDA, DP-005; address match, DP-006: 3 gates after the flop; about 10 levels, counted from the structure | Load one bit early; both within target |

Area and power estimate: about 100 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- All flops keep their reset value while the target is disabled, so a reset release near a pin edge is harmless.
- START wins over STOP when both are seen on the same SCL falling edge.
- START and STOP are ignored in HDR modes, because data may change while SCL is high.
- If no byte is ready, the address is not acknowledged. Inside an I3C read the end mark is sent. Inside an I2C read SDA is released, so the controller reads 0xFF; the underflow is reported (DEC-005).
- SCL is never driven.
- The first-bit mark `o_tgt_one_n` is set when a transmission starts with a 1 and ends when SDA is released on the SCL rising edge (PAD-10). This also holds when only one half period is driven, as in an HDR-BT control byte.
- The error injection inverts the ninth bit only at the input of the parity check; the byte is not changed. An injected error in a command code is a parity error of that code, so the target then ignores the bus as after a real one.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-004, TEST-022 | Write to an own address: byte pushed at the ninth bit |
| MFN-02 | Simulation: TEST-015 | Read from an own address: SDA after SCL falls |
| MFN-03 | Simulation: TEST-004, TEST-022 | Wrong parity: error mark, no more bytes |
| MFN-04 | Formal comparison of the module with the level at 0 and at 1 | Only the parity error flop differs |
| MFN-04 | Simulation: TEST-004, TEST-022 | SDA edge: event toggle |
| MFN-05 | Simulation: TEST-011 | First 7'h7E header acknowledged: filter bypass request |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
