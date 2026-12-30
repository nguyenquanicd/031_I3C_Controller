---
module: "m_i3c_tgt_core"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M10. m_i3c_tgt_core module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_tgt_core.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_core` |
| Parent and instance names | m_i3c_top / u_tgt_core |
| Purpose | Core clock side of the target: core side of the byte crossing, message entries, events and requests. The flops of the SCL domain and all synchronizers are in `m_i3c_tgt_cdc` (M12). |
| TOP requirements implemented | REQ-FUNC-004, REQ-FUNC-005 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` only |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Core side of the byte crossing in both directions | Always | REQ-FUNC-004 |
| MF-02 | Interrupt, role and Hot-Join requests | `PARA_EN_HOT_JOIN`, `PARA_EN_HANDOFF` | REQ-FUNC-005 |
| MF-03 | Target reset outputs | Always | REQ-FUNC-004 |
| MF-04 | Taps for the target checker | Always | REQ-FUNC-004 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Receive crossing | Byte pushed in the SCL domain | Word in the target receive queue | 4 to 6 after the last byte | REQ-FUNC-004 |
| MFN-02 | Overflow | Receive queue full | `ovf` event and message error 0x3 | 2 | REQ-FUNC-004 |
| MFN-03 | Request | `i3c_t_req.start` or Hot-Join | SDA pulled low, then a result | Bus available or idle time | REQ-FUNC-002 |
| MFN-04 | Target reset | Reset pattern seen | `o_ctrl_rst_per_req` or `o_ctrl_rst_chip_req` | 4 after STOP | REQ-FUNC-004 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Word packer | function | Joins four bytes into a word and closes the word at the end of a message. | Word (32), byte index (2) | `w_rd_valid`, `w_rd_data` (Receive crossing); port group TGTRX | `w_rd_en` (Receive crossing); `w_byte_cnt`, `w_msg_end`, `w_ovf` (Message builder); port group TGTRX |
| Receive crossing | function | Core side of the crossing of received bytes, CDC-003: read pointer and empty check. The memory is in u_tgt_cdc. An entry is a byte, the start or end of a message, or the last byte together with the end (DEC-031). | Read pointer (3) | `w_rd_en` (Word packer); port group TRXB | `w_rd_valid`, `w_rd_data` (Word packer); port group TRXB; port group TAPR |
| Request logic | function | State machine of target requests (section 7). | State (3), start toggle | `w_req_ack`, `w_req_nack`, `w_req_lost`, `w_start_seen` (Message builder); `w_cond_ok` (Bus timers); port group TREQ; port group ROLE | port group ROLE |
| Message builder | function | Turns bus events into message entries, interrupt events and reset requests. | Length (16), type (4), error (3), reset flags (2) | `w_byte_cnt`, `w_msg_end`, `w_ovf` (Word packer); `w_evt` (Events and status) | `w_req_ack`, `w_req_nack`, `w_req_lost`, `w_start_seen` (Request logic); `w_msg_arm`, `w_flush` (Word unpacker); port group TEVT; port group RSTRQ |
| Events and status | function | Compares each synchronized event toggle with its last value, CDC-005. Holds a copy of the status that the command code engine reads and asks u_tgt_cdc to take it; a new copy is made only after the acknowledge. | Last value (12), status copy (17), request toggle (1) | port group TEV; port group LIVE | `w_evt` (Message builder); port group TEV; port group LIVE; port group TAPE |
| Bus timers | function | Measures bus available and bus idle time from the synchronized lines. | Counter (16), flags (2) | port group SYNC | `w_cond_ok` (Request logic) |
| Word unpacker | function | Splits words into bytes and adds the last mark. | Word (32), byte index (2), length (16) | `w_msg_arm`, `w_flush` (Message builder); `w_wr_full` (Transmit crossing); port group TGTTX | `w_wr_en`, `w_wr_data` (Transmit crossing); port group TGTTX |
| Transmit crossing | function | Core side of the crossing of bytes to send, CDC-004: memory, write pointer, start point and full check. The read pointer is in u_tgt_cdc. | 4 entries, write pointer (3), start point (3) | `w_wr_en`, `w_wr_data` (Word unpacker); port group TTXB | `w_wr_full` (Word unpacker); port group TTXB; port group TAPT |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_tgt_core](figures/m_i3c_tgt_core_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_tgt_core_block_diagram.drawio",
  "table_suffix": "M_I3C_TGT_CORE",
  "layout": {
    "gap_h": 170,
    "gap_v": 160,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_tgt_core",
      "(m_i3c_tgt_core)"
    ],
    "block_label": [
      "u_tgt_core",
      "(m_i3c_tgt_core)"
    ],
    "block_row": [
      "m_i3c_tgt_core",
      "Core clock side of the target: core side of the byte crossing, message entries, events and requests.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_core frame",
    "Core clock side of the target: core side of the byte crossing, message entries, events and requests.",
    "Section 1"
  ],
  "frame_interfaces": [
    "TGTRX",
    "TGTTX",
    "TREQ",
    "ROLE",
    "TEVT",
    "RSTRQ",
    "TRXB",
    "TEV",
    "TTXB",
    "SYNC",
    "LIVE",
    "TAPR",
    "TAPT",
    "TAPE"
  ],
  "blocks": [
    {
      "key": "pck",
      "label": [
        "Word packer",
        "(function)"
      ],
      "width": 160,
      "row": 0,
      "col": 2,
      "row_name": "Word packer (function)",
      "function": "Joins four bytes into a word and closes the word at the end of a message.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "frx",
      "label": [
        "Receive crossing",
        "(function)"
      ],
      "width": 220,
      "row": 0,
      "col": 3,
      "row_name": "Receive crossing",
      "function": "Crossing of received bytes, CDC-003.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "req",
      "label": [
        "Request logic",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Request logic (function)",
      "function": "State machine of target requests (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "msg",
      "label": [
        "Message builder",
        "(function)"
      ],
      "width": 220,
      "row": 1,
      "col": 1,
      "row_name": "Message builder (function)",
      "function": "Turns bus events into message entries, interrupt events and reset requests.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "evt",
      "label": [
        "Events and status",
        "(function)"
      ],
      "width": 200,
      "row": 1,
      "col": 4,
      "row_name": "Events and status (function)",
      "function": "Detects the synchronized events and holds the live status copy",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "tmr",
      "label": [
        "Bus timers",
        "(function)"
      ],
      "width": 140,
      "row": 2,
      "col": 0,
      "row_name": "Bus timers (function)",
      "function": "Measures bus available and bus idle time from the synchronized lines.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "unp",
      "label": [
        "Word unpacker",
        "(function)"
      ],
      "width": 180,
      "row": 2,
      "col": 2,
      "row_name": "Word unpacker (function)",
      "function": "Splits words into bytes and adds the last mark.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "ftx",
      "label": [
        "Transmit crossing",
        "(function)"
      ],
      "width": 220,
      "row": 2,
      "col": 3,
      "row_name": "Transmit crossing",
      "function": "Crossing of bytes to send, CDC-004.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "RXB",
      "src": "frx",
      "src_side": "L",
      "dst": "pck",
      "dst_side": "R"
    },
    {
      "id": "MLEN",
      "src": "pck",
      "src_side": "L",
      "dst": "msg",
      "dst_side": "T"
    },
    {
      "id": "EVT",
      "src": "evt",
      "src_side": "L",
      "dst": "msg",
      "dst_side": "R"
    },
    {
      "id": "RQE",
      "src": "msg",
      "src_side": "L",
      "dst": "req",
      "dst_side": "R"
    },
    {
      "id": "COND",
      "src": "tmr",
      "src_side": "T",
      "dst": "req",
      "dst_side": "B"
    },
    {
      "id": "ARM",
      "src": "msg",
      "src_side": "B",
      "dst": "unp",
      "dst_side": "L"
    },
    {
      "id": "TXB",
      "src": "unp",
      "src_side": "R",
      "dst": "ftx",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "TGTRX",
      "block": "pck",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "TGTRX",
        "Receive queue"
      ]
    },
    {
      "id": "TGTTX",
      "block": "unp",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "TGTTX",
        "Transmit queue"
      ]
    },
    {
      "id": "TREQ",
      "block": "req",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "TREQ",
        "request"
      ]
    },
    {
      "id": "ROLE",
      "block": "req",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "ROLE",
        "Role change"
      ]
    },
    {
      "id": "TEVT",
      "block": "msg",
      "side": "T",
      "dir": "out",
      "pos": -140,
      "text": [
        "TEVT",
        "Events"
      ]
    },
    {
      "id": "RSTRQ",
      "block": "msg",
      "side": "B",
      "dir": "out",
      "pos": 140,
      "text": [
        "RSTRQ",
        "Reset requests"
      ]
    },
    {
      "id": "TRXB",
      "block": "frx",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "TRXB",
        "u_tgt_cdc"
      ]
    },
    {
      "id": "TEV",
      "block": "evt",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "TEV",
        "Synced events"
      ]
    },
    {
      "id": "TTXB",
      "block": "ftx",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "TTXB",
        "u_tgt_cdc"
      ]
    },
    {
      "id": "SYNC",
      "block": "tmr",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "SYNC",
        "synced lines"
      ]
    },
    {
      "id": "LIVE",
      "block": "evt",
      "side": "B",
      "dir": "out",
      "pos": -140,
      "text": [
        "LIVE",
        "Live status"
      ]
    },
    {
      "id": "TAPR",
      "block": "frx",
      "side": "T",
      "dir": "out",
      "pos": 0,
      "text": [
        "TAPR",
        "Checker tap"
      ]
    },
    {
      "id": "TAPT",
      "block": "ftx",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "TAPT",
        "Checker tap"
      ]
    },
    {
      "id": "TAPE",
      "block": "evt",
      "side": "B",
      "dir": "out",
      "pos": 140,
      "text": [
        "TAPE",
        "Checker tap"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "RXB",
      "name": "Received bytes",
      "category": "Internal",
      "active": "Receive crossing starts",
      "signals": "Receive crossing -> Word packer: w_rd_valid, w_rd_data; Word packer -> Receive crossing: w_rd_en"
    },
    {
      "id": "MLEN",
      "name": "Message length",
      "category": "Internal",
      "active": "Word packer starts",
      "signals": "Word packer -> Message builder: w_byte_cnt, w_msg_end, w_ovf"
    },
    {
      "id": "EVT",
      "name": "Bus events",
      "category": "Internal",
      "active": "Events and status starts",
      "signals": "Events and status -> Message builder: w_evt"
    },
    {
      "id": "RQE",
      "name": "Request events",
      "category": "Internal",
      "active": "Message builder starts",
      "signals": "Message builder -> Request logic: w_req_ack, w_req_nack, w_req_lost, w_start_seen"
    },
    {
      "id": "COND",
      "name": "Bus condition",
      "category": "Internal",
      "active": "Bus timers starts",
      "signals": "Bus timers -> Request logic: w_cond_ok"
    },
    {
      "id": "ARM",
      "name": "Read message",
      "category": "Internal",
      "active": "Message builder starts",
      "signals": "Message builder -> Word unpacker: w_msg_arm, w_flush"
    },
    {
      "id": "TXB",
      "name": "Bytes to send",
      "category": "Internal",
      "active": "Word unpacker starts",
      "signals": "Word unpacker -> Transmit crossing: w_wr_en, w_wr_data; Transmit crossing -> Word unpacker: w_wr_full"
    },
    {
      "id": "TGTRX",
      "name": "Receive queue",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tgt_rx_ready; out: o_tgt_rx_valid, o_tgt_rx_data"
    },
    {
      "id": "TGTTX",
      "name": "Transmit queue",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tgt_tx_valid, i_tgt_tx_data; out: o_tgt_tx_ready"
    },
    {
      "id": "TREQ",
      "name": "Request and settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tgt_req, i_tgt_config"
    },
    {
      "id": "ROLE",
      "name": "Role change",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_role_give_req, i_role_active; out: o_role_take_req"
    },
    {
      "id": "TEVT",
      "name": "Events",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_tgt_event"
    },
    {
      "id": "RSTRQ",
      "name": "Reset requests",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_ctrl_rst_per_req, o_ctrl_rst_chip_req"
    },
    {
      "id": "TRXB",
      "name": "Receive crossing",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_rx_entry, i_rx_wsync; out: o_rx_rptr"
    },
    {
      "id": "TEV",
      "name": "Synchronized events",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_evt_sync, i_mode_sync, i_busy_sync, i_val_sync, i_tgt_state; out: o_start_toggle, o_tgt_en"
    },
    {
      "id": "TTXB",
      "name": "Transmit crossing",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tx_rsync; out: o_tx_mem, o_tx_base, o_tx_wgray"
    },
    {
      "id": "SYNC",
      "name": "Synchronized lines",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_scl_sync, i_sda_sync"
    },
    {
      "id": "LIVE",
      "name": "Live status",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_live_ack_sync; out: o_live, o_live_req"
    },
    {
      "id": "TAPR",
      "name": "Receive tap",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_tap_rx_pop, o_tap_rx_entry"
    },
    {
      "id": "TAPT",
      "name": "Transmit tap",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_tap_tx_wr, o_tap_tx_byte, o_tap_tx_flush"
    },
    {
      "id": "TAPE",
      "name": "Event tap",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_tap_evt"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_tgt_core. Source: `figures/m_i3c_tgt_core_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_tgt_tx_valid` | input | 1 | level | CLK-CORE | 0 | A target transmit word is available | u_host `o_tgt_tx_valid` |
| `i_tgt_tx_data` | input | 32 | data, valid with tgt_tx_valid | CLK-CORE | 0 | Target transmit word | u_host `o_tgt_tx_data` |
| `i_tgt_rx_ready` | input | 1 | level | CLK-CORE | 1 | The target receive queue has space | u_host `o_tgt_rx_ready` |
| `i_tgt_req` | input | 48 | data, stable while a request is pending | CLK-CORE | 0 | Request type, target number, mandatory byte, payload and start bit | u_host `o_tgt_req` |
| `i_tgt_config` | input | Fields | static | CLK-CORE | Workbook | Target enable, identity and options | u_host `o_tgt_config` |
| `o_tgt_tx_ready` | output | 1 | level | CLK-CORE | 0 | Takes the target transmit word | u_host `i_tgt_tx_ready` |
| `o_tgt_rx_valid` | output | 1 | level | CLK-CORE | 0 | A target receive word is offered | u_host `i_tgt_rx_valid` |
| `o_tgt_rx_data` | output | 32 | data, valid with tgt_rx_valid | CLK-CORE | 0 | Target receive word | u_host `i_tgt_rx_data` |
| `o_tgt_event` | output | 14 + 32 | pulse, 1 cycle each | CLK-CORE | 0 | Event pulses of the target interrupt set and the message entry | u_host `i_tgt_event` |
| `o_role_take_req` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | The standby device accepted the role | u_ctrl_cmd `i_role_take_req` |
| `i_role_give_req` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | The role was given to another device | u_ctrl_cmd `o_role_give_req` |
| `i_role_active` | input | 1 | level | CLK-CORE | 0 | This IP is the active controller | u_ctrl_cmd `o_role_active` |
| `i_tgt_state` | input | Fields | data, stable after its toggle | CLK-SCL | 0 | Address, length limits, enables and group addresses | u_tgt_sdr `o_tgt_state` |
| `o_start_toggle` | output | 1 | level, each change is one request | CLK-CORE | 0 | Asks to pull SDA low for a START | u_tgt_sdr `i_start_toggle` |
| `o_tgt_en` | output | 1 | static | CLK-CORE | 0 | Target enable | u_tgt_sdr and u_pad `i_tgt_en` |
| `i_scl_sync` | input | 1 | level | CLK-CORE | 1 | SCL after two flops | u_pad `o_scl_sync` |
| `i_sda_sync` | input | 1 | level | CLK-CORE | 1 | SDA after two flops | u_pad `o_sda_sync` |
| `o_ctrl_rst_per_req` | output | 1 | level | CLK-CORE | 0 | Reset request for the peripheral | Parent output |
| `o_ctrl_rst_chip_req` | output | 1 | level | CLK-CORE | 0 | Reset request for the chip | Parent output |
| `o_rx_rptr` | output | 2 | level | CLK-CORE | 0 | Read pointer of the receive crossing | u_tgt_cdc `i_rx_rptr` |
| `i_rx_entry` | input | 12 | data, stable when the pointers differ; written in CLK-SCL | CLK-CORE | 0 | Entry at the read pointer: mark (4) and byte (8) | u_tgt_cdc `o_rx_entry` |
| `i_rx_wsync` | input | 3 | level, Gray code | CLK-CORE | 0 | Synchronized write pointer of the receive crossing | u_tgt_cdc `o_rx_wsync` |
| `o_tx_mem` | output | 4 x 9 | data, stable while it is not read | CLK-CORE | 0 | Memory of the transmit crossing: last mark and byte | u_tgt_cdc `i_tx_mem` |
| `o_tx_base` | output | 3 | data, stable before a load | CLK-CORE | 0 | Start point of the next message | u_tgt_cdc `i_tx_base` |
| `o_tx_wgray` | output | 3 | level, Gray code | CLK-CORE | 0 | Write pointer of the transmit crossing | u_tgt_cdc `i_tx_wgray` |
| `i_tx_rsync` | input | 3 | level, Gray code | CLK-CORE | 0 | Synchronized read pointer of the transmit crossing | u_tgt_cdc `o_tx_rsync` |
| `i_evt_sync` | input | 12 | level, each change is one event | CLK-CORE | 0 | Synchronized toggles for START, STOP, patterns, address and request results | u_tgt_cdc `o_evt_sync` |
| `i_mode_sync` | input | 2 | level | CLK-CORE | 0 | Synchronized HDR mode of the bus | u_tgt_cdc `o_mode_sync` |
| `i_busy_sync` | input | 1 | level | CLK-CORE | 0 | The target is addressed | u_tgt_cdc `o_busy_sync` |
| `i_val_sync` | input | 2 | level | CLK-CORE | 0 | Synchronized SDA value flops of the SCL side | u_tgt_cdc `o_val_sync` |
| `o_live` | output | 17 | data, stable until the acknowledge | CLK-CORE | 0 | Copy of the live status | u_tgt_cdc `i_live` |
| `o_live_req` | output | 1 | level, each change is one request | CLK-CORE | 0 | A new copy is ready | u_tgt_cdc `i_live_req` |
| `i_live_ack_sync` | input | 1 | level, each change is one acknowledge | CLK-CORE | 0 | The copy was taken | u_tgt_cdc `o_live_ack_sync` |
| `o_tap_rx_pop` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | An entry is taken from the receive crossing | Parent, target checker |
| `o_tap_rx_entry` | output | 12 | data, valid with tap_rx_pop | CLK-CORE | 0 | The entry | Parent, target checker |
| `o_tap_tx_wr` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | A byte is written into the transmit crossing | Parent, target checker |
| `o_tap_tx_byte` | output | 9 | data, valid with tap_tx_wr | CLK-CORE | 0 | Last mark and byte | Parent, target checker |
| `o_tap_tx_flush` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | All bytes that were not sent are dropped | Parent, target checker |
| `o_tap_evt` | output | 12 | pulse, 1 cycle each | CLK-CORE | 0 | Event pulses, one for each change of a toggle | Parent, target checker |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| TGTRX, Receive queue | `o_tgt_rx_valid`, `o_tgt_rx_data`, `i_tgt_rx_ready` | This module | Valid and ready; a missing ready loses data |
| TGTTX, Transmit queue | `i_tgt_tx_valid`, `i_tgt_tx_data`, `o_tgt_tx_ready` | Peer | Valid and ready |
| TREQ, Request and settings | `i_tgt_req`, `i_tgt_config` | Peer | Level until the result |
| ROLE, Role change | `o_role_take_req`, `i_role_give_req`, `i_role_active` | This module | One-cycle requests |
| TEVT, Events | `o_tgt_event` | This module | One-cycle pulses |
| RSTRQ, Reset requests | `o_ctrl_rst_per_req`, `o_ctrl_rst_chip_req` | This module | Level, cleared by software or reset |
| TRXB, Receive crossing | `o_rx_rptr`, `i_rx_entry`, `i_rx_wsync` | Peer | The entry is read when the write pointer differs from the read pointer |
| TEV, Synchronized events | `i_evt_sync`, `i_mode_sync`, `i_busy_sync`, `i_val_sync`, `i_tgt_state`, `o_start_toggle`, `o_tgt_en` | Peer | Each change of a toggle is one event |
| TTXB, Transmit crossing | `o_tx_mem`, `o_tx_base`, `o_tx_wgray`, `i_tx_rsync` | This module | An entry is written before the write pointer passes it |
| LIVE, Live status | `o_live`, `o_live_req`, `i_live_ack_sync` | This module | Request and acknowledge toggles; the copy is stable in between |
| TAPR, Receive tap | `o_tap_rx_pop`, `o_tap_rx_entry` | This module | One pulse for each entry |
| TAPT, Transmit tap | `o_tap_tx_wr`, `o_tap_tx_byte`, `o_tap_tx_flush` | This module | One pulse for each byte or flush |
| TAPE, Event tap | `o_tap_evt` | This module | One pulse for each event |
| SYNC, Synchronized lines | `i_scl_sync`, `i_sda_sync` | Peer | Levels |

- **Ordering:** the crossing FIFO and the event toggles are two paths. The message builder waits until the FIFO is empty before it closes an entry.
- **Taps:** the tap outputs are combinational copies of internal signals. They have no effect on the function. The target checker registers them.
- **Entry data:** `i_rx_entry` comes from flops of the SCL domain. It may be used only in a cycle in which the pointers show an entry.

### 5.3 As-built ports

In 5.1 the rows `i_tgt_req`, `i_tgt_config`, `i_tgt_state` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_tgt_arm` | input | 1 bit | Target queues of u_host | u_host `o_tgt_arm` |
| `o_tgt_msg` | output | [63:0] | Target queues of u_host | u_host `i_tgt_msg` |
| `o_tx_vt` | output | [1:0] | Bytes to send, taken by the SCL falling edge | u_tgt_sdr `i_tx_vt` |
| `o_tx_len` | output | [15:0] | Bytes to send, taken by the SCL falling edge | u_tgt_hdr `i_hdr_tx_len` |
| `i_dyn_addr` | input | [3:0][7:0] | Events and state of the SCL side | u_tgt_sdr `i_dyn_addr`, u_tgt_ccc `o_dyn_addr` |
| `i_grp_addr` | input | [15:0][7:0] | Events and state of the SCL side | u_tgt_sdr `i_grp_addr`, u_tgt_ccc `o_grp_addr` |
| `i_ccc_ibi_on` | input | 1 bit | Events and state of the SCL side | u_tgt_ccc `o_ccc_ibi_on` |
| `i_ccc_crr_on` | input | 1 bit | Events and state of the SCL side | u_tgt_ccc `o_ccc_crr_on` |
| `i_ccc_hj_on` | input | 1 bit | Events and state of the SCL side | u_tgt_ccc `o_ccc_hj_on` |
| `i_ccc_act_sts` | input | [1:0] | Events and state of the SCL side | u_tgt_ccc `o_ccc_act_sts` |
| `i_ccc_rst_act` | input | [3:0] | Events and state of the SCL side | u_tgt_ccc `o_ccc_rst_act` |
| `i_ccc_escal` | input | 1 bit | Events and state of the SCL side | u_tgt_ccc `o_ccc_escal` |
| `i_ccc_mrl` | input | [15:0] | Events and state of the SCL side | u_tgt_ccc `o_ccc_mrl` |
| `i_ccc_mwl` | input | [15:0] | Events and state of the SCL side | u_tgt_ccc `o_ccc_mwl` |
| `i_ccc_acc_nak` | input | 1 bit | Events and state of the SCL side | u_tgt_ccc `o_ccc_acc_nak` |
| `o_tgt_clr` | output | 1 bit | Control of the SCL side: clear after a switch-off, held until the first SCL clock after the switch-on (DEC-052) | u_tgt_ccc, u_tgt_sdr and u_pad `i_tgt_clr` |
| `o_req_pend` | output | 1 bit | Control of the SCL side | u_tgt_sdr `i_req_pend` |
| `o_req_type` | output | [1:0] | Control of the SCL side | u_tgt_sdr `i_req_type` |
| `o_req_vt` | output | [1:0] | Control of the SCL side | u_tgt_sdr `i_req_vt` |
| `o_req_mdb_en` | output | 1 bit | Control of the SCL side | u_tgt_sdr `i_req_mdb_en` |
| `o_req_mdb` | output | [7:0] | Control of the SCL side | u_tgt_sdr `i_req_mdb` |
| `o_req_plen` | output | [2:0] | Control of the SCL side | u_tgt_sdr `i_req_plen` |
| `o_req_data` | output | [31:0] | Control of the SCL side | u_tgt_sdr `i_req_data` |
| `o_daa_ok` | output | 1 bit | Control of the SCL side | u_tgt_ccc `i_daa_ok` |
| `o_da_pre_toggle` | output | 1 bit | Control of the SCL side | u_tgt_ccc `i_da_pre_toggle` |
| `o_da_pre_addr` | output | [6:0] | Control of the SCL side | u_tgt_ccc `i_da_pre_addr` |
| `o_ent_on` | output | [3:0] | Effective identity and options for the SCL side | u_tgt_sdr `i_cfg_ent_on`, u_tgt_ccc `i_cfg_ent_on` |
| `o_ent_sa_vld` | output | [3:0] | Effective identity and options for the SCL side | u_tgt_sdr `i_cfg_sa_vld`, u_tgt_ccc `i_cfg_sa_vld` |
| `o_ent_sa` | output | [3:0][6:0] | Effective identity and options for the SCL side | u_tgt_sdr `i_cfg_sa`, u_tgt_ccc `i_cfg_sa` |
| `o_ent_pid` | output | [3:0][47:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_pid` |
| `o_ent_bcr` | output | [3:0][7:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_bcr` |
| `o_ent_dcr` | output | [3:0][7:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_dcr` |
| `o_ent_per_time` | output | [7:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_per_time` |
| `o_ent_chip_time` | output | [7:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_chip_time` |
| `o_ent_gcap1` | output | [2:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_gcap1` |
| `o_ent_gcap2` | output | [3:0] | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_gcap2` |
| `o_ent_sc_on` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_sc_on` |
| `o_ent_daa_ent` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_daa_ent` |
| `o_ent_daa_dasa` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_daa_dasa` |
| `o_ent_daa_aasa` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_daa_aasa` |
| `o_ent_rst_chip` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_rst_chip` |
| `o_ent_clr_da` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_ccc `i_cfg_clr_da` |
| `o_ent_nack_priv` | output | 1 bit | Effective identity and options for the SCL side | u_tgt_sdr `i_cfg_nack_priv` |
| `i_cfg_en` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_en`, u_host `i_cfg_tgt_en` |
| `i_cfg_hj_en` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_hj_en` |
| `i_cfg_nack_all` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_nack_all` |
| `i_cfg_sts_max` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_sts_max` |
| `i_cfg_tx_rst` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_tx_rst`, u_host `i_cfg_tgt_tx_rst` |
| `i_cfg_rx_rst` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_ctrl_rx_rst`, u_host `i_cfg_tgt_rx_rst` |
| `i_cfg_vendor` | input | [7:0] | Settings: target control and status bytes | u_csr `o_i3c_t_gsts_vendor` |
| `i_cfg_act_mode` | input | [1:0] | Settings: target control and status bytes | u_csr `o_i3c_t_gsts_act_mode` |
| `i_cfg_pend` | input | [3:0] | Settings: target control and status bytes | u_csr `o_i3c_t_gsts_pend` |
| `i_cfg_per_req` | input | 1 bit | Settings: target control and status bytes | u_csr `o_i3c_t_rst_per_req` |
| `i_cfg_per_time` | input | [7:0] | Settings: target control and status bytes | u_csr `o_i3c_t_rst_per_time` |
| `i_cfg_chip_time` | input | [7:0] | Settings: target control and status bytes | u_csr `o_i3c_t_rst_chip_time` |
| `i_cfg_vt_en` | input | [PARA_VTGT_NUM-1:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_addr_vt_en` |
| `i_cfg_sa_vld` | input | [PARA_VTGT_NUM-1:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_addr_sa_vld` |
| `i_cfg_sa` | input | [PARA_VTGT_NUM-1:0][6:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_addr_sa` |
| `i_cfg_bcr` | input | [PARA_VTGT_NUM-1:0][7:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_char_bcr` |
| `i_cfg_dcr` | input | [PARA_VTGT_NUM-1:0][7:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_char_dcr` |
| `i_cfg_pidh` | input | [PARA_VTGT_NUM-1:0][15:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_pidh_pid` |
| `i_cfg_pidl` | input | [PARA_VTGT_NUM-1:0][31:0] | Settings: identity of each virtual target, unused entries are 0 | u_csr `o_i3c_t_pidl_pid` |
| `i_cfg_req_start` | input | 1 bit | Settings: request and transmit message | u_csr `o_i3c_t_req_start`, u_csr `i_hw_clr_i3c_t_req_start` |
| `i_cfg_req_cancel` | input | 1 bit | Settings: request and transmit message | u_csr `o_i3c_t_req_cancel`, u_csr `i_hw_clr_i3c_t_req_cancel` |
| `i_cfg_req_type` | input | 1 bit | Settings: request and transmit message | u_csr `o_i3c_t_req_type` |
| `i_cfg_req_vt` | input | [1:0] | Settings: request and transmit message | u_csr `o_i3c_t_req_vt` |
| `i_cfg_req_plen` | input | [2:0] | Settings: request and transmit message | u_csr `o_i3c_t_req_plen` |
| `i_cfg_req_mdb` | input | [7:0] | Settings: request and transmit message | u_csr `o_i3c_t_req_mdb` |
| `i_cfg_req_dat` | input | [31:0] | Settings: request and transmit message | u_csr `o_i3c_t_req_dat_data` |
| `i_cfg_msg_vt` | input | [1:0] | Settings: request and transmit message | u_csr `o_i3c_t_tx_msg_vt` |
| `i_cfg_msg_len` | input | [15:0] | Settings: request and transmit message | u_csr `o_i3c_t_tx_msg_len` |
| `i_cfg_aval` | input | [15:0] | Settings: bus times | u_csr `o_i3c_tm_free_aval` |
| `i_cfg_idle` | input | [15:0] | Settings: bus times | u_csr `o_i3c_tm_idle_idle` |
| `i_cfg_tick` | input | [9:0] | Settings: bus times | u_csr `o_i3c_tm_tick_tick`, u_ctrl_bit `i_cfg_tick` |
| `i_cfg_sc_en` | input | [1:0] | Settings: standby role | u_csr `o_i3c_sc_ctrl_en`, u_host `i_cfg_sc_en`, u_ctrl_bit `i_cfg_sc_en` |
| `i_cfg_sc_rst_chip` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_rst_chip` |
| `i_cfg_sc_daa_ent` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_daa_ent` |
| `i_cfg_sc_daa_dasa` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_daa_dasa` |
| `i_cfg_sc_daa_aasa` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_daa_aasa` |
| `i_cfg_sc_xact_en` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_xact_en` |
| `i_cfg_sc_crr_send` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_crr_send`, u_csr `i_hw_clr_i3c_sc_ctrl_crr_send` |
| `i_cfg_sc_slept` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_slept` |
| `i_cfg_sc_acr_op` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_acr_op`, u_ctrl_cmd `i_cfg_acr_op` |
| `i_cfg_sc_dly_nak` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_dly_nak` |
| `i_cfg_sc_rx_nak` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_ctrl_rx_nak` |
| `i_cfg_sc_sa_vld` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_addr_sa_vld` |
| `i_cfg_sc_sa` | input | [6:0] | Settings: standby role | u_csr `o_i3c_sc_addr_sa` |
| `i_cfg_sc_bcr_var` | input | [4:0] | Settings: standby role | u_csr `o_i3c_sc_char_bcr_var` |
| `i_cfg_sc_dcr` | input | [7:0] | Settings: standby role | u_csr `o_i3c_sc_char_dcr` |
| `i_cfg_sc_pid_hi` | input | [14:0] | Settings: standby role | u_csr `o_i3c_sc_char_pid_hi` |
| `i_cfg_sc_pid` | input | [31:0] | Settings: standby role | u_csr `o_i3c_sc_pid_pid` |
| `i_cfg_sc_gcap1` | input | [2:0] | Settings: standby role | u_csr `o_i3c_sc_gcap_byte1` |
| `i_cfg_sc_gcap2` | input | [3:0] | Settings: standby role | u_csr `o_i3c_sc_gcap_byte2` |
| `i_cfg_sc_clr_da` | input | 1 bit | Settings: standby role | u_csr `o_i3c_sc_rsta_clr_da` |
| `i_cfg_sc_per_time` | input | [7:0] | Settings: standby role | u_csr `o_i3c_sc_rsta_per_time` |
| `i_cfg_sc_chip_time` | input | [7:0] | Settings: standby role | u_csr `o_i3c_sc_rsta_chip_time` |
| `i_cfg_hc_addr` | input | [7:0] | Settings: standby role | u_csr `o_i3c_hc_addr_valid`, u_csr `o_i3c_hc_addr_addr` |
| `o_csr_da_vld` | output | [3:0] | Results for the registers | u_csr `i_i3c_t_addr_da_vld` |
| `o_sc_da_vld` | output | 1 bit | Results for the registers | u_csr `i_i3c_sc_addr_da_vld` |
| `o_csr_da` | output | [3:0][6:0] | Results for the registers | u_csr `i_i3c_t_addr_da`, u_csr `i_i3c_sc_addr_da` |
| `o_csr_grp_vld` | output | [15:0] | Results for the registers | u_csr `i_i3c_t_grp_valid` |
| `o_csr_grp` | output | [15:0][6:0] | Results for the registers | u_csr `i_i3c_t_grp_addr` |
| `o_csr_rst_act` | output | [3:0] | Results for the registers | u_csr `i_i3c_t_sts_rst_act` |
| `o_csr_act_sts` | output | [1:0] | Results for the registers | u_csr `i_i3c_t_sts_act_sts` |
| `o_csr_hdr_mode` | output | [1:0] | Results for the registers | u_csr `i_i3c_t_sts_hdr_mode` |
| `o_csr_hj_on` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_sts_hj_on` |
| `o_csr_crr_on` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_sts_crr_on` |
| `o_csr_ibi_on` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_sts_ibi_on` |
| `o_csr_act` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_sts_act` |
| `o_csr_busy` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_sts_busy` |
| `o_csr_req_result` | output | [2:0] | Results for the registers | u_csr `i_i3c_t_req_sts_result` |
| `o_csr_req_pend` | output | 1 bit | Results for the registers | u_csr `i_i3c_t_req_sts_pend` |
| `o_csr_max_we` | output | 1 bit | Results for the registers | u_host `i_tgt_max_we` |
| `o_csr_mrl` | output | [15:0] | Results for the registers | u_host `i_tgt_max` |
| `o_csr_mwl` | output | [15:0] | Results for the registers | u_host `i_tgt_max` |
| `o_csr_per_req_we` | output | 1 bit | Results for the registers | u_csr `i_hw_we_i3c_t_rst_per_req` |
| `o_csr_sc_hj_done` | output | 1 bit | Results for the registers | u_csr `i_i3c_sc_sts_hj_done` |
| `o_csr_sc_crr` | output | [2:0] | Results for the registers | u_csr `i_i3c_sc_sts_crr` |
| `o_csr_sc_action` | output | [7:0] | Results for the registers | u_csr `i_i3c_sc_rsta_action` |
| `o_csr_dly_nak_we` | output | 1 bit | Results for the registers | u_csr `i_hw_we_i3c_sc_ctrl_dly_nak` |
| `o_csr_rx_nak_we` | output | 1 bit | Results for the registers | u_csr `i_hw_we_i3c_sc_ctrl_rx_nak` |
| `o_csr_hc_addr_we` | output | 1 bit | Results for the registers | u_host `i_own_addr_we` |
| `o_csr_hc_addr` | output | [7:0] | Results for the registers | u_host `i_own_addr` |
| `o_sc_event` | output | [5:0] | Standby events: 0 refused command, 1 setting, 2 reset, 3 role refused, 4 address, 5 request | u_host `i_sc_event_tgt` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_EN_HOT_JOIN` | 1 | 0, 1 | Idle timer and request |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Address and identity registers |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Address comparators |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Target request logic

Sends an in-band interrupt, Hot-Join or controller role request. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_REQ_IDLE | Waits for software or for the Hot-Join condition | None | COND: `w_req_start && w_req_allowed` |
| ENUM_ST_REQ_COND | Waits for the bus condition or for a header of the controller | Timer runs | PULL: `w_cond_ok && w_scl_high && w_sda_high`<br>SENT: `w_start_seen`<br>DONE: `w_req_cancel \|\| !w_req_allowed` |
| ENUM_ST_REQ_PULL | Holds SDA low until the controller drives SCL low | Start request toggle set | SENT: `w_scl_fall_seen` |
| ENUM_ST_REQ_SENT | Waits for the result of the SCL domain | None | COND: `w_req_lost`<br>DONE: `w_req_ack \|\| w_req_nack` |
| ENUM_ST_REQ_DONE | Stores the result | Result field, `req` or `hj` event | IDLE: `1'b1` |

![FSM state diagram: Target request logic](figures/i3c_fsm_req.svg)

```json
{
  "page_name": "FSM_REQ",
  "out_name": "i3c_fsm_req.drawio",
  "function": "Target request logic",
  "initial": "ENUM_ST_REQ_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_REQ_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_COND",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_PULL",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_SENT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_REQ_DONE",
      "conditional_exit": false,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_REQ_IDLE",
      "dst": "ENUM_ST_REQ_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_COND",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_PULL",
      "dst": "ENUM_ST_REQ_PULL",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_IDLE",
      "dst": "ENUM_ST_REQ_COND",
      "label": "request",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_PULL",
      "label": "bus condition",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "header started",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_COND",
      "dst": "ENUM_ST_REQ_DONE",
      "label": "cancel or disabled",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_PULL",
      "dst": "ENUM_ST_REQ_SENT",
      "label": "SCL falling",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_COND",
      "label": "arbitration lost",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_REQ_SENT",
      "dst": "ENUM_ST_REQ_DONE",
      "label": "answered",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_REQ_DONE",
      "dst": "ENUM_ST_REQ_IDLE",
      "label": "stored",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "request",
      "expression": "w_req_start && w_req_allowed"
    },
    {
      "label": "bus condition",
      "expression": "w_cond_ok && w_scl_high && w_sda_high"
    },
    {
      "label": "header started",
      "expression": "w_start_seen"
    },
    {
      "label": "cancel or disabled",
      "expression": "w_req_cancel || !w_req_allowed"
    },
    {
      "label": "SCL falling",
      "expression": "w_scl_fall_seen"
    },
    {
      "label": "arbitration lost",
      "expression": "w_req_lost"
    },
    {
      "label": "answered",
      "expression": "w_req_ack || w_req_nack"
    },
    {
      "label": "stored",
      "expression": "1'b1"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_REQ_IDLE": [
        300,
        300
      ],
      "ENUM_ST_REQ_COND": [
        806,
        300
      ],
      "ENUM_ST_REQ_PULL": [
        1312,
        300
      ],
      "ENUM_ST_REQ_SENT": [
        1312,
        696
      ],
      "ENUM_ST_REQ_DONE": [
        530,
        696
      ]
    }
  }
}
```

*Figure 7-1. FSM state diagram: Target request logic. Source: `figures/i3c_fsm_req.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: fourth byte crosses and completes a word | i_clk_core, i_rx_push and i_rx_byte of u_tgt_cdc, w_rd_valid, byte index, o_tgt_rx_valid, o_tgt_rx_data, i_tgt_rx_ready | [MWF-01](figures/i3c_tgt_core_wf_rx.svg) |
| MWF-02 | MFN-02 | error: overflow: a word completes while the receive queue is full | i_clk_core, w_rd_valid, byte index, o_tgt_rx_valid, i_tgt_rx_ready, o_tgt_event (ovf), message error | [MWF-02](figures/i3c_tgt_core_wf_ovf.svg) |
| MWF-03 | MFN-03 | success: interrupt request accepted | SCL, SDA, start bit of i_tgt_req, request state, o_start_toggle, w_cond_ok, o_tgt_event (req), i3c_t_req_sts.result | [MWF-03](figures/i3c_tgt_core_wf_req.svg) |
| WF-009 | MFN-03 | TOP section 10.3: in-band interrupt with a mandatory byte | phase, SCL, SDA, SDA driver, SCL driven low, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt), request state | [WF-009](../figures/i3c_wf_ibi_mdb.svg) |
| WF-011 | MFN-03 | TOP section 10.3: Hot-Join request, then address assignment | frame, SDA driver, i3c_t_ctrl.en, request state, i3c_t_irq_raw.hj, i3c_t_addr.da_vld, IBI queue push | [WF-011](../figures/i3c_wf_hot_join.svg) |
| WF-016 | MFN-04 | TOP section 10.3: HDR exit pattern and target reset pattern | pattern, SCL, SDA, SDA edges, exit seen, reset pattern seen, o_ctrl_rst_per_req | [WF-016](../figures/i3c_wf_patterns.svg) |

![MWF-01: fourth byte crosses and completes a word](figures/i3c_tgt_core_wf_rx.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p......|.."
   }
  ],
  [
   "SCL side",
   {
    "name": "i_rx_push (u_tgt_cdc)",
    "wave": "01.....|0."
   },
   {
    "name": "i_rx_byte (u_tgt_cdc)",
    "wave": "x=.....|x.",
    "data": [
     "B3"
    ]
   }
  ],
  [
   "Crossing",
   {
    "name": "w_rd_valid",
    "wave": "0..10..|.."
   }
  ],
  [
   "Packer",
   {
    "name": "byte index",
    "wave": "=...=..|..",
    "data": [
     "3",
     "0"
    ]
   }
  ],
  [
   "Queue",
   {
    "name": "o_tgt_rx_valid",
    "wave": "0....10|.."
   },
   {
    "name": "o_tgt_rx_data",
    "wave": "x....=x|..",
    "data": [
     "word"
    ]
   },
   {
    "name": "i_tgt_rx_ready",
    "wave": "1......|.."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: fourth byte crosses and completes a word"
 },
 "foot": {
  "text": "One cell is one clock cycle. One SCL cycle is about 48 core cycles at 12.5 MHz."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: a word completes while the receive queue is full](figures/i3c_tgt_core_wf_ovf.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p....|..."
   }
  ],
  [
   "Crossing",
   {
    "name": "w_rd_valid",
    "wave": "010..|..."
   }
  ],
  [
   "Packer",
   {
    "name": "byte index",
    "wave": "=.=..|...",
    "data": [
     "3",
     "0"
    ]
   }
  ],
  [
   "Queue",
   {
    "name": "o_tgt_rx_valid",
    "wave": "1....|.0."
   },
   {
    "name": "i_tgt_rx_ready",
    "wave": "0....|1.."
   }
  ],
  [
   "Event",
   {
    "name": "o_tgt_event (ovf)",
    "wave": "0..10|..."
   },
   {
    "name": "message error",
    "wave": "=..=.|...",
    "data": [
     "0x0",
     "0x3"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-02: a word completes while the receive queue is full"
 },
 "foot": {
  "text": "One cell is one clock cycle. The bytes are dropped and the message keeps its error."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-03: interrupt request accepted](figures/i3c_tgt_core_wf_req.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "SCL",
    "wave": "1..|...0.|.."
   },
   {
    "name": "SDA",
    "wave": "1..|..0..|.."
   }
  ],
  [
   "Request",
   {
    "name": "start bit of i_tgt_req",
    "wave": "01.|.....|.0"
   },
   {
    "name": "request state",
    "wave": "=.=|.=..=|==",
    "data": [
     "IDLE",
     "COND",
     "PULL",
     "SENT",
     "DONE",
     "IDLE"
    ]
   },
   {
    "name": "o_start_toggle",
    "wave": "0..|.1...|.."
   },
   {
    "name": "w_cond_ok",
    "wave": "0..|1....|.."
   }
  ],
  [
   "Result",
   {
    "name": "o_tgt_event (req)",
    "wave": "0..|.....|10"
   },
   {
    "name": "i3c_t_req_sts.result",
    "wave": "=..|.....|=.",
    "data": [
     "0x0",
     "0x1"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-03: interrupt request accepted"
 },
 "foot": {
  "text": "Cells show order, not time."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_t_req`, `i3c_t_req_dat`, `i3c_t_req_sts` | as in the workbook | Request and result |
| `i3c_t_msg`, `i3c_t_tx_msg` | as in the workbook | Message entries |
| `i3c_t_rst` | as in the workbook | Reset request and times |
| `i3c_tm_free.aval`, `i3c_tm_idle` | rw | Bus condition times |
| `i3c_t_irq_*` | as in the workbook | Events |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Timer to request state: about 9 levels, counted from the structure | Registered zero flag; within target |

Area and power estimate: about 260 flops, and about 50 in the core side of the crossing FIFOs, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset sets both start toggles to 0, so SDA is released.
- If a START is seen in the same cycle in which the bus condition is met, the request joins that header.
- A cancel is accepted only before SDA is pulled low.
- Bytes that arrive while the receive queue is full are dropped, and the message still gets an entry.
- The order of events and bytes is kept: a message entry is written only after its last byte.
- The module has one clock and no synchronizer, so two copies of it run in lockstep when their inputs are equal and are delayed by the same number of cycles.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-004, TEST-022 | Byte pushed in the SCL domain: word in the target receive queue |
| MFN-02 | Simulation: TEST-004, TEST-022 | Receive queue full: `ovf` event and message error 0x3 |
| MFN-03 | Simulation: TEST-002 | `i3c_t_req.start` or Hot-Join: SDA pulled low, then a result |
| MFN-04 | Simulation: TEST-004, TEST-022 | Reset pattern seen: `o_ctrl_rst_per_req` or `o_ctrl_rst_chip_req` |
| Split from `m_i3c_tgt_cdc` | Formal equivalence of this module and `m_i3c_tgt_cdc` with the module before the split | Same function, clocks and resets for the default and the largest parameters |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
