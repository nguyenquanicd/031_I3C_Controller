---
module: "m_i3c_tgt_cdc"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M12. m_i3c_tgt_cdc module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_tgt_cdc.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_cdc` |
| Parent and instance names | m_i3c_top / u_tgt_cdc |
| Purpose | Clock domain crossing of the target core: every flop of the SCL domain and every synchronizer that `m_i3c_tgt_core` needs. The core then has one clock and can be duplicated in lockstep. |
| TOP requirements implemented | REQ-FUNC-004 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core`; CLK-SCL, `i_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | SCL side of the byte crossing in both directions | `PARA_EN_TGT` = 1 | REQ-FUNC-004 |
| MF-02 | Synchronizers of events and levels | `PARA_EN_TGT` = 1 | REQ-FUNC-004 |
| MF-03 | Live status in the SCL domain without torn bytes | `PARA_EN_TGT` = 1 | REQ-FUNC-004 |
| MF-04 | Synchronizers of the error injection levels | `PARA_EN_TGT` = 1 | REQ-FUNC-004 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Receive crossing | `i_rx_push` at an SCL rising edge | Entry in the memory, new `o_rx_wsync` | 2 to 3 core clock edges | REQ-FUNC-004 |
| MFN-02 | Transmit crossing | `i_tx_pop` or `i_tx_load` at an SCL falling edge | Next byte on `o_tx_byte`, new `o_tx_rsync` | Byte at the edge; pointer after 2 to 3 core clock edges | REQ-FUNC-004 |
| MFN-03 | Event crossing | Change of a toggle | The same change on `o_evt_sync` | 2 to 3 core clock edges | REQ-FUNC-004 |
| MFN-04 | Live status | Change of `i_live_req` | New `o_sts_*`, then a change of `o_live_ack_sync` | 3 SCL rising edges, then 2 to 3 core clock edges | REQ-FUNC-004 |
| MFN-05 | Error injection | `i_inj_par` or `i_inj_hdr` | The same level in the SCL domain | 2 SCL rising edges | REQ-FUNC-004 |

Latency counts cycles of the clock domain named in the row.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Receive memory | function | Memory, write pointer and Gray write pointer of the receive crossing, CDC-003. The core reads the entry at its read pointer. | Memory (48), write pointer (3), Gray pointer (3) | port group RXB; port group RXC | `reg_rx_wgray` (Synchronizers to the core); port group RXC |
| Synchronizers to the core | instance (`m_vlsit_afifo_cell_sync`) | Receive write pointer, transmit read pointer, event toggles, HDR mode, addressed level, SDA value flops and status acknowledge, one cell for each bit, CDC-003 to CDC-005. Instances: u_sync_rx_wr, u_sync_tx_rd, u_sync_evt, u_sync_mode, u_sync_busy, u_sync_val, u_sync_live_ack. | 2 flops for each of 24 bits | `reg_rx_wgray` (Receive memory); `reg_tx_rgray` (Transmit read side); `reg_live_ack` (Live status register); port group SYNC | port group SYNC |
| Live status register | function | Takes the status copy of the core after a request and answers with the acknowledge toggle. | Status (17), acknowledge toggle (1) | `w_live_req_scl` (Synchronizers to SCL); port group LIVE | `reg_live_ack` (Synchronizers to the core); port group STS |
| Transmit read side | function | Read pointer and byte selection of the transmit crossing, CDC-004. A load moves the read pointer to the start point of the core. | Read pointer (3), Gray pointer (3) | `w_tx_wsync` (Synchronizers to SCL); port group TXB; port group TXC | `reg_tx_rgray` (Synchronizers to the core); port group TXB |
| Synchronizers to SCL | instance (`m_vlsit_afifo_cell_sync`) | Transmit write pointer, status request and the two error injection levels, one cell for each bit. Instances: u_sync_tx_wr, u_sync_live_req, u_sync_inj_par, u_sync_inj_hdr. | 2 flops for each of 6 bits | port group TOSCL; port group INJ | `w_tx_wsync` (Transmit read side); `w_live_req_scl` (Live status register); port group INJ |

The port groups are listed in section 5.2. All synchronizers are the library cell `m_vlsit_afifo_cell_sync` with two flops, and one instance is used for each bit.

### 4.2 Block diagram

![Block diagram of m_i3c_tgt_cdc](figures/m_i3c_tgt_cdc_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_tgt_cdc_block_diagram.drawio",
  "table_suffix": "M_I3C_TGT_CDC",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_tgt_cdc",
      "(m_i3c_tgt_cdc)"
    ],
    "block_label": [
      "u_tgt_cdc",
      "(m_i3c_tgt_cdc)"
    ],
    "block_row": [
      "m_i3c_tgt_cdc",
      "Clock domain crossing of the target core: every flop of the SCL domain and every synchronizer that m_i3c_tgt_core needs.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_cdc frame",
    "Clock domain crossing of the target core: every flop of the SCL domain and every synchronizer that m_i3c_tgt_core needs.",
    "Section 1"
  ],
  "frame_interfaces": [
    "RXB",
    "RXC",
    "SYNC",
    "TXB",
    "TXC",
    "LIVE",
    "STS",
    "TOSCL",
    "INJ"
  ],
  "blocks": [
    {
      "key": "rxm",
      "label": [
        "Receive memory",
        "(function)"
      ],
      "width": 180,
      "row": 0,
      "col": 1,
      "row_name": "Receive memory (function)",
      "function": "Memory, write pointer and Gray write pointer of the receive crossing, CDC-003. The core reads the entry at its read pointer.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "s2c",
      "label": [
        "Synchronizers to the core",
        "(m_vlsit_afifo_cell_sync)"
      ],
      "width": 260,
      "row": 1,
      "col": 1,
      "row_name": "Synchronizers to the core (m_vlsit_afifo_cell_sync)",
      "function": "Receive write pointer, transmit read pointer, event toggles, HDR mode, addressed level, SDA value flops and status acknowledge, one cell for each bit, CDC-003 to CDC-005. Instances: u_sync_rx_wr, u_sync_tx_rd, u_sync_evt, u_sync_mode, u_sync_busy, u_sync_val, u_sync_live_ack.",
      "source": "Section 4.1",
      "block_type": "instance"
    },
    {
      "key": "lvs",
      "label": [
        "Live status register",
        "(function)"
      ],
      "width": 220,
      "row": 1,
      "col": 0,
      "row_name": "Live status register (function)",
      "function": "Takes the status copy of the core after a request and answers with the acknowledge toggle.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "txr",
      "label": [
        "Transmit read side",
        "(function)"
      ],
      "width": 220,
      "row": 2,
      "col": 1,
      "row_name": "Transmit read side (function)",
      "function": "Read pointer and byte selection of the transmit crossing, CDC-004. A load moves the read pointer to the start point of the core.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "s2s",
      "label": [
        "Synchronizers to SCL",
        "(m_vlsit_afifo_cell_sync)"
      ],
      "width": 260,
      "row": 2,
      "col": 0,
      "row_name": "Synchronizers to SCL (m_vlsit_afifo_cell_sync)",
      "function": "Transmit write pointer, status request and the two error injection levels, one cell for each bit. Instances: u_sync_tx_wr, u_sync_live_req, u_sync_inj_par, u_sync_inj_hdr.",
      "source": "Section 4.1",
      "block_type": "instance"
    }
  ],
  "connectors": [
    {
      "id": "RXP",
      "src": "rxm",
      "src_side": "B",
      "dst": "s2c",
      "dst_side": "T"
    },
    {
      "id": "TXP",
      "src": "txr",
      "src_side": "T",
      "dst": "s2c",
      "dst_side": "B"
    },
    {
      "id": "TXS",
      "src": "s2s",
      "src_side": "R",
      "dst": "txr",
      "dst_side": "L"
    },
    {
      "id": "LRQ",
      "src": "s2s",
      "src_side": "T",
      "dst": "lvs",
      "dst_side": "B"
    },
    {
      "id": "LAK",
      "src": "lvs",
      "src_side": "R",
      "dst": "s2c",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "RXB",
      "block": "rxm",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "RXB",
        "Received bytes"
      ]
    },
    {
      "id": "RXC",
      "block": "rxm",
      "side": "L",
      "dir": "out",
      "pos": 0,
      "text": [
        "RXC",
        "Receive entry"
      ]
    },
    {
      "id": "SYNC",
      "block": "s2c",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "SYNC",
        "To the core"
      ]
    },
    {
      "id": "TXB",
      "block": "txr",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "TXB",
        "Bytes to send"
      ]
    },
    {
      "id": "TXC",
      "block": "txr",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "TXC",
        "Transmit memory"
      ]
    },
    {
      "id": "LIVE",
      "block": "lvs",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "LIVE",
        "Live status copy"
      ]
    },
    {
      "id": "STS",
      "block": "lvs",
      "side": "L",
      "dir": "out",
      "pos": 0,
      "text": [
        "STS",
        "Status in SCL"
      ]
    },
    {
      "id": "TOSCL",
      "block": "s2s",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "TOSCL",
        "From the core"
      ]
    },
    {
      "id": "INJ",
      "block": "s2s",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "INJ",
        "Error injection"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "RXP",
      "name": "Receive write pointer",
      "category": "Internal",
      "active": "Receive memory starts",
      "signals": "Receive memory -> Synchronizers to the core: reg_rx_wgray"
    },
    {
      "id": "TXP",
      "name": "Transmit read pointer",
      "category": "Internal",
      "active": "Transmit read side starts",
      "signals": "Transmit read side -> Synchronizers to the core: reg_tx_rgray"
    },
    {
      "id": "TXS",
      "name": "Transmit write pointer",
      "category": "Internal",
      "active": "Synchronizers to SCL starts",
      "signals": "Synchronizers to SCL -> Transmit read side: w_tx_wsync"
    },
    {
      "id": "LRQ",
      "name": "Status request",
      "category": "Internal",
      "active": "Synchronizers to SCL starts",
      "signals": "Synchronizers to SCL -> Live status register: w_live_req_scl"
    },
    {
      "id": "LAK",
      "name": "Status acknowledge",
      "category": "Internal",
      "active": "Live status register starts",
      "signals": "Live status register -> Synchronizers to the core: reg_live_ack"
    },
    {
      "id": "RXB",
      "name": "Received bytes",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_rx_push, i_rx_byte"
    },
    {
      "id": "RXC",
      "name": "Receive entry",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_rx_rptr; out: o_rx_entry"
    },
    {
      "id": "SYNC",
      "name": "To the core",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_event_toggle, i_tgt_hdr_mode, i_tgt_busy, i_tgt_sda; out: o_evt_sync, o_mode_sync, o_busy_sync, o_val_sync, o_rx_wsync, o_tx_rsync, o_live_ack_sync"
    },
    {
      "id": "TXB",
      "name": "Bytes to send",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tx_pop, i_tx_load; out: o_tx_byte, o_tx_empty"
    },
    {
      "id": "TXC",
      "name": "Transmit memory",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tx_mem, i_tx_base"
    },
    {
      "id": "LIVE",
      "name": "Live status copy",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_live"
    },
    {
      "id": "STS",
      "name": "Status in SCL",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_sts_vendor, o_sts_act_mode, o_sts_pend, o_sts_slept, o_sts_dly_nak, o_sts_acc_ok"
    },
    {
      "id": "TOSCL",
      "name": "From the core",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tx_wgray, i_live_req"
    },
    {
      "id": "INJ",
      "name": "Error injection",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_inj_par, i_inj_hdr; out: o_inj_par_scl, o_inj_hdr_scl"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_tgt_cdc. Source: `figures/m_i3c_tgt_cdc_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_clk_scl` | input | 1 | clock | CLK-SCL | Stopped | SCL clock after the scan multiplexer | u_pad `o_clk_scl` |
| `i_rst_n_scl` | input | 1 | reset | CLK-SCL | 0 in reset | Reset of the SCL and SDA domains, active low | u_pad `o_rst_n_scl` |
| `i_rx_push` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte or a mark was received | u_tgt_sdr `o_rx_push` |
| `i_rx_byte` | input | 12 | data, valid with rx_push | CLK-SCL | 0 | Mark (4) and byte (8) | u_tgt_sdr `o_rx_byte` |
| `i_rx_rptr` | input | 2 | level | CLK-CORE | 0 | Read pointer of the receive crossing | u_tgt_core `o_rx_rptr` |
| `o_rx_entry` | output | 12 | data, stable when the pointers differ | CLK-SCL | 0 | Entry at the read pointer; not synchronized | u_tgt_core `i_rx_entry` |
| `o_rx_wsync` | output | 3 | level, Gray code | CLK-CORE | 0 | Write pointer of the receive crossing | u_tgt_core `i_rx_wsync` |
| `i_tx_pop` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | The byte was sent | u_tgt_sdr `o_tx_pop` |
| `i_tx_load` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | Moves the read pointer to the start point | u_tgt_sdr `o_tx_load` |
| `o_tx_byte` | output | 9 | data, valid when tx_empty is 0 | CLK-SCL | 0 | Next byte and its last mark | u_tgt_sdr `i_tx_byte` |
| `o_tx_empty` | output | 1 | level | CLK-SCL | 1 | No byte is ready | u_tgt_sdr `i_tx_empty` |
| `i_tx_mem` | input | 4 x 9 | data, stable while it is not read | CLK-CORE | 0 | Memory of the transmit crossing | u_tgt_core `o_tx_mem` |
| `i_tx_base` | input | 3 | data, stable before a load | CLK-CORE | 0 | Start point of the next message | u_tgt_core `o_tx_base` |
| `i_tx_wgray` | input | 3 | level, Gray code | CLK-CORE | 0 | Write pointer of the transmit crossing | u_tgt_core `o_tx_wgray` |
| `o_tx_rsync` | output | 3 | level, Gray code | CLK-CORE | 0 | Read pointer of the transmit crossing | u_tgt_core `i_tx_rsync` |
| `i_event_toggle` | input | 12 | level, each change is one event | CLK-SCL or CLK-SDA | 0 | Toggles for START, STOP, patterns, address and request results | u_tgt_sdr `o_event_toggle` |
| `i_tgt_hdr_mode` | input | 2 | level | CLK-SCL | 0 | HDR mode of the bus | u_tgt_sdr `o_tgt_hdr_mode` |
| `i_tgt_busy` | input | 1 | level | CLK-SCL | 0 | The target is addressed | u_tgt_sdr `o_tgt_busy` |
| `i_tgt_sda` | input | 2 | level | CLK-SCL | 0 | SDA value flops | u_tgt_sdr `o_tgt_sda` |
| `o_evt_sync` | output | 12 | level, each change is one event | CLK-CORE | 0 | Synchronized event toggles | u_tgt_core `i_evt_sync` |
| `o_mode_sync` | output | 2 | level | CLK-CORE | 0 | Synchronized HDR mode | u_tgt_core `i_mode_sync` |
| `o_busy_sync` | output | 1 | level | CLK-CORE | 0 | Synchronized addressed level | u_tgt_core `i_busy_sync` |
| `o_val_sync` | output | 2 | level | CLK-CORE | 0 | Synchronized SDA value flops | u_tgt_core `i_val_sync` |
| `i_live` | input | 17 | data, stable until the acknowledge | CLK-CORE | 0 | Copy of the live status | u_tgt_core `o_live` |
| `i_live_req` | input | 1 | level, each change is one request | CLK-CORE | 0 | A new copy is ready | u_tgt_core `o_live_req` |
| `o_live_ack_sync` | output | 1 | level, each change is one acknowledge | CLK-CORE | 0 | The copy was taken | u_tgt_core `i_live_ack_sync` |
| `o_sts_vendor` | output | 8 | level | CLK-SCL | 0 | Vendor byte of GETSTATUS | u_tgt_ccc `i_sts_vendor` |
| `o_sts_act_mode` | output | 2 | level | CLK-SCL | 0 | Activity mode of GETSTATUS | u_tgt_ccc `i_sts_act_mode` |
| `o_sts_pend` | output | 4 | level | CLK-SCL | 0 | Pending interrupt number of GETSTATUS | u_tgt_ccc `i_sts_pend` |
| `o_sts_slept` | output | 1 | level | CLK-SCL | 0 | The standby device has slept | u_tgt_ccc `i_sts_slept` |
| `o_sts_dly_nak` | output | 1 | level | CLK-SCL | 0 | Delay setting of the standby role | u_tgt_ccc `i_sts_dly_nak` |
| `o_sts_acc_ok` | output | 1 | level | CLK-SCL | 0 | The role can be accepted | u_tgt_ccc `i_sts_acc_ok` |
| `i_inj_par` | input | 1 | level | CLK-CORE | 0 | Inverts the parity bit of the SDR check | Parent, injection level of the safety monitor |
| `i_inj_hdr` | input | 1 | level | CLK-CORE | 0 | Inverts a check bit of the HDR checks | Parent, injection level of the safety monitor |
| `o_inj_par_scl` | output | 1 | level | CLK-SCL | 0 | The same, synchronized to SCL | u_tgt_sdr `i_inj_par` |
| `o_inj_hdr_scl` | output | 1 | level | CLK-SCL | 0 | The same, synchronized to SCL | u_tgt_hdr `i_inj_hdr` |

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| RXB, Received bytes | `i_rx_push`, `i_rx_byte` | Peer | Push on an SCL rising edge, no back-pressure |
| RXC, Receive entry | `i_rx_rptr`, `o_rx_entry` | Peer | The core reads an entry only when the pointers differ |
| SYNC, To the core | `i_event_toggle`, `i_tgt_hdr_mode`, `i_tgt_busy`, `i_tgt_sda`, `o_evt_sync`, `o_mode_sync`, `o_busy_sync`, `o_val_sync`, `o_rx_wsync`, `o_tx_rsync`, `o_live_ack_sync` | Peer | Each change of a toggle is one event; two flops for each bit; the pointers are Gray code |
| TXB, Bytes to send | `i_tx_pop`, `i_tx_load`, `o_tx_byte`, `o_tx_empty` | Peer | Pop or load on an SCL falling edge |
| TXC, Transmit memory | `i_tx_mem`, `i_tx_base` | Peer | Stable before the write pointer passes the entry |
| LIVE, Live status copy | `i_live` | Peer | Stable from the request to the acknowledge |
| STS, Status in SCL | `o_sts_vendor`, `o_sts_act_mode`, `o_sts_pend`, `o_sts_slept`, `o_sts_dly_nak`, `o_sts_acc_ok` | This module | Levels in the SCL domain |
| TOSCL, From the core | `i_tx_wgray`, `i_live_req` | Peer | Gray code pointer; each change of the toggle is one request |
| INJ, Error injection | `i_inj_par`, `i_inj_hdr`, `o_inj_par_scl`, `o_inj_hdr_scl` | Peer | Levels; 0 in normal operation |

### 5.3 As-built ports

The RTL has exactly the ports of 5.1. `i_tx_mem` has the range `[3:0][8:0]`.

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; all outputs are tied to 0 (DEC-034) |

The port list does not change with the parameter.

## 7. FSMs

None: the module holds FIFOs, synchronizers and one toggle handshake.

## 8. Waveforms

Not required: the module has no protocol of its own. MWF-01 of [M10](M10_m_i3c_tgt_core.md) shows `i_rx_push` and `i_rx_byte` and the word that follows in the core.

## 9. Registers used

None. The parent supplies all levels.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | No logic between flops inside the module; the entry selection of 4 to 1 is in the path of the core, 2 levels, counted from the structure | Within target |
| CLK-SCL | 12.9 MHz, 24 ns shortest half period | 15 gates | Read pointer to byte selection or empty compare: about 4 levels, counted from the structure | Within target |

Area: 138 flops, counted from the RTL. Flops hold their value when their block is idle. Nothing has been mapped to a cell library.

## 11. Reset, errors and corner cases

- Both FIFOs are empty after reset, and both pointers of a FIFO are 0. `i_rst_n_scl` is made from the core reset in u_pad, so the pointers of both sides are reset together.
- The receive crossing has no full flag, because the bus cannot wait. The core has to take the entries faster than the bus fills them.
- `o_rx_entry` is not synchronized. An entry is written before its pointer crosses, so it is stable when the core uses it.
- A load can move the read pointer by more than one step. The core takes the start point itself until the synchronized pointer has the new value, so a wrong value in between is not used.
- SCL stops between frames. A status request or an injection level that arrives while SCL is stopped crosses with the first edges of the next frame.
- The injection levels have no order with respect to other signals. They must be set before the frame in which the error is wanted.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01, MFN-02 | Simulation: TEST-004, TEST-022 | Bytes cross in both directions without loss |
| MFN-03 | Simulation: TEST-004, TEST-022 | Each event of the bus gives one event in the core |
| MFN-04 | Review of the handshake | The copy is stable from the request to the acknowledge |
| MFN-05 | Review of the two synchronizers | Level input, two flops each |
| Split from `m_i3c_tgt_core` | Formal equivalence of this module and `m_i3c_tgt_core` with the module before the split | Same function, clocks and resets for the default and the largest parameters |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth is an estimate; confirm it by synthesis when a library is chosen | IP owner | Open |
| MOI-02 | The timing exceptions for the instance paths of u_tgt_cdc must be in the SDC file | IP owner | Open |
