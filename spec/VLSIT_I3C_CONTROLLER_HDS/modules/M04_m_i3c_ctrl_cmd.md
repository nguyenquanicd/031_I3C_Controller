---
module: "m_i3c_ctrl_cmd"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.2"
---

# M04. m_i3c_ctrl_cmd module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_ctrl_cmd.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_ctrl_cmd` |
| Parent and instance names | m_i3c_top / u_ctrl_cmd |
| Purpose | Runs HCI commands as frames on the bus, serves requests of targets, and writes responses. |
| TOP requirements implemented | REQ-FUNC-001, REQ-FUNC-002, REQ-FUNC-003, REQ-FUNC-011 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | SDR, command codes and address assignment | I3C bus | REQ-FUNC-001 |
| MF-02 | Serving of IBI, Hot-Join and role requests | I3C bus | REQ-FUNC-002 |
| MF-03 | I2C frames with 7-bit and 10-bit address | Always | REQ-FUNC-003 |
| MF-04 | Clock stall with limit | Always | REQ-FUNC-011 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Run a command | Command at the queue head | Frame on the bus and one response | At most 20 to START | REQ-FUNC-001 |
| MFN-02 | Refuse a command | Descriptor not supported | Response 0xA and halt | 3 | REQ-FUNC-001 |
| MFN-03 | Serve a request | Target won the header | IBI queue entry | One frame | REQ-FUNC-002 |
| MFN-04 | Stall | Queue empty or full in the ninth bit | SCL stays low | Up to the limit | REQ-FUNC-011 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Descriptor decoder | function | Splits the two command words, checks type, mode, length and version, and keeps the fields during the transfer. | Command fields (64), legal flag | `w_load` (Command engine); port group CMDI; port group BTI | `w_cmd_legal`, `w_cmd_type` (Command engine); port group CMDI; port group BTI |
| Command engine | function | State machine that runs one command or one request at a time (section 7). | State (3), command hold flag | `w_cmd_legal`, `w_cmd_type` (Descriptor decoder); `w_seq_done`, `w_hdr_lost` (Transfer sequencer); port group CFG | `w_load` (Descriptor decoder); `w_resp_push`, `w_resp_clr` (Response builder); `w_seq_start` (Transfer sequencer) |
| Response builder | function | Keeps the first error and the moved length and writes the response word. | Error (4), length (16) | `w_resp_push`, `w_resp_clr` (Command engine); `w_byte_count`, `w_data_err` (Byte data path) | port group RESPO |
| Request server | function | Compares a received address with 7'h02 and the device table and decides on acknowledge, payload and DISEC. It writes the data words of a segment and then its status word, and closes a segment at the end of the payload, at `i_cfg_ibi_seg` words, or when the queue has no space for data (DEC-029). | Address (7), decision flags, payload count (3) | `w_addr_byte` (Transfer sequencer); port group ROLE | `w_srv_ack`, `w_srv_payload` (Transfer sequencer); port group IBIO; port group ROLE |
| Transfer sequencer | function | State machine that splits a transfer into bus operations (section 7). | State (4), bit count (4), byte count (16) | `w_seq_start` (Command engine); `w_srv_ack`, `w_srv_payload` (Request server); `w_stall`, `w_stall_end` (Byte data path); port group BITRQ | `w_seq_done`, `w_hdr_lost` (Command engine); `w_addr_byte` (Request server); `w_shift`, `w_load_byte`, `w_stall_run` (Byte data path); port group BITRQ |
| Byte data path | function | Shifts bytes, makes and checks parity, packs bytes into words and runs the stall timer. | Shift register (8), word (32), stall timer (14) | `w_shift`, `w_load_byte`, `w_stall_run` (Transfer sequencer); port group DATA; port group CHDR | `w_stall`, `w_stall_end` (Transfer sequencer); `w_byte_count`, `w_data_err` (Response builder); port group DATA; port group CHDR |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_ctrl_cmd](figures/m_i3c_ctrl_cmd_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_ctrl_cmd_block_diagram.drawio",
  "table_suffix": "M_I3C_CTRL_CMD",
  "layout": {
    "gap_h": 170,
    "gap_v": 190,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_ctrl_cmd",
      "(m_i3c_ctrl_cmd)"
    ],
    "block_label": [
      "u_ctrl_cmd",
      "(m_i3c_ctrl_cmd)"
    ],
    "block_row": [
      "m_i3c_ctrl_cmd",
      "Runs HCI commands as frames on the bus, serves requests of targets, and writes responses.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_ctrl_cmd frame",
    "Runs HCI commands as frames on the bus, serves requests of targets, and writes responses.",
    "Section 1"
  ],
  "frame_interfaces": [
    "CMDI",
    "BTI",
    "CFG",
    "RESPO",
    "IBIO",
    "ROLE",
    "BITRQ",
    "DATA",
    "CHDR"
  ],
  "blocks": [
    {
      "key": "dec",
      "label": [
        "Descriptor decoder",
        "(function)"
      ],
      "width": 260,
      "row": 0,
      "col": 0,
      "row_name": "Descriptor decoder (function)",
      "function": "Splits the two command words, checks type, mode, length and version, and keeps the fields during the transfer.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "cmd",
      "label": [
        "Command engine",
        "(function)"
      ],
      "width": 200,
      "row": 0,
      "col": 1,
      "row_name": "Command engine (function)",
      "function": "State machine that runs one command or one request at a time (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rsp",
      "label": [
        "Response builder",
        "(function)"
      ],
      "width": 240,
      "row": 0,
      "col": 2,
      "row_name": "Response builder (function)",
      "function": "Keeps the first error and the moved length and writes the response word.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "srv",
      "label": [
        "Request server",
        "(function)"
      ],
      "width": 200,
      "row": 1,
      "col": 0,
      "row_name": "Request server (function)",
      "function": "Compares a received address with 7'h02 and the device table and decides on acknowledge, payload and DISEC.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "seq",
      "label": [
        "Transfer sequencer",
        "(function)"
      ],
      "width": 260,
      "row": 1,
      "col": 1,
      "row_name": "Transfer sequencer (function)",
      "function": "State machine that splits a transfer into bus operations (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "dat",
      "label": [
        "Byte data path",
        "(function)"
      ],
      "width": 200,
      "row": 1,
      "col": 2,
      "row_name": "Byte data path (function)",
      "function": "Shifts bytes, makes and checks parity, packs bytes into words and runs the stall timer.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "DEC",
      "src": "dec",
      "src_side": "R",
      "dst": "cmd",
      "dst_side": "L"
    },
    {
      "id": "RSP",
      "src": "cmd",
      "src_side": "R",
      "dst": "rsp",
      "dst_side": "L"
    },
    {
      "id": "RUN",
      "src": "cmd",
      "src_side": "B",
      "dst": "seq",
      "dst_side": "T"
    },
    {
      "id": "SRV",
      "src": "srv",
      "src_side": "R",
      "dst": "seq",
      "dst_side": "L"
    },
    {
      "id": "BYT",
      "src": "seq",
      "src_side": "R",
      "dst": "dat",
      "dst_side": "L"
    },
    {
      "id": "LEN",
      "src": "dat",
      "src_side": "T",
      "dst": "rsp",
      "dst_side": "B"
    }
  ],
  "externals": [
    {
      "id": "CMDI",
      "block": "dec",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CMDI",
        "commands"
      ]
    },
    {
      "id": "BTI",
      "block": "dec",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "BTI",
        "HDR-BT start"
      ]
    },
    {
      "id": "CFG",
      "block": "cmd",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFG",
        "Settings"
      ]
    },
    {
      "id": "RESPO",
      "block": "rsp",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "RESPO",
        "Responses"
      ]
    },
    {
      "id": "IBIO",
      "block": "srv",
      "side": "L",
      "dir": "out",
      "pos": 0,
      "text": [
        "IBIO",
        "IBI queue"
      ]
    },
    {
      "id": "ROLE",
      "block": "srv",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "ROLE",
        "Role change"
      ]
    },
    {
      "id": "BITRQ",
      "block": "seq",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "BITRQ",
        "Bit requests"
      ]
    },
    {
      "id": "DATA",
      "block": "dat",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "DATA",
        "Data queues"
      ]
    },
    {
      "id": "CHDR",
      "block": "dat",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "CHDR",
        "HDR stream"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "DEC",
      "name": "Decoded command",
      "category": "Internal",
      "active": "Descriptor decoder starts",
      "signals": "Descriptor decoder -> Command engine: w_cmd_legal, w_cmd_type; Command engine -> Descriptor decoder: w_load"
    },
    {
      "id": "RSP",
      "name": "Response request",
      "category": "Internal",
      "active": "Command engine starts",
      "signals": "Command engine -> Response builder: w_resp_push, w_resp_clr"
    },
    {
      "id": "RUN",
      "name": "Transfer control",
      "category": "Internal",
      "active": "Command engine starts",
      "signals": "Command engine -> Transfer sequencer: w_seq_start; Transfer sequencer -> Command engine: w_seq_done, w_hdr_lost"
    },
    {
      "id": "SRV",
      "name": "Request decision",
      "category": "Internal",
      "active": "Request server starts",
      "signals": "Request server -> Transfer sequencer: w_srv_ack, w_srv_payload; Transfer sequencer -> Request server: w_addr_byte"
    },
    {
      "id": "BYT",
      "name": "Byte control",
      "category": "Internal",
      "active": "Transfer sequencer starts",
      "signals": "Transfer sequencer -> Byte data path: w_shift, w_load_byte, w_stall_run; Byte data path -> Transfer sequencer: w_stall, w_stall_end"
    },
    {
      "id": "LEN",
      "name": "Transfer result",
      "category": "Internal",
      "active": "Byte data path starts",
      "signals": "Byte data path -> Response builder: w_byte_count, w_data_err"
    },
    {
      "id": "CMDI",
      "name": "Commands and device entry",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cmd_valid, i_cmd_data, i_dev_entry; out: o_cmd_ready, o_dev_idx, o_dev_addr"
    },
    {
      "id": "BTI",
      "name": "HDR-BT start",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_bt_start, i_bt_cmd; out: o_bt_result"
    },
    {
      "id": "CFG",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_cmd"
    },
    {
      "id": "RESPO",
      "name": "Responses",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_resp_valid, o_resp_data"
    },
    {
      "id": "IBIO",
      "name": "IBI queue",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_ibi_valid, o_ibi_data"
    },
    {
      "id": "ROLE",
      "name": "Role change",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_role_take_req; out: o_role_give_req, o_role_active"
    },
    {
      "id": "BITRQ",
      "name": "Bit requests",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_bit_ready, i_bit_done, i_bit_rdata, i_bit_arb_lost, i_bus_state, i_role_state; out: o_bit_valid, o_bit_op, o_bit_data, o_bit_mode, o_bit_timing, o_role_op"
    },
    {
      "id": "DATA",
      "name": "Data queues",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tx_valid, i_tx_data, i_rx_ready; out: o_tx_ready, o_rx_valid, o_rx_data"
    },
    {
      "id": "CHDR",
      "name": "HDR stream",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_hdr_tx_ready, i_hdr_rx_valid, i_hdr_rx_data, i_hdr_done, i_hdr_err; out: o_hdr_start, o_hdr_mode, o_hdr_cmd, o_hdr_len, o_hdr_tx_valid, o_hdr_tx_data, o_hdr_rx_ready"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_ctrl_cmd. Source: `figures/m_i3c_ctrl_cmd_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_cmd_valid` | input | 1 | level | CLK-CORE | 0 | A command is at the head of the queue | u_host `o_cmd_valid` |
| `i_cmd_data` | input | 64 | data, valid with cmd_valid | CLK-CORE | 0 | Command descriptor, two words | u_host `o_cmd_data` |
| `i_tx_valid` | input | 1 | level | CLK-CORE | 0 | A transmit word is available | u_host `o_tx_valid` |
| `i_tx_data` | input | 32 | data, valid with tx_valid | CLK-CORE | 0 | Transmit word | u_host `o_tx_data` |
| `i_rx_ready` | input | 1 | level | CLK-CORE | 1 | The receive queue has space | u_host `o_rx_ready` |
| `i_dev_entry` | input | 32 + 6 | data, valid 2 cycles after dev_idx or dev_addr | CLK-CORE | 0 | Table entry, found flag and index | u_host `o_dev_entry` |
| `i_bt_start` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Starts an HDR-BT transfer | u_host `o_bt_start` |
| `i_bt_cmd` | input | 64 | data, stable while the transfer runs | CLK-CORE | 0 | Address, header bytes, length and options | u_host `o_bt_cmd` |
| `o_cmd_ready` | output | 1 | level | CLK-CORE | 0 | Takes the command | u_host `i_cmd_ready` |
| `o_tx_ready` | output | 1 | level | CLK-CORE | 0 | Takes the transmit word | u_host `i_tx_ready` |
| `o_rx_valid` | output | 1 | level | CLK-CORE | 0 | A received word is offered | u_host `i_rx_valid` |
| `o_rx_data` | output | 32 | data, valid with rx_valid | CLK-CORE | 0 | Received word | u_host `i_rx_data` |
| `o_resp_valid` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | Writes one response | u_host `i_resp_valid` |
| `o_resp_data` | output | 32 | data, valid with resp_valid | CLK-CORE | 0 | Response word | u_host `i_resp_data` |
| `o_ibi_valid` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | Writes one word of the in-band interrupt queue | u_host `i_ibi_valid` |
| `o_ibi_data` | output | 32 | data, valid with ibi_valid | CLK-CORE | 0 | Status or payload word | u_host `i_ibi_data` |
| `o_dev_idx` | output | 5 | level | CLK-CORE | 0 | Entry of the device table that is needed | u_host `i_dev_idx` |
| `o_dev_addr` | output | 7 | data, valid during the ninth bit | CLK-CORE | 0 | Address of a target request, to be searched in the table | u_host `i_dev_addr` |
| `o_bt_result` | output | 21 | data, valid with its done bit | CLK-CORE | 0 | Done pulse, error code and moved length | u_host `i_bt_result` |
| `o_bit_valid` | output | 1 | level | CLK-CORE | 0 | A bit operation is requested | u_ctrl_bit `i_bit_valid` |
| `o_bit_op` | output | 3 | data, valid with bit_valid | CLK-CORE | 0 | START, bit, STOP, pattern or release | u_ctrl_bit `i_bit_op` |
| `o_bit_data` | output | 2 | data, valid with bit_valid | CLK-CORE | 0 | Value and drive of SDA | u_ctrl_bit `i_bit_data` |
| `o_bit_mode` | output | 2 | data, valid with bit_valid | CLK-CORE | 0 | Open drain, push-pull or receive | u_ctrl_bit `i_bit_mode` |
| `o_bit_timing` | output | 4 | data, valid with bit_valid | CLK-CORE | 0 | Selects the timing register set | u_ctrl_bit `i_bit_timing` |
| `o_role_op` | output | 2 | pulse, 1 cycle each | CLK-CORE | 0 | Take or give the controller role | u_ctrl_bit `i_role_op` |
| `i_bit_ready` | input | 1 | level | CLK-CORE | 0 | The operation is accepted | u_ctrl_bit `o_bit_ready` |
| `i_bit_done` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | The operation has ended | u_ctrl_bit `o_bit_done` |
| `i_bit_rdata` | input | 1 | data, valid with bit_done | CLK-CORE | 0 | SDA sampled while SCL was high | u_ctrl_bit `o_bit_rdata` |
| `i_bit_arb_lost` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | SDA was 0 while 1 was sent | u_ctrl_bit `o_bit_arb_lost` |
| `i_bus_state` | input | 4 | level | CLK-CORE | 0 | Bus free, START seen, target request, stretch time-out | u_ctrl_bit `o_bus_state` |
| `i_role_state` | input | 3 | level | CLK-CORE | 0 | State of the role machine | u_ctrl_bit `o_role_state` |
| `o_hdr_start` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | Enters HDR framing after the enter command | u_ctrl_hdr `i_hdr_start` |
| `o_hdr_mode` | output | 1 | static during a transfer | CLK-CORE | 0 | 0 = HDR-DDR, 1 = HDR-BT | u_ctrl_hdr `i_hdr_mode` |
| `o_hdr_cmd` | output | 40 | data, stable during a transfer | CLK-CORE | 0 | Address, direction and command bytes | u_ctrl_hdr `i_hdr_cmd` |
| `o_hdr_len` | output | 16 | data, stable during a transfer | CLK-CORE | 0 | Length in bytes | u_ctrl_hdr `i_hdr_len` |
| `o_hdr_tx_valid` | output | 1 | level | CLK-CORE | 0 | A byte to send is available | u_ctrl_hdr `i_hdr_tx_valid` |
| `o_hdr_tx_data` | output | 8 | data, valid with hdr_tx_valid | CLK-CORE | 0 | Byte to send | u_ctrl_hdr `i_hdr_tx_data` |
| `o_hdr_rx_ready` | output | 1 | level | CLK-CORE | 0 | A received byte can be taken | u_ctrl_hdr `i_hdr_rx_ready` |
| `i_hdr_tx_ready` | input | 1 | level | CLK-CORE | 0 | Takes the byte | u_ctrl_hdr `o_hdr_tx_ready` |
| `i_hdr_rx_valid` | input | 1 | level | CLK-CORE | 0 | A received byte is offered | u_ctrl_hdr `o_hdr_rx_valid` |
| `i_hdr_rx_data` | input | 8 | data, valid with hdr_rx_valid | CLK-CORE | 0 | Received byte | u_ctrl_hdr `o_hdr_rx_data` |
| `i_hdr_done` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | The exit pattern has been sent | u_ctrl_hdr `o_hdr_done` |
| `i_hdr_err` | input | 4 | data, valid with hdr_done | CLK-CORE | 0 | Error code of section 12 | u_ctrl_hdr `o_hdr_err` |
| `i_role_take_req` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | The standby device accepted the role | u_tgt_core `o_role_take_req` |
| `o_role_give_req` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | The role was given to another device | u_tgt_core `i_role_give_req` |
| `o_role_active` | output | 1 | level | CLK-CORE | 0 | This IP is the active controller | u_tgt_core `i_role_active` |
| `i_cfg_cmd` | input | Fields | static | CLK-CORE | Workbook | Bus enable, abort, resume, stall limit, reject settings, version | u_csr |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| CMDI, Commands and device entry | `i_cmd_valid`, `i_cmd_data`, `o_cmd_ready`, `o_dev_idx`, `o_dev_addr`, `i_dev_entry` | Peer | Valid and ready; the device entry follows after 2 cycles |
| BTI, HDR-BT start | `i_bt_start`, `i_bt_cmd`, `o_bt_result` | Peer | Start pulse, then one result |
| CFG, Settings | `i_cfg_cmd` | Peer | Quasi-static |
| RESPO, Responses | `o_resp_valid`, `o_resp_data` | This module | One-cycle write; the space is checked first |
| IBIO, IBI queue | `o_ibi_valid`, `o_ibi_data` | This module | One-cycle write |
| ROLE, Role change | `i_role_take_req`, `o_role_give_req`, `o_role_active` | Peer | One-cycle requests |
| BITRQ, Bit requests | `o_bit_valid`, `o_bit_op`, `o_bit_data`, `o_bit_mode`, `o_bit_timing`, `o_role_op`, `i_bit_ready`, `i_bit_done`, `i_bit_rdata`, `i_bit_arb_lost`, `i_bus_state`, `i_role_state` | This module | Valid and ready. A missing valid in an allowed bit stalls SCL |
| DATA, Data queues | `i_tx_valid`, `i_tx_data`, `o_tx_ready`, `o_rx_valid`, `o_rx_data`, `i_rx_ready` | This module | Valid and ready |
| CHDR, HDR stream | `o_hdr_start`, `o_hdr_mode`, `o_hdr_cmd`, `o_hdr_len`, `o_hdr_tx_valid`, `o_hdr_tx_data`, `i_hdr_tx_ready`, `i_hdr_rx_valid`, `i_hdr_rx_data`, `o_hdr_rx_ready`, `i_hdr_done`, `i_hdr_err` | This module | Start pulse, bytes with valid and ready, one done pulse |

### 5.3 As-built ports

In 5.1 the rows `i_cfg_cmd` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_soft_rst` | input | 1 bit | Clock and reset | u_host `o_soft_rst`, u_ctrl_bit `i_soft_rst`, u_ctrl_hdr `i_soft_rst` |
| `o_dev_search` | output | 1 bit | Command queue, device table and address assignment result | u_host `i_dev_search` |
| `o_daa_valid` | output | 1 bit | Command queue, device table and address assignment result | u_host `i_daa_valid` |
| `o_daa_data` | output | [71:0] | Command queue, device table and address assignment result | u_host `i_daa_data` |
| `i_tx_level` | input | [8:0] | Data queues | u_host `o_tx_level` |
| `i_tx_start_lvl` | input | [8:0] | Data queues | u_host `o_tx_start_lvl` |
| `i_rx_free` | input | [8:0] | Data queues | u_host `o_rx_free` |
| `i_rx_start_lvl` | input | [8:0] | Data queues | u_host `o_rx_start_lvl` |
| `i_resp_full` | input | 1 bit | Response queue and in-band interrupt queue (bit 32 marks a status word) | u_host `o_resp_full` |
| `i_ibi_full` | input | 1 bit | Response queue and in-band interrupt queue (bit 32 marks a status word) | u_host `o_ibi_full` |
| `i_ibi_dat_full` | input | 1 bit | Response queue and in-band interrupt queue (bit 32 marks a status word) | u_host `o_ibi_dat_full` |
| `i_ibi_clr` | input | 1 bit | Response queue and in-band interrupt queue (bit 32 marks a status word) | u_csr `o_i3c_hc_rst_ibi`, u_host `i_cfg_hc_rst` |
| `i_bus_en` | input | 1 bit | Control, busy flag and events | u_host `o_bus_en`, u_ctrl_bit `i_cfg_bus_en` |
| `i_ver_eff` | input | [1:0] | Control, busy flag and events | u_csr `i_i3c_config_ver_eff`, u_host `o_ver_eff`, u_tgt_ccc `i_cfg_ver_eff` |
| `o_ctrl_busy` | output | 1 bit | Control, busy flag and events | u_host `i_ctrl_busy` |
| `o_cmd_event` | output | [7:0] | Control, busy flag and events | u_host `i_cmd_event` |
| `o_sc_event` | output | [12:0] | Control, busy flag and events | u_host `i_sc_event_ctrl` |
| `i_role_ce3` | input | 1 bit | Bit engine | u_ctrl_bit `o_role_ce3` |
| `i_tick` | input | 1 bit | Bit engine | u_ctrl_bit `o_tick` |
| `o_hdr_leave` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_leave` |
| `o_hdr_keep` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_keep` |
| `o_hdr_crc32` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_crc32` |
| `o_hdr_dly_off` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_dly_off` |
| `o_hdr_old_frm` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_old_frm` |
| `o_hdr_end_cfg` | output | [2:0] | HDR engine | u_ctrl_hdr `i_hdr_end_cfg` |
| `o_hdr_abort` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_abort` |
| `o_hdr_blk_ok` | output | 1 bit | HDR engine | u_ctrl_hdr `i_hdr_blk_ok` |
| `i_hdr_stall` | input | 1 bit | HDR engine | u_ctrl_hdr `o_hdr_stall` |
| `i_hdr_kept` | input | 1 bit | HDR engine | u_ctrl_hdr `o_hdr_kept` |
| `i_hdr_cnt` | input | [15:0] | HDR engine | u_ctrl_hdr `o_hdr_cnt` |
| `i_cfg_run` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_pio_ctrl_run` |
| `i_cfg_hc_abort` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_abort` |
| `i_cfg_pio_abort` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_pio_ctrl_abort` |
| `i_cfg_halt_to` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_halt_to` |
| `i_cfg_hj_nack` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_hj_nack` |
| `i_cfg_iba_inc` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_iba_inc` |
| `i_cfg_halted` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_resume` |
| `o_we_halted` | output | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `i_hw_we_i3c_hc_ctrl_resume` |
| `i_cfg_ntf` | input | [2:0] | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_ibi_ntf_ibi_rej`, u_csr `o_i3c_ibi_ntf_crr_rej`, u_csr `o_i3c_ibi_ntf_hj_rej` |
| `i_cfg_bus_type` | input | [1:0] | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_config_bus_type`, u_ctrl_bit `i_cfg_bus_type`, u_pad `i_cfg_bus_type` |
| `i_cfg_i2c_dev` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_hc_ctrl_i2c_dev` |
| `i_cfg_ibi_seg` | input | [7:0] | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_que_thr_ibi_seg` |
| `i_cfg_stall_limit` | input | [13:0] | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_tm_stall_limit` |
| `i_cfg_acr_op` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_sc_ctrl_acr_op`, u_tgt_core `i_cfg_sc_acr_op` |
| `i_cfg_prime` | input | 1 bit | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | u_csr `o_i3c_sc_ctrl_prime` |
| `i_sfty_stop` | input | 1 bit | Safety: 1 = take no new command and no new HDR-BT request | u_sfty_mon `o_sfty_stop` |
| `o_sts_tid` | output | [3:0] | Debug status | u_csr `i_i3c_dbg_state_tid` |
| `o_sts_state` | output | [5:0] | Debug status | u_csr `i_i3c_dbg_state_state` |
| `o_sts_xfer` | output | [5:0] | Debug status | u_csr `i_i3c_dbg_state_xfer` |
| `o_sts_ce2` | output | [7:0] | Debug status | u_csr `i_i3c_dbg_err_ce2` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_CTRL` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |
| `PARA_DEV_NUM` | 16 | 4, 8, 16, 32 | Table size |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Command engine

Takes one HCI command, runs it on the bus and writes the response. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_CMD_IDLE | Waits for a command or a target request | None | LOAD: `w_cmd_run && !w_cmd_empty && w_role_active && !w_tgt_req`<br>SERVE: `w_tgt_req && w_role_active` |
| ENUM_ST_CMD_LOAD | Reads the two command words and the device table entry | Pops the command queue | WAIT: `w_cmd_legal`<br>RESP: `!w_cmd_legal` |
| ENUM_ST_CMD_WAIT | Waits until the data queues reach the start levels | None | RUN: `w_start_level_ok && !w_abort`<br>RESP: `w_abort` |
| ENUM_ST_CMD_RUN | The transfer engine runs the command | `w_seq_start`, then queue traffic | RESP: `w_seq_done && !w_hdr_lost`<br>SERVE: `w_seq_done && w_hdr_lost` |
| ENUM_ST_CMD_SERVE | Serves the IBI, Hot-Join or role request | Pushes the IBI queue | WAIT: `w_srv_done && reg_cmd_hold`<br>IDLE: `w_srv_done && !reg_cmd_hold` |
| ENUM_ST_CMD_RESP | Writes one response word when the queue has space | Pushes the response queue | IDLE: `!w_resp_full && reg_resp_err == 4'h0`<br>HALT: `!w_resp_full && reg_resp_err != 4'h0` |
| ENUM_ST_CMD_HALT | Stops the command queue until software resumes | `i3c_hc_ctrl.resume` reads 1 | IDLE: `w_resume` |

![FSM state diagram: Command engine](figures/i3c_fsm_cmd.svg)

```json
{
  "page_name": "FSM_CMD",
  "out_name": "i3c_fsm_cmd.drawio",
  "function": "Command engine",
  "initial": "ENUM_ST_CMD_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_CMD_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_LOAD",
      "conditional_exit": false,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_WAIT",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_RUN",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_SERVE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_RESP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_CMD_HALT",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_RUN",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_HALT",
      "dst": "ENUM_ST_CMD_HALT",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_LOAD",
      "label": "command ready",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_IDLE",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "target request",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_LOAD",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "legal command",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_LOAD",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "not supported",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_RUN",
      "label": "data ready",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_WAIT",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "abort",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_RESP",
      "label": "transfer ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RUN",
      "dst": "ENUM_ST_CMD_SERVE",
      "label": "header lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_WAIT",
      "label": "repeat command",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_SERVE",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "request served",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "no error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_RESP",
      "dst": "ENUM_ST_CMD_HALT",
      "label": "error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_CMD_HALT",
      "dst": "ENUM_ST_CMD_IDLE",
      "label": "resume",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "command ready",
      "expression": "w_cmd_run && !w_cmd_empty && w_role_active && !w_tgt_req"
    },
    {
      "label": "target request",
      "expression": "w_tgt_req && w_role_active"
    },
    {
      "label": "legal command",
      "expression": "w_cmd_legal"
    },
    {
      "label": "not supported",
      "expression": "!w_cmd_legal"
    },
    {
      "label": "data ready",
      "expression": "w_start_level_ok && !w_abort"
    },
    {
      "label": "abort",
      "expression": "w_abort"
    },
    {
      "label": "transfer ended",
      "expression": "w_seq_done && !w_hdr_lost"
    },
    {
      "label": "header lost",
      "expression": "w_seq_done && w_hdr_lost"
    },
    {
      "label": "repeat command",
      "expression": "w_srv_done && reg_cmd_hold"
    },
    {
      "label": "request served",
      "expression": "w_srv_done && !reg_cmd_hold"
    },
    {
      "label": "no error",
      "expression": "!w_resp_full && reg_resp_err == 4'h0"
    },
    {
      "label": "error",
      "expression": "!w_resp_full && reg_resp_err != 4'h0"
    },
    {
      "label": "resume",
      "expression": "w_resume"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_CMD_IDLE": [
        300,
        630
      ],
      "ENUM_ST_CMD_LOAD": [
        760,
        630
      ],
      "ENUM_ST_CMD_WAIT": [
        1220,
        630
      ],
      "ENUM_ST_CMD_RUN": [
        1864,
        300
      ],
      "ENUM_ST_CMD_SERVE": [
        852,
        300
      ],
      "ENUM_ST_CMD_RESP": [
        1266,
        993
      ],
      "ENUM_ST_CMD_HALT": [
        300,
        960
      ]
    }
  }
}
```

*Figure 7-1. FSM state diagram: Command engine. Source: `figures/i3c_fsm_cmd.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

