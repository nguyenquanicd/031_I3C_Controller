---
module: "m_i3c_tgt_core"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M10. m_i3c_tgt_core module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. No RTL exists yet.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_core` |
| Parent and instance names | m_i3c_top / u_tgt_core |
| Purpose | Core clock side of the target: byte crossing, message entries, events and requests. |
| TOP requirements implemented | REQ-FUNC-004, REQ-FUNC-005 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core`; crossing FIFOs also CLK-SCL, `i_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Byte crossing in both directions | Always | REQ-FUNC-004 |
| MF-02 | Interrupt, role and Hot-Join requests | `PARA_EN_HOT_JOIN`, `PARA_EN_HANDOFF` | REQ-FUNC-005 |
| MF-03 | Target reset outputs | Always | REQ-FUNC-004 |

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
| Word packer | function | Joins four bytes into a word and closes the word at the end of a message. | Word (32), byte index (2) | `w_rd_valid`, `w_rd_data` (u_afifo_rx); port group TGTRX | `w_rd_en` (u_afifo_rx); `w_byte_cnt`, `w_msg_end`, `w_ovf` (Message builder); port group TGTRX |
| u_afifo_rx | instance (`m_vlsit_afifo`) | Crossing of received bytes, CDC-003. | 4 entries | `w_rd_en` (Word packer); port group TRXB | `w_rd_valid`, `w_rd_data` (Word packer) |
| Request logic | function | State machine of target requests (section 7). | State (3), start toggle | `w_req_ack`, `w_req_nack`, `w_req_lost`, `w_start_seen` (Message builder); `w_cond_ok` (Bus timers); port group TREQ; port group ROLE | port group ROLE |
| Message builder | function | Turns bus events into message entries, interrupt events and reset requests. | Length (16), type (4), error (3), reset flags (2) | `w_byte_cnt`, `w_msg_end`, `w_ovf` (Word packer); `w_evt_sync` (u_sync_evt) | `w_req_ack`, `w_req_nack`, `w_req_lost`, `w_start_seen` (Request logic); `w_msg_arm`, `w_flush` (Word unpacker); port group TEVT; port group RSTRQ |
| u_sync_evt | instance (`m_vlsit_sync`) | One synchronizer for each event toggle, CDC-005. | 2 flops for each toggle | port group TEV | `w_evt_sync` (Message builder); port group TEV |
| Bus timers | function | Measures bus available and bus idle time from the synchronized lines. | Counter (16), flags (2) | port group SYNC | `w_cond_ok` (Request logic) |
| Word unpacker | function | Splits words into bytes and adds the last mark. | Word (32), byte index (2), length (16) | `w_msg_arm`, `w_flush` (Message builder); `w_wr_full` (u_afifo_tx); port group TGTTX | `w_wr_en`, `w_wr_data` (u_afifo_tx); port group TGTTX |
| u_afifo_tx | instance (`m_vlsit_afifo`) | Crossing of bytes to send, CDC-004. | 4 entries | `w_wr_en`, `w_wr_data` (Word unpacker); port group TTXB | `w_wr_full` (Word unpacker); port group TTXB |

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
    "gap_v": 130,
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
      "Core clock side of the target: byte crossing, message entries, events and requests.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_core frame",
    "Core clock side of the target: byte crossing, message entries, events and requests.",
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
    "SYNC"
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
        "u_afifo_rx",
        "(m_vlsit_afifo)"
      ],
      "width": 220,
      "row": 0,
      "col": 3,
      "row_name": "u_afifo_rx (m_vlsit_afifo)",
      "function": "Crossing of received bytes, CDC-003.",
      "source": "Section 4.1"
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
      "key": "syn",
      "label": [
        "u_sync_evt",
        "(m_vlsit_sync)"
      ],
      "width": 200,
      "row": 1,
      "col": 2,
      "row_name": "u_sync_evt (m_vlsit_sync)",
      "function": "One synchronizer for each event toggle, CDC-005.",
      "source": "Section 4.1"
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
        "u_afifo_tx",
        "(m_vlsit_afifo)"
      ],
      "width": 220,
      "row": 2,
      "col": 3,
      "row_name": "u_afifo_tx (m_vlsit_afifo)",
      "function": "Crossing of bytes to send, CDC-004.",
      "source": "Section 4.1"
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
      "src": "syn",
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
        "SCL side"
      ]
    },
    {
      "id": "TEV",
      "block": "syn",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "TEV",
        "Event toggles"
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
        "SCL side"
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
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "RXB",
      "name": "Received bytes",
      "category": "Internal",
      "active": "u_afifo_rx starts",
      "signals": "u_afifo_rx -> Word packer: w_rd_valid, w_rd_data; Word packer -> u_afifo_rx: w_rd_en"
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
      "active": "u_sync_evt starts",
      "signals": "u_sync_evt -> Message builder: w_evt_sync"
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
      "signals": "Word unpacker -> u_afifo_tx: w_wr_en, w_wr_data; u_afifo_tx -> Word unpacker: w_wr_full"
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
      "signals": "in: i_role_give_req, i_role_active; out: o_role_take_req, o_role_rec_req"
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
      "name": "Received bytes, SCL side",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_rx_push, i_rx_byte, i_clk_scl, i_rst_n_scl"
    },
    {
      "id": "TEV",
      "name": "Event toggles",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_event_toggle, i_tgt_state; out: o_start_toggle, o_tgt_en"
    },
    {
      "id": "TTXB",
      "name": "Bytes to send, SCL side",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tx_pop; out: o_tx_byte, o_tx_empty"
    },
    {
      "id": "SYNC",
      "name": "Synchronized lines",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_scl_sync, i_sda_sync"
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
| `i_clk_scl` | input | 1 | clock | CLK-SCL | Stopped | SCL clock after the scan multiplexer | u_pad `o_clk_scl` |
| `i_rst_n_scl` | input | 1 | reset | CLK-SCL | 0 in reset | Reset of the SCL and SDA domains, active low | u_pad `o_rst_n_scl` |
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
| `o_role_rec_req` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | Software asks for the role | u_ctrl_cmd `i_role_rec_req` |
| `i_role_give_req` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | The role was given to another device | u_ctrl_cmd `o_role_give_req` |
| `i_role_active` | input | 1 | level | CLK-CORE | 0 | This IP is the active controller | u_ctrl_cmd `o_role_active` |
| `i_rx_push` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte was received | u_tgt_sdr `o_rx_push` |
| `i_rx_byte` | input | 8 + 4 | data, valid with rx_push | CLK-SCL | 0 | Byte, first and last mark, parity and address flags | u_tgt_sdr `o_rx_byte` |
| `i_tx_pop` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | The byte was sent | u_tgt_sdr `o_tx_pop` |
| `i_event_toggle` | input | 12 | level, each change is one event | CLK-SCL or CLK-SDA | 0 | Toggles for START, STOP, patterns, address and request results | u_tgt_sdr `o_event_toggle` |
| `i_tgt_state` | input | Fields | data, stable after its toggle | CLK-SCL | 0 | Address, length limits, enables and group addresses | u_tgt_sdr `o_tgt_state` |
| `o_tx_byte` | output | 8 + 1 | data, valid when tx_empty is 0 | CLK-SCL | 0 | Next byte and its last mark | u_tgt_sdr `i_tx_byte` |
| `o_tx_empty` | output | 1 | level | CLK-SCL | 1 | No byte is ready | u_tgt_sdr `i_tx_empty` |
| `o_start_toggle` | output | 1 | level, each change is one request | CLK-CORE | 0 | Asks to pull SDA low for a START | u_tgt_sdr `i_start_toggle` |
| `o_tgt_en` | output | 1 | static | CLK-CORE | 0 | Target enable | u_tgt_sdr `i_tgt_en` |
| `i_scl_sync` | input | 1 | level | CLK-CORE | 1 | SCL after two flops | u_pad `o_scl_sync` |
| `i_sda_sync` | input | 1 | level | CLK-CORE | 1 | SDA after two flops | u_pad `o_sda_sync` |
| `o_ctrl_rst_per_req` | output | 1 | level | CLK-CORE | 0 | Reset request for the peripheral | Parent output |
| `o_ctrl_rst_chip_req` | output | 1 | level | CLK-CORE | 0 | Reset request for the chip | Parent output |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| TGTRX, Receive queue | `o_tgt_rx_valid`, `o_tgt_rx_data`, `i_tgt_rx_ready` | This module | Valid and ready; a missing ready loses data |
| TGTTX, Transmit queue | `i_tgt_tx_valid`, `i_tgt_tx_data`, `o_tgt_tx_ready` | Peer | Valid and ready |
| TREQ, Request and settings | `i_tgt_req`, `i_tgt_config` | Peer | Level until the result |
| ROLE, Role change | `o_role_take_req`, `o_role_rec_req`, `i_role_give_req`, `i_role_active` | This module | One-cycle requests |
| TEVT, Events | `o_tgt_event` | This module | One-cycle pulses |
| RSTRQ, Reset requests | `o_ctrl_rst_per_req`, `o_ctrl_rst_chip_req` | This module | Level, cleared by software or reset |
| TRXB, Received bytes, SCL side | `i_rx_push`, `i_rx_byte`, `i_clk_scl`, `i_rst_n_scl` | Peer | Push on an SCL edge |
| TEV, Event toggles | `i_event_toggle`, `i_tgt_state`, `o_start_toggle`, `o_tgt_en` | Peer | Each change is one event |
| TTXB, Bytes to send, SCL side | `i_tx_pop`, `o_tx_byte`, `o_tx_empty` | This module | Pop on an SCL edge |
| SYNC, Synchronized lines | `i_scl_sync`, `i_sda_sync` | Peer | Levels |

- **Ordering:** the crossing FIFO and the event toggles are two paths. The message builder waits until the FIFO is empty before it closes an entry.

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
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
| MWF-01 | MFN-01 | success: fourth byte crosses and completes a word | i_clk_core, i_rx_push, i_rx_byte, w_rd_valid, byte index, o_tgt_rx_valid, o_tgt_rx_data, i_tgt_rx_ready | [MWF-01](figures/i3c_tgt_core_wf_rx.svg) |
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
    "name": "i_rx_push",
    "wave": "01.....|0."
   },
   {
    "name": "i_rx_byte",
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

Area and power estimate: about 260 flops, and about 90 in the crossing FIFOs, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset sets both start toggles to 0, so SDA is released.
- If a START is seen in the same cycle in which the bus condition is met, the request joins that header.
- A cancel is accepted only before SDA is pulled low.
- Bytes that arrive while the receive queue is full are dropped, and the message still gets an entry.
- The order of events and bytes is kept: a message entry is written only after its last byte.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-004, TEST-022 | Byte pushed in the SCL domain: word in the target receive queue |
| MFN-02 | Simulation: TEST-004, TEST-022 | Receive queue full: `ovf` event and message error 0x3 |
| MFN-03 | Simulation: TEST-002 | `i3c_t_req.start` or Hot-Join: SDA pulled low, then a result |
| MFN-04 | Simulation: TEST-004, TEST-022 | Reset pattern seen: `o_ctrl_rst_per_req` or `o_ctrl_rst_chip_req` |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. No test has been run.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