### 7.2 Transfer sequencer

Splits one transfer into START, bytes, ninth bits and STOP for the bit engine. Clock CLK-CORE. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_SEQ_IDLE | Waits for the command engine | None | START: `w_seq_start` |
| ENUM_ST_SEQ_START | Requests START or repeated START | `w_bit_req` = START | ADDR: `w_bit_done` |
| ENUM_ST_SEQ_ADDR | Sends the address and the direction bit | `w_bit_req` = bit | ACK: `w_byte_done && !w_arb_lost`<br>STOP: `w_arb_lost` |
| ENUM_ST_SEQ_ACK | Samples the acknowledge and takes SDA over for a write | Pull-up on | DATA: `w_bit_done && w_ack && w_has_data`<br>DAA: `w_bit_done && w_ack && w_is_daa`<br>START: `w_bit_done && w_ack && w_next_hdr`<br>STOP: `w_bit_done && (!w_ack \|\| w_no_data)` |
| ENUM_ST_SEQ_DATA | Moves eight data bits | Queue pop or push | NINTH: `w_byte_done` |
| ENUM_ST_SEQ_NINTH | Moves the parity, end-of-data or I2C acknowledge bit; stalls SCL when a queue is not ready | Stall timer runs | DATA: `w_bit_done && !w_last_byte`<br>START: `w_bit_done && w_last_byte && w_next_hdr`<br>HDR: `w_bit_done && w_last_byte && w_is_enthdr`<br>STOP: `w_bit_done && w_last_byte && !w_next_hdr && !w_is_enthdr` |
| ENUM_ST_SEQ_DAA | Reads 64 arbitrated bits, then sends the new address | Writes the result table | START: `w_daa_done` |
| ENUM_ST_SEQ_HDR | Waits for the HDR engine | `w_hdr_start` | STOP: `w_hdr_done` |
| ENUM_ST_SEQ_STOP | Requests STOP | `w_bit_req` = STOP | IDLE: `w_bus_free` |

![FSM state diagram: Transfer sequencer](figures/i3c_fsm_seq.svg)

```json
{
  "page_name": "FSM_SEQ",
  "out_name": "i3c_fsm_seq.drawio",
  "function": "Transfer sequencer",
  "initial": "ENUM_ST_SEQ_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_SEQ_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_START",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_ADDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_ACK",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_NINTH",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_DAA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_HDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_SEQ_STOP",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_SEQ_IDLE",
      "dst": "ENUM_ST_SEQ_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_START",
      "dst": "ENUM_ST_SEQ_START",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_ADDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_ACK",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_DATA",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_NINTH",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_DAA",
      "dst": "ENUM_ST_SEQ_DAA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_HDR",
      "dst": "ENUM_ST_SEQ_HDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_STOP",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_IDLE",
      "dst": "ENUM_ST_SEQ_START",
      "label": "run",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_START",
      "dst": "ENUM_ST_SEQ_ADDR",
      "label": "START sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_ACK",
      "label": "address sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ADDR",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "arbitration lost",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "data phase",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_DAA",
      "label": "assign address",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_START",
      "label": "next header",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_ACK",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "refused or empty",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_DATA",
      "dst": "ENUM_ST_SEQ_NINTH",
      "label": "byte moved",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_DATA",
      "label": "more bytes",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_START",
      "label": "repeated START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_HDR",
      "label": "enter HDR",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_NINTH",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "last byte",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_DAA",
      "dst": "ENUM_ST_SEQ_START",
      "label": "device done",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_HDR",
      "dst": "ENUM_ST_SEQ_STOP",
      "label": "HDR exit sent",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_SEQ_STOP",
      "dst": "ENUM_ST_SEQ_IDLE",
      "label": "bus free",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "run",
      "expression": "w_seq_start"
    },
    {
      "label": "START sent",
      "expression": "w_bit_done"
    },
    {
      "label": "address sent",
      "expression": "w_byte_done && !w_arb_lost"
    },
    {
      "label": "arbitration lost",
      "expression": "w_arb_lost"
    },
    {
      "label": "data phase",
      "expression": "w_bit_done && w_ack && w_has_data"
    },
    {
      "label": "assign address",
      "expression": "w_bit_done && w_ack && w_is_daa"
    },
    {
      "label": "next header",
      "expression": "w_bit_done && w_ack && w_next_hdr"
    },
    {
      "label": "refused or empty",
      "expression": "w_bit_done && (!w_ack || w_no_data)"
    },
    {
      "label": "byte moved",
      "expression": "w_byte_done"
    },
    {
      "label": "more bytes",
      "expression": "w_bit_done && !w_last_byte"
    },
    {
      "label": "repeated START",
      "expression": "w_bit_done && w_last_byte && w_next_hdr"
    },
    {
      "label": "enter HDR",
      "expression": "w_bit_done && w_last_byte && w_is_enthdr"
    },
    {
      "label": "last byte",
      "expression": "w_bit_done && w_last_byte && !w_next_hdr && !w_is_enthdr, or stall limit"
    },
    {
      "label": "device done",
      "expression": "w_daa_done"
    },
    {
      "label": "HDR exit sent",
      "expression": "w_hdr_done"
    },
    {
      "label": "bus free",
      "expression": "w_bus_free"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_SEQ_IDLE": [
        300,
        1125
      ],
      "ENUM_ST_SEQ_START": [
        760,
        300
      ],
      "ENUM_ST_SEQ_NINTH": [
        2554,
        300
      ],
      "ENUM_ST_SEQ_DAA": [
        1358,
        498
      ],
      "ENUM_ST_SEQ_ADDR": [
        714,
        762
      ],
      "ENUM_ST_SEQ_ACK": [
        1174,
        762
      ],
      "ENUM_ST_SEQ_DATA": [
        1864,
        646
      ],
      "ENUM_ST_SEQ_STOP": [
        2094,
        1323
      ],
      "ENUM_ST_SEQ_HDR": [
        2692,
        993
      ]
    }
  }
}
```

*Figure 7-2. FSM state diagram: Transfer sequencer. Source: `figures/i3c_fsm_seq.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: command from the queue to the START request | i_clk_core, i_cmd_valid, o_cmd_ready, o_dev_idx, i_dev_entry, command engine, sequencer, o_bit_valid, o_bit_op | [MWF-01](figures/i3c_ctrl_cmd_wf_start.svg) |
| MWF-02 | MFN-02 | error: 0xA: command that is not supported, then resume | i_clk_core, i_cmd_valid, o_cmd_ready, command engine, sequencer, o_resp_valid, error code, resume, o_bit_valid | [MWF-02](figures/i3c_ctrl_cmd_wf_refuse.svg) |
| WF-005 | MFN-01 | TOP section 10.3: SDR write: open-drain header, push-pull data | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-005](../figures/i3c_wf_sdr_write.svg) |
| WF-006 | MFN-01 | TOP section 10.3: SDR read: the target drives data and ends with T = 0 | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-006](../figures/i3c_wf_sdr_read.svg) |
| WF-008 | MFN-01 | TOP section 10.3: ENTDAA, one target takes an address, then no target is left | frame, SDA driver, SDA mode, sequencer state, result table write, i3c_t_addr.da_vld, i3c_t_irq_raw.addr | [WF-008](../figures/i3c_wf_entdaa.svg) |
| WF-009 | MFN-03 | TOP section 10.3: in-band interrupt with a mandatory byte | phase, SCL, SDA, SDA driver, SCL driven low, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt), request state | [WF-009](../figures/i3c_wf_ibi_mdb.svg) |
| WF-010 | MFN-03 | TOP section 10.3: in-band interrupt refused, then disabled with DISEC | frame, SDA driver, command engine state, IBI queue push, request state, i3c_t_req_sts.result, i3c_t_sts.ibi_on | [WF-010](../figures/i3c_wf_ibi_nack.svg) |
| WF-018 | MFN-04 | TOP section 10.3: the transmit queue is empty in the middle of a write | phase, SCL, SDA, transmit words, sequencer state, stall timer runs, transmit queue push, response error | [WF-018](../figures/i3c_wf_tx_underrun.svg) |
| WF-019 | MFN-04 | TOP section 10.3: the receive queue is full during a read | phase, SCL, SDA, SDA driver, receive queue full, sequencer state, stall timer runs, receive queue pop, receive queue push | [WF-019](../figures/i3c_wf_rx_full.svg) |
| WF-021 | MFN-03 | TOP section 10.3: a target wins the header of a queued command | frame, SDA driver, command engine state, header lost, IBI queue push, response push, request state | [WF-021](../figures/i3c_wf_ibi_collision.svg) |

![MWF-01: command from the queue to the START request](figures/i3c_ctrl_cmd_wf_start.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p.........|..."
   }
  ],
  [
   "Queue",
   {
    "name": "i_cmd_valid",
    "wave": "010.......|..."
   },
   {
    "name": "o_cmd_ready",
    "wave": "010.......|..."
   }
  ],
  [
   "Table",
   {
    "name": "o_dev_idx",
    "wave": "x.=.......|...",
    "data": [
     "2"
    ]
   },
   {
    "name": "i_dev_entry",
    "wave": "x...=.....|...",
    "data": [
     "entry 2"
    ]
   }
  ],
  [
   "State",
   {
    "name": "command engine",
    "wave": "=.=..==...|...",
    "data": [
     "IDLE",
     "LOAD",
     "WAIT",
     "RUN"
    ]
   },
   {
    "name": "sequencer",
    "wave": "=......=..|.=.",
    "data": [
     "IDLE",
     "START",
     "ADDR"
    ]
   }
  ],
  [
   "Bit engine",
   {
    "name": "o_bit_valid",
    "wave": "0......1.0|.1."
   },
   {
    "name": "o_bit_op",
    "wave": "x......=.x|.=.",
    "data": [
     "START",
     "BIT"
    ]
   },
   {
    "name": "i_bit_ready",
    "wave": "0.......10|..."
   },
   {
    "name": "i_bit_done",
    "wave": "0.........|10."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: command from the queue to the START request"
 },
 "foot": {
  "text": "One cell is one clock cycle. The bus is free."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: command that is not supported, then resume](figures/i3c_ctrl_cmd_wf_refuse.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p.........."
   }
  ],
  [
   "Queue",
   {
    "name": "i_cmd_valid",
    "wave": "01.......0."
   },
   {
    "name": "o_cmd_ready",
    "wave": "010.....10."
   }
  ],
  [
   "State",
   {
    "name": "command engine",
    "wave": "=.===...==.",
    "data": [
     "IDLE",
     "LOAD",
     "RESP",
     "HALT",
     "IDLE",
     "LOAD"
    ]
   },
   {
    "name": "sequencer",
    "wave": "=..........",
    "data": [
     "IDLE"
    ]
   }
  ],
  [
   "Response",
   {
    "name": "o_resp_valid",
    "wave": "0...10....."
   },
   {
    "name": "error code",
    "wave": "x...=x.....",
    "data": [
     "0xA"
    ]
   }
  ],
  [
   "Control",
   {
    "name": "resume",
    "wave": "0......10.."
   }
  ],
  [
   "Bit engine",
   {
    "name": "o_bit_valid",
    "wave": "0.........."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: command that is not supported, then resume"
 },
 "foot": {
  "text": "One cell is one clock cycle. Nothing is sent on the bus."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_hc_ctrl` | as in the workbook | Bus enable, resume, abort, broadcast address option |
| `i3c_pio_ctrl.run` | rw | Lets the command queue run |
| `i3c_tm_stall.limit` | rw | Stall limit |
| `i3c_ibi_ntf` | rw | Reports refused requests |
| `i3c_dbg_state`, `i3c_dbg_err` | ro | State and error count |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Shifted address to acknowledge decision: about 10 levels (7-bit compare, table result, priority), counted from the structure | The table search is registered in M01; within target |

Area and power estimate: about 250 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset puts both state machines into their idle states.
- An abort ends the transfer at the next ninth bit. It wins over a queue that becomes ready in the same cycle.
- A request of a target in the same cycle as a new command is served first.
- A length of 0 sends the header only.
- While `i_sfty_stop` = 1 no new command is loaded. A running transfer goes on until its end or its error, because the pad stage has released the lines when the bus logic is at fault. Commands stay in the queue.
- The first error of a transfer is kept, as in TOP section 12.
- A reset of the in-band interrupt queue (`i_ibi_clr`) or a soft reset during a payload drops the waiting words and clears the word and byte counts of the open segment. The payload goes on, and the next status word counts only the later bytes.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-001, TEST-021 | Command at the queue head: frame on the bus and one response |
| MFN-02 | Simulation: TEST-001, TEST-021 | Descriptor not supported: response 0xA and halt |
| MFN-03 | Simulation: TEST-002 | Target won the header: IBI queue entry |
| MFN-04 | Simulation: TEST-012 | Queue empty or full in the ninth bit: SCL stays low |
| `i_sfty_stop` | Simulation: TEST-029 | No START after an alarm until the status is cleared |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
