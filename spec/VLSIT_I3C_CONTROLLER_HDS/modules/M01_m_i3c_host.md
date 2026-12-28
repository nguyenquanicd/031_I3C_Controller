---
module: "m_i3c_host"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.2"
---

# M01. m_i3c_host module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_host.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_host` |
| Parent and instance names | m_i3c_top / u_host |
| Purpose | Turns register accesses into queue operations, holds the queues and device tables, and drives interrupts and DMA requests. |
| TOP requirements implemented | REQ-FUNC-001, REQ-FUNC-007, REQ-FUNC-009, REQ-IF-011, REQ-SAFE-004, REQ-SAFE-012 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Eight queues with separate depth | Depth parameters of section 6 | REQ-FUNC-001 |
| MF-02 | Threshold flags and four DMA channels | Always; target channels need `PARA_EN_TGT` = 1 | REQ-IF-011 |
| MF-03 | Dedicated HDR-BT command registers | `PARA_EN_HDR_BT` = 1 | REQ-FUNC-007 |
| MF-04 | Effective version | Always | REQ-FUNC-009 |
| MF-05 | Events of a push at full and a read of empty | Always | REQ-SAFE-012 |
| MF-06 | Queue code, its test error and the lockstep ports | `PARA_ECC` = 1 | REQ-SAFE-004 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Queue port access | Write or read event of a port register | One word is pushed or popped | 1 | REQ-FUNC-001 |
| MFN-02 | Threshold and DMA request | Fill level passes the threshold | `o_dma_*_req` and the status bit | 2 | REQ-IF-011 |
| MFN-03 | Interrupt | Event pulse or level | Raw bit, then output | 2 | REQ-FUNC-001 |
| MFN-04 | HDR-BT start check | `i3c_bt_ctrl.start` = 1 | Start pulse, or error 0x9 | 1 | REQ-FUNC-007 |
| MFN-05 | Device table search | Address of a target request | Entry and found flag | 2 | REQ-FUNC-002 |
| MFN-06 | Queue misuse | Push at full, or read of an empty port | `o_que_event` | 1 | REQ-SAFE-012 |
| MFN-07 | Queue code events | Corrected or uncorrectable word in any queue | `o_ecc_event` | 2 | REQ-SAFE-004 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Device tables | function | Searches the device address table and stores the result of address assignment. The compare and the priority encode are two stages (DP-003). | Match flags (32), index (5), result table | `w_tbl_idx`, `w_tbl_clr` (Port decoder); port group DEV | port group DEV |
| Interrupt logic | function | Joins the standby events of the command engine and the target core, holds events, combines them with the enables and registers the two outputs. A new event wins over a clear in the same cycle. | Output flops (2); event bits are in the register block | `w_thr_flag` (Threshold and DMA); port group EVT | port group INT |
| Port decoder | function | Decodes the address of a register event into push, pop and start pulses. A push into a full queue is blocked here. | Push and pop flops (12), second command word flag | `w_full`, `w_empty` (u_fifo); port group REG | `w_push`, `w_push_data`, `w_pop` (u_fifo); `w_tbl_idx`, `w_tbl_clr` (Device tables); `w_bt_wr`, `w_cmd_empty` (HDR-BT command); port group REG |
| u_fifo | instance (`m_i3c_fifo`) | Eight queues: command, response, IBI, transmit, receive, target transmit, target receive, target message. | See M02 | `w_push`, `w_push_data`, `w_pop` (Port decoder); port group CMDQ; port group TGTQ | `w_full`, `w_empty` (Port decoder); `w_level`, `w_empty`, `w_full` (Threshold and DMA); port group CMDQ; port group TGTQ |
| Threshold and DMA | function | Compares each level with its threshold and runs the four request and acknowledge pairs. | Level flags (8), request flops (4) | `w_level`, `w_empty`, `w_full` (u_fifo); port group DMA | `w_thr_flag` (Interrupt logic); port group DMA |
| HDR-BT command | function | Checks the start condition, keeps busy, error and length, and computes the effective version. The HDR enables of the target pass only from version 1.1.1 on. The parameter checks of the IP are in this module (REQ-PARAM-001, DEC-034). | Busy, error (4), length (16), version (2) | `w_bt_wr`, `w_cmd_empty` (Port decoder); port group BT | port group BT |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_host](figures/m_i3c_host_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_host_block_diagram.drawio",
  "table_suffix": "M_I3C_HOST",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_host",
      "(m_i3c_host)"
    ],
    "block_label": [
      "u_host",
      "(m_i3c_host)"
    ],
    "block_row": [
      "m_i3c_host",
      "Turns register accesses into queue operations, holds the queues and device tables, and drives interrupts and DMA requests.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_host frame",
    "Turns register accesses into queue operations, holds the queues and device tables, and drives interrupts and DMA requests.",
    "Section 1"
  ],
  "frame_interfaces": [
    "REG",
    "CMDQ",
    "TGTQ",
    "DEV",
    "BT",
    "DMA",
    "INT",
    "EVT"
  ],
  "blocks": [
    {
      "key": "tab",
      "label": [
        "Device tables",
        "(function)"
      ],
      "width": 180,
      "row": 0,
      "col": 0,
      "row_name": "Device tables (function)",
      "function": "Searches the device address table and stores the result of address assignment. The compare and the priority encode are two stages (DP-003).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "irq",
      "label": [
        "Interrupt logic",
        "(function)"
      ],
      "width": 220,
      "row": 0,
      "col": 2,
      "row_name": "Interrupt logic (function)",
      "function": "Holds events, combines them with the enables and registers the two outputs. A new event wins over a clear in the same cycle.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "dec",
      "label": [
        "Port decoder",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Port decoder (function)",
      "function": "Decodes the address of a register event into push, pop and start pulses. A push into a full queue is blocked here.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "fifo",
      "label": [
        "u_fifo",
        "(m_i3c_fifo)"
      ],
      "width": 180,
      "row": 1,
      "col": 1,
      "row_name": "u_fifo (m_i3c_fifo)",
      "function": "Eight queues: command, response, IBI, transmit, receive, target transmit, target receive, target message.",
      "source": "Section 4.1"
    },
    {
      "key": "thr",
      "label": [
        "Threshold and DMA",
        "(function)"
      ],
      "width": 240,
      "row": 1,
      "col": 2,
      "row_name": "Threshold and DMA (function)",
      "function": "Compares each level with its threshold and runs the four request and acknowledge pairs.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "bt",
      "label": [
        "HDR-BT command",
        "(function)"
      ],
      "width": 200,
      "row": 2,
      "col": 0,
      "row_name": "HDR-BT command (function)",
      "function": "Checks the start condition, keeps busy, error and length, and computes the effective version.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "PORT",
      "src": "dec",
      "src_side": "R",
      "dst": "fifo",
      "dst_side": "L"
    },
    {
      "id": "LEVEL",
      "src": "fifo",
      "src_side": "R",
      "dst": "thr",
      "dst_side": "L"
    },
    {
      "id": "THREV",
      "src": "thr",
      "src_side": "T",
      "dst": "irq",
      "dst_side": "B"
    },
    {
      "id": "TABWR",
      "src": "dec",
      "src_side": "T",
      "dst": "tab",
      "dst_side": "B"
    },
    {
      "id": "BTREG",
      "src": "dec",
      "src_side": "B",
      "dst": "bt",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "REG",
      "block": "dec",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "REG",
        "registers"
      ]
    },
    {
      "id": "CMDQ",
      "block": "fifo",
      "side": "B",
      "dir": "out",
      "pos": -50,
      "text": [
        "CMDQ",
        "ctrl queues"
      ]
    },
    {
      "id": "TGTQ",
      "block": "fifo",
      "side": "B",
      "dir": "out",
      "pos": 50,
      "text": [
        "TGTQ",
        "target queues"
      ]
    },
    {
      "id": "DEV",
      "block": "tab",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "DEV",
        "Device entry"
      ]
    },
    {
      "id": "BT",
      "block": "bt",
      "side": "L",
      "dir": "out",
      "pos": 0,
      "text": [
        "BT",
        "HDR-BT"
      ]
    },
    {
      "id": "DMA",
      "block": "thr",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "DMA",
        "DMA handshake"
      ]
    },
    {
      "id": "INT",
      "block": "irq",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "INT",
        "Interrupts"
      ]
    },
    {
      "id": "EVT",
      "block": "irq",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "EVT",
        "Target events"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "PORT",
      "name": "Queue operations",
      "category": "Internal",
      "active": "Port decoder starts",
      "signals": "Port decoder -> u_fifo: w_push, w_push_data, w_pop; u_fifo -> Port decoder: w_full, w_empty"
    },
    {
      "id": "LEVEL",
      "name": "Fill levels",
      "category": "Internal",
      "active": "u_fifo starts",
      "signals": "u_fifo -> Threshold and DMA: w_level, w_empty, w_full"
    },
    {
      "id": "THREV",
      "name": "Threshold events",
      "category": "Internal",
      "active": "Threshold and DMA starts",
      "signals": "Threshold and DMA -> Interrupt logic: w_thr_flag"
    },
    {
      "id": "TABWR",
      "name": "Table index",
      "category": "Internal",
      "active": "Port decoder starts",
      "signals": "Port decoder -> Device tables: w_tbl_idx, w_tbl_clr"
    },
    {
      "id": "BTREG",
      "name": "Command start",
      "category": "Internal",
      "active": "Port decoder starts",
      "signals": "Port decoder -> HDR-BT command: w_bt_wr, w_cmd_empty"
    },
    {
      "id": "REG",
      "name": "Register events and fields",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_reg_wr_en, i_reg_wr_addr, i_reg_rd_en, i_reg_rd_addr, i_reg_wdata, i_cfg_host; out: o_sts_host, o_queue_rdata"
    },
    {
      "id": "CMDQ",
      "name": "Controller queues",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_cmd_ready, i_tx_ready, i_rx_valid, i_rx_data, i_resp_valid, i_resp_data, i_ibi_valid, i_ibi_data; out: o_cmd_valid, o_cmd_data, o_tx_valid, o_tx_data, o_rx_ready"
    },
    {
      "id": "TGTQ",
      "name": "Target queues",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_tgt_tx_ready, i_tgt_rx_valid, i_tgt_rx_data; out: o_tgt_tx_valid, o_tgt_tx_data, o_tgt_rx_ready, o_tgt_req, o_tgt_config"
    },
    {
      "id": "DEV",
      "name": "Device entry",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_dev_idx, i_dev_addr; out: o_dev_entry"
    },
    {
      "id": "BT",
      "name": "HDR-BT transfer",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_bt_result; out: o_bt_start, o_bt_cmd"
    },
    {
      "id": "DMA",
      "name": "DMA handshake",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_dma_tx_ack, i_dma_rx_ack, i_dma_tgt_tx_ack, i_dma_tgt_rx_ack; out: o_dma_tx_req, o_dma_rx_req, o_dma_tgt_tx_req, o_dma_tgt_rx_req"
    },
    {
      "id": "INT",
      "name": "Interrupts",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_int_hci, o_int_tgt"
    },
    {
      "id": "EVT",
      "name": "Target events",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tgt_event"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_host. Source: `figures/m_i3c_host_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_reg_wr_en` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | A register was written over APB | u_csr `o_reg_wr_en` |
| `i_reg_wr_addr` | input | 16 | data, valid with reg_wr_en | CLK-CORE | 0 | Address of the written register | u_csr `o_reg_wr_addr` |
| `i_reg_rd_en` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | A register was read over APB | u_csr `o_reg_rd_en` |
| `i_reg_rd_addr` | input | 16 | data, valid with reg_rd_en | CLK-CORE | 0 | Address of the read register | u_csr `o_reg_rd_addr` |
| `i_reg_wdata` | input | 32 | data, valid with reg_wr_en | CLK-CORE | 0 | Written word | u_csr `o_reg_wdata` |
| `i_cfg_host` | input | Fields | static | CLK-CORE | Workbook | Queue, threshold, DMA, interrupt, HDR-BT and version fields | u_csr `o_cfg_host` |
| `o_sts_host` | output | Fields | level | CLK-CORE | 0 | Status fields and hardware loads of section 11.3 | u_csr `i_sts_host` |
| `o_queue_rdata` | output | 7 x 32 | data, valid when the queue is not empty | CLK-CORE | 0 | First word of each readable queue port | u_csr `i_queue_rdata` |
| `o_cmd_valid` | output | 1 | level | CLK-CORE | 0 | A command is at the head of the queue | u_ctrl_cmd `i_cmd_valid` |
| `o_cmd_data` | output | 64 | data, valid with cmd_valid | CLK-CORE | 0 | Command descriptor, two words | u_ctrl_cmd `i_cmd_data` |
| `o_tx_valid` | output | 1 | level | CLK-CORE | 0 | A transmit word is available | u_ctrl_cmd `i_tx_valid` |
| `o_tx_data` | output | 32 | data, valid with tx_valid | CLK-CORE | 0 | Transmit word | u_ctrl_cmd `i_tx_data` |
| `o_rx_ready` | output | 1 | level | CLK-CORE | 1 | The receive queue has space | u_ctrl_cmd `i_rx_ready` |
| `o_dev_entry` | output | 32 + 6 | data, valid 2 cycles after dev_idx or dev_addr | CLK-CORE | 0 | Table entry, found flag and index | u_ctrl_cmd `i_dev_entry` |
| `o_bt_start` | output | 1 | pulse, 1 cycle | CLK-CORE | 0 | Starts an HDR-BT transfer | u_ctrl_cmd `i_bt_start` |
| `o_bt_cmd` | output | 64 | data, stable while the transfer runs | CLK-CORE | 0 | Address, header bytes, length and options | u_ctrl_cmd `i_bt_cmd` |
| `i_cmd_ready` | input | 1 | level | CLK-CORE | 0 | Takes the command | u_ctrl_cmd `o_cmd_ready` |
| `i_tx_ready` | input | 1 | level | CLK-CORE | 0 | Takes the transmit word | u_ctrl_cmd `o_tx_ready` |
| `i_rx_valid` | input | 1 | level | CLK-CORE | 0 | A received word is offered | u_ctrl_cmd `o_rx_valid` |
| `i_rx_data` | input | 32 | data, valid with rx_valid | CLK-CORE | 0 | Received word | u_ctrl_cmd `o_rx_data` |
| `i_resp_valid` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Writes one response | u_ctrl_cmd `o_resp_valid` |
| `i_resp_data` | input | 32 | data, valid with resp_valid | CLK-CORE | 0 | Response word | u_ctrl_cmd `o_resp_data` |
| `i_ibi_valid` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Writes one word of the in-band interrupt queue | u_ctrl_cmd `o_ibi_valid` |
| `i_ibi_data` | input | 32 | data, valid with ibi_valid | CLK-CORE | 0 | Status or payload word | u_ctrl_cmd `o_ibi_data` |
| `i_dev_idx` | input | 5 | level | CLK-CORE | 0 | Entry of the device table that is needed | u_ctrl_cmd `o_dev_idx` |
| `i_dev_addr` | input | 7 | data, valid during the ninth bit | CLK-CORE | 0 | Address of a target request, to be searched in the table | u_ctrl_cmd `o_dev_addr` |
| `i_bt_result` | input | 21 | data, valid with its done bit | CLK-CORE | 0 | Done pulse, error code and moved length | u_ctrl_cmd `o_bt_result` |
| `o_tgt_tx_valid` | output | 1 | level | CLK-CORE | 0 | A target transmit word is available | u_tgt_core `i_tgt_tx_valid` |
| `o_tgt_tx_data` | output | 32 | data, valid with tgt_tx_valid | CLK-CORE | 0 | Target transmit word | u_tgt_core `i_tgt_tx_data` |
| `o_tgt_rx_ready` | output | 1 | level | CLK-CORE | 1 | The target receive queue has space | u_tgt_core `i_tgt_rx_ready` |
| `o_tgt_req` | output | 48 | data, stable while a request is pending | CLK-CORE | 0 | Request type, target number, mandatory byte, payload and start bit | u_tgt_core `i_tgt_req` |
| `o_tgt_config` | output | Fields | static | CLK-CORE | Workbook | Target enable, identity and options | u_tgt_core `i_tgt_config` |
| `i_tgt_tx_ready` | input | 1 | level | CLK-CORE | 0 | Takes the target transmit word | u_tgt_core `o_tgt_tx_ready` |
| `i_tgt_rx_valid` | input | 1 | level | CLK-CORE | 0 | A target receive word is offered | u_tgt_core `o_tgt_rx_valid` |
| `i_tgt_rx_data` | input | 32 | data, valid with tgt_rx_valid | CLK-CORE | 0 | Target receive word | u_tgt_core `o_tgt_rx_data` |
| `i_tgt_event` | input | 14 + 32 | pulse, 1 cycle each | CLK-CORE | 0 | Event pulses of the target interrupt set and the message entry | u_tgt_core `o_tgt_event` |
| `o_dma_tx_req` | output | 1 | level | CLK-CORE | 0 | DMA request of the controller transmit queue | Parent port |
| `o_dma_rx_req` | output | 1 | level | CLK-CORE | 0 | DMA request of the controller receive queue | Parent port |
| `o_dma_tgt_tx_req` | output | 1 | level | CLK-CORE | 0 | DMA request of the target transmit queue | Parent port |
| `o_dma_tgt_rx_req` | output | 1 | level | CLK-CORE | 0 | DMA request of the target receive queue | Parent port |
| `i_dma_tx_ack` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | DMA acknowledge of the controller transmit queue | Parent port |
| `i_dma_rx_ack` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | DMA acknowledge of the controller receive queue | Parent port |
| `i_dma_tgt_tx_ack` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | DMA acknowledge of the target transmit queue | Parent port |
| `i_dma_tgt_rx_ack` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | DMA acknowledge of the target receive queue | Parent port |
| `o_int_hci` | output | 1 | level | CLK-CORE | 0 | Controller interrupt, active high | Parent port |
| `o_int_tgt` | output | 1 | level | CLK-CORE | 0 | Target interrupt, active high | Parent port |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| REG, Register events and fields | `i_reg_wr_en`, `i_reg_wr_addr`, `i_reg_rd_en`, `i_reg_rd_addr`, `i_reg_wdata`, `i_cfg_host`, `o_sts_host`, `o_queue_rdata` | Peer | One-cycle events of the generated block. No back-pressure |
| CMDQ, Controller queues | `o_cmd_valid`, `o_cmd_data`, `i_cmd_ready`, `o_tx_valid`, `o_tx_data`, `i_tx_ready`, `i_rx_valid`, `i_rx_data`, `o_rx_ready`, `i_resp_valid`, `i_resp_data`, `i_ibi_valid`, `i_ibi_data` | This module | Valid and ready. A word moves when both are 1. Response and IBI writes have no ready; the writer checks the space first |
| TGTQ, Target queues | `o_tgt_tx_valid`, `o_tgt_tx_data`, `i_tgt_tx_ready`, `i_tgt_rx_valid`, `i_tgt_rx_data`, `o_tgt_rx_ready`, `o_tgt_req`, `o_tgt_config` | This module | Valid and ready, as the controller queues |
| DEV, Device entry | `i_dev_idx`, `i_dev_addr`, `o_dev_entry` | Peer | The answer follows after 2 cycles |
| BT, HDR-BT transfer | `o_bt_start`, `o_bt_cmd`, `i_bt_result` | This module | Start pulse, then one result pulse |
| DMA, DMA handshake | `o_dma_tx_req`, `o_dma_rx_req`, `o_dma_tgt_tx_req`, `o_dma_tgt_rx_req`, `i_dma_tx_ack`, `i_dma_rx_ack`, `i_dma_tgt_tx_ack`, `i_dma_tgt_rx_ack` | This module | Request held until the acknowledge, TOP section 11.2.3 |
| INT, Interrupts | `o_int_hci`, `o_int_tgt` | This module | Level, TOP section 6.4 |
| EVT, Target events | `i_tgt_event` | Peer | One-cycle pulses |

- **Address search:** the answer to `i_dev_addr` uses the same path as the index and has the same latency. The caller uses only one of the two at a time.

### 5.3 As-built ports

In 5.1 the rows `i_reg_wdata`, `i_cfg_host`, `o_sts_host`, `o_queue_rdata`, `o_tgt_req`, `o_tgt_config` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_cfg_cmd_port` | input | [31:0] | Queue port registers | u_csr `o_i3c_cmd_port_data` |
| `i_cfg_data_port` | input | [31:0] | Queue port registers | u_csr `o_i3c_data_port_data` |
| `o_we_data_port` | output | 1 bit | Queue port registers | u_csr `i_hw_we_i3c_data_port_data` |
| `o_ld_data_port` | output | [31:0] | Queue port registers | u_csr `i_hw_wdata_i3c_data_port_data` |
| `i_cfg_tgt_tx_port` | input | [31:0] | Queue port registers | u_csr `o_i3c_t_tx_port_data` |
| `o_sts_resp_port` | output | [31:0] | Queue port registers | u_csr `i_i3c_resp_port_data` |
| `o_sts_ibi_port` | output | [31:0] | Queue port registers | u_csr `i_i3c_ibi_port_data` |
| `o_sts_tgt_rx_port` | output | [31:0] | Queue port registers | u_csr `i_i3c_t_rx_port_data` |
| `o_sts_tgt_msg` | output | [31:0] | Queue port registers | u_csr `i_i3c_t_msg_valid`, u_csr `i_i3c_t_msg_err`, u_csr `i_i3c_t_msg_type` and others |
| `o_sts_tgt_cmd` | output | [31:0] | Queue port registers | u_csr `i_i3c_t_cmd_byte3`, u_csr `i_i3c_t_cmd_byte2`, u_csr `i_i3c_t_cmd_byte1` and others |
| `i_cfg_pio_en` | input | 1 bit | Enables, queue resets and their hardware loads | u_csr `o_i3c_pio_ctrl_en` |
| `i_cfg_bus_en` | input | 1 bit | Enables, queue resets and their hardware loads | u_csr `o_i3c_hc_ctrl_bus_en` |
| `o_we_bus_en` | output | 1 bit | Enables, queue resets and their hardware loads | u_csr `i_hw_we_i3c_hc_ctrl_bus_en` |
| `o_ld_bus_en` | output | 1 bit | Enables, queue resets and their hardware loads | u_csr `i_hw_wdata_i3c_hc_ctrl_bus_en` |
| `i_cfg_tgt_en` | input | 1 bit | Enables, queue resets and their hardware loads | u_csr `o_i3c_t_ctrl_en`, u_tgt_core `i_cfg_en` |
| `i_cfg_sc_en` | input | [1:0] | Enables, queue resets and their hardware loads | u_csr `o_i3c_sc_ctrl_en`, u_ctrl_bit `i_cfg_sc_en`, u_tgt_core `i_cfg_sc_en` |
| `i_cfg_hc_rst` | input | [5:0] | Enables, queue resets and their hardware loads | u_csr `o_i3c_hc_rst_ibi`, u_ctrl_cmd `i_ibi_clr`, u_csr `o_i3c_hc_rst_rx` and others |
| `o_we_hc_rst` | output | [5:0] | Enables, queue resets and their hardware loads | u_csr `i_hw_we_i3c_hc_rst_ibi`, u_csr `i_hw_we_i3c_hc_rst_rx`, u_csr `i_hw_we_i3c_hc_rst_tx` and others |
| `i_cfg_tgt_rx_rst` | input | 1 bit | Enables, queue resets and their hardware loads | u_csr `o_i3c_t_ctrl_rx_rst`, u_tgt_core `i_cfg_rx_rst` |
| `i_cfg_tgt_tx_rst` | input | 1 bit | Enables, queue resets and their hardware loads | u_csr `o_i3c_t_ctrl_tx_rst`, u_tgt_core `i_cfg_tx_rst` |
| `o_we_tgt_rx_rst` | output | 1 bit | Enables, queue resets and their hardware loads | u_csr `i_hw_we_i3c_t_ctrl_rx_rst` |
| `o_we_tgt_tx_rst` | output | 1 bit | Enables, queue resets and their hardware loads | u_csr `i_hw_we_i3c_t_ctrl_tx_rst` |
| `i_cfg_que_thr` | input | [23:0] | Thresholds and DMA enables | u_csr `o_i3c_que_thr_ibi_sts`, u_csr `o_i3c_que_thr_resp`, u_csr `o_i3c_que_thr_cmd` |
| `i_cfg_buf_thr` | input | [11:0] | Thresholds and DMA enables | u_csr `o_i3c_buf_thr_rx_start`, u_csr `o_i3c_buf_thr_tx_start`, u_csr `o_i3c_buf_thr_rx` and others |
| `i_cfg_tgt_thr` | input | [5:0] | Thresholds and DMA enables | u_csr `o_i3c_t_thr_rx`, u_csr `o_i3c_t_thr_tx` |
| `i_cfg_dma_en` | input | [3:0] | Thresholds and DMA enables | u_csr `o_i3c_t_ctrl_rx_dma`, u_csr `o_i3c_t_ctrl_tx_dma`, u_csr `o_i3c_dma_ctrl_rx_en` and others |
| `i_cfg_irq_raw` | input | [4:0] | Interrupt registers of the controller side | u_csr `o_i3c_irq_raw_ver_err`, u_csr `o_i3c_irq_raw_str_to`, u_csr `o_i3c_irq_raw_arb_los` and others |
| `i_cfg_irq_en` | input | [4:0] | Interrupt registers of the controller side | u_csr `o_i3c_irq_en_ver_err`, u_csr `o_i3c_irq_en_str_to`, u_csr `o_i3c_irq_en_arb_los` and others |
| `i_cfg_irq_inj` | input | [4:0] | Interrupt registers of the controller side | u_csr `o_i3c_irq_inj_ver_err`, u_csr `o_i3c_irq_inj_str_to`, u_csr `o_i3c_irq_inj_arb_los` and others |
| `o_we_irq_raw` | output | [4:0] | Interrupt registers of the controller side | u_csr `i_hw_we_i3c_irq_raw_ver_err`, u_csr `i_hw_we_i3c_irq_raw_str_to`, u_csr `i_hw_we_i3c_irq_raw_arb_los` and others |
| `o_sts_irq` | output | [4:0] | Interrupt registers of the controller side | u_csr `i_i3c_irq_sts_ver_err`, u_csr `i_i3c_irq_sts_str_to`, u_csr `i_i3c_irq_sts_arb_los` and others |
| `i_cfg_hci_sts` | input | [3:0] | Interrupt registers of the controller side | u_csr `o_i3c_hci_sts_seq_to`, u_csr `o_i3c_hci_sts_seq_stl`, u_csr `o_i3c_hci_sts_seq_can` and others |
| `i_cfg_hci_sts_en` | input | [3:0] | Interrupt registers of the controller side | u_csr `o_i3c_hci_sts_en_seq_to`, u_csr `o_i3c_hci_sts_en_seq_stl`, u_csr `o_i3c_hci_sts_en_seq_can` and others |
| `i_cfg_hci_sig_en` | input | [3:0] | Interrupt registers of the controller side | u_csr `o_i3c_hci_sig_en_seq_to`, u_csr `o_i3c_hci_sig_en_seq_stl`, u_csr `o_i3c_hci_sig_en_seq_can` and others |
| `i_cfg_hci_frc` | input | [3:0] | Interrupt registers of the controller side | u_csr `o_i3c_hci_frc_seq_to`, u_csr `i_hw_clr_i3c_hci_frc_seq_to`, u_csr `o_i3c_hci_frc_seq_stl` and others |
| `o_we_hci_sts` | output | [3:0] | Interrupt registers of the controller side | u_csr `i_hw_we_i3c_hci_sts_seq_to`, u_csr `i_hw_we_i3c_hci_sts_seq_stl`, u_csr `i_hw_we_i3c_hci_sts_seq_can` and others |
| `i_cfg_pio_sts` | input | [1:0] | Interrupt registers of the controller side | u_csr `o_i3c_pio_sts_xfr_err`, u_csr `o_i3c_pio_sts_xfr_abt` |
| `i_cfg_pio_sts_en` | input | [6:0] | Interrupt registers of the controller side | u_csr `o_i3c_pio_sts_en_xfr_err`, u_csr `o_i3c_pio_sts_en_xfr_abt`, u_csr `o_i3c_pio_sts_en_resp` and others |
| `i_cfg_pio_sig_en` | input | [6:0] | Interrupt registers of the controller side | u_csr `o_i3c_pio_sig_en_xfr_err`, u_csr `o_i3c_pio_sig_en_xfr_abt`, u_csr `o_i3c_pio_sig_en_resp` and others |
| `i_cfg_pio_frc` | input | [6:0] | Interrupt registers of the controller side | u_csr `o_i3c_pio_frc_xfr_err`, u_csr `i_hw_clr_i3c_pio_frc_xfr_err`, u_csr `o_i3c_pio_frc_xfr_abt` and others |
| `o_we_pio_sts` | output | [1:0] | Interrupt registers of the controller side | u_csr `i_hw_we_i3c_pio_sts_xfr_err`, u_csr `i_hw_we_i3c_pio_sts_xfr_abt` |
| `o_sts_pio_lvl` | output | [4:0] | Interrupt registers of the controller side | u_csr `i_i3c_pio_sts_resp`, u_csr `i_i3c_pio_sts_cmd`, u_csr `i_i3c_pio_sts_ibi` and others |
| `i_cfg_sc_int` | input | [12:0] | Interrupt registers of the controller side | u_csr `o_i3c_sc_int_da_err`, u_csr `o_i3c_sc_int_ccc_nak`, u_csr `o_i3c_sc_int_ccc_mod` and others |
| `i_cfg_sc_int_en` | input | [12:0] | Interrupt registers of the controller side | u_csr `o_i3c_sc_int_en_da_err`, u_csr `o_i3c_sc_int_en_ccc_nak`, u_csr `o_i3c_sc_int_en_ccc_mod` and others |
| `i_cfg_sc_frc` | input | [12:0] | Interrupt registers of the controller side | u_csr `o_i3c_sc_frc_da_err`, u_csr `i_hw_clr_i3c_sc_frc_da_err`, u_csr `o_i3c_sc_frc_ccc_nak` and others |
| `o_we_sc_int` | output | [12:0] | Interrupt registers of the controller side | u_csr `i_hw_we_i3c_sc_int_da_err`, u_csr `i_hw_we_i3c_sc_int_ccc_nak`, u_csr `i_hw_we_i3c_sc_int_ccc_mod` and others |
| `i_cfg_tgt_irq_raw` | input | [13:0] | Interrupt registers of the target side | u_csr `o_i3c_t_irq_raw_crc`, u_csr `o_i3c_t_irq_raw_par`, u_csr `o_i3c_t_irq_raw_unf` and others |
| `i_cfg_tgt_irq_en` | input | [13:0] | Interrupt registers of the target side | u_csr `o_i3c_t_irq_en_crc`, u_csr `o_i3c_t_irq_en_par`, u_csr `o_i3c_t_irq_en_unf` and others |
| `i_cfg_tgt_irq_inj` | input | [13:0] | Interrupt registers of the target side | u_csr `o_i3c_t_irq_inj_crc`, u_csr `o_i3c_t_irq_inj_par`, u_csr `o_i3c_t_irq_inj_unf` and others |
| `o_we_tgt_irq_raw` | output | [13:0] | Interrupt registers of the target side | u_csr `i_hw_we_i3c_t_irq_raw_crc`, u_csr `i_hw_we_i3c_t_irq_raw_par`, u_csr `i_hw_we_i3c_t_irq_raw_unf` and others |
| `o_sts_tgt_irq` | output | [13:0] | Interrupt registers of the target side | u_csr `i_i3c_t_irq_sts_crc`, u_csr `i_i3c_t_irq_sts_par`, u_csr `i_i3c_t_irq_sts_unf` and others |
| `o_sts_dbg_que` | output | [28:0] | Fill levels for software | u_csr `i_i3c_dbg_que_ibi_cnt`, u_csr `i_i3c_dbg_que_ibi`, u_csr `i_i3c_dbg_que_resp` and others |
| `o_sts_dbg_buf` | output | [15:0] | Fill levels for software | u_csr `i_i3c_dbg_buf_rx`, u_csr `i_i3c_dbg_buf_tx_free` |
| `o_sts_tgt_lvl` | output | [19:0] | Fill levels for software | u_csr `i_i3c_t_lvl_msg`, u_csr `i_i3c_t_lvl_tx_free`, u_csr `i_i3c_t_lvl_rx` |
| `i_cfg_ver_sel` | input | [1:0] | Protocol version | u_csr `o_i3c_config_ver_sel` |
| `o_ver_eff` | output | [1:0] | Protocol version | u_csr `i_i3c_config_ver_eff`, u_ctrl_cmd `i_ver_eff`, u_tgt_ccc `i_cfg_ver_eff` |
| `i_cfg_tgt_ddr_en` | input | 1 bit | Protocol version | u_csr `o_i3c_t_ctrl_ddr_en` |
| `i_cfg_tgt_bt_en` | input | 1 bit | Protocol version | u_csr `o_i3c_t_ctrl_bt_en` |
| `o_tgt_ddr_en` | output | 1 bit | Protocol version | u_tgt_sdr `i_cfg_ddr_en`, u_tgt_ccc `i_cfg_ddr_en`, u_tgt_hdr `i_cfg_ddr_en` |
| `o_tgt_bt_en` | output | 1 bit | Protocol version | u_tgt_sdr `i_cfg_bt_en`, u_tgt_ccc `i_cfg_bt_en`, u_tgt_hdr `i_cfg_bt_en` |
| `i_cfg_dat_i2c` | input | [PARA_DEV_NUM-1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_i2c` |
| `i_cfg_dat_retry` | input | [PARA_DEV_NUM-1:0][1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_retry` |
| `i_cfg_dat_da_par` | input | [PARA_DEV_NUM-1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_da_par` |
| `i_cfg_dat_da` | input | [PARA_DEV_NUM-1:0][6:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_da` |
| `i_cfg_dat_crr_rej` | input | [PARA_DEV_NUM-1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_crr_rej` |
| `i_cfg_dat_ibi_rej` | input | [PARA_DEV_NUM-1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_ibi_rej` |
| `i_cfg_dat_ibi_pl` | input | [PARA_DEV_NUM-1:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_ibi_pl` |
| `i_cfg_dat_sa` | input | [PARA_DEV_NUM-1:0][6:0] | Device address table and device characteristics table | u_csr `o_i3c_dat_sa` |
| `o_sts_dct_ph` | output | [PARA_DEV_NUM-1:0][31:0] | Device address table and device characteristics table | u_csr `i_i3c_dct_ph_pid` |
| `o_sts_dct_pl` | output | [PARA_DEV_NUM-1:0][15:0] | Device address table and device characteristics table | u_csr `i_i3c_dct_pl_pid` |
| `o_sts_dct_bcr` | output | [PARA_DEV_NUM-1:0][7:0] | Device address table and device characteristics table | u_csr `i_i3c_dct_ch_bcr` |
| `o_sts_dct_dcr` | output | [PARA_DEV_NUM-1:0][7:0] | Device address table and device characteristics table | u_csr `i_i3c_dct_ch_dcr` |
| `o_sts_dct_da` | output | [PARA_DEV_NUM-1:0][7:0] | Device address table and device characteristics table | u_csr `i_i3c_dct_da_da` |
| `i_cfg_tbl_idx` | input | [4:0] | Device address table and device characteristics table | u_csr `o_i3c_dct_ofs_tbl_idx` |
| `o_we_tbl_idx` | output | 1 bit | Device address table and device characteristics table | u_csr `i_hw_we_i3c_dct_ofs_tbl_idx` |
| `o_ld_tbl_idx` | output | [4:0] | Device address table and device characteristics table | u_csr `i_hw_wdata_i3c_dct_ofs_tbl_idx` |
| `i_cfg_bt_tid` | input | [3:0] | HDR-BT registers | u_csr `o_i3c_bt_ctrl_tid` |
| `i_cfg_bt_addr` | input | [6:0] | HDR-BT registers | u_csr `o_i3c_bt_ctrl_addr` |
| `i_cfg_bt_rate` | input | [2:0] | HDR-BT registers | u_csr `o_i3c_bt_ctrl_rate` |
| `i_cfg_bt_opt` | input | [4:0] | HDR-BT registers | u_csr `o_i3c_bt_ctrl_old_frm`, u_csr `o_i3c_bt_ctrl_dly_off`, u_csr `o_i3c_bt_ctrl_crc32` and others |
| `i_cfg_bt_bytes` | input | [31:0] | HDR-BT registers | u_csr `o_i3c_bt_cmd_byte3`, u_csr `o_i3c_bt_cmd_byte2`, u_csr `o_i3c_bt_cmd_byte1` and others |
| `i_cfg_bt_len` | input | [15:0] | HDR-BT registers | u_csr `o_i3c_bt_len_len` |
| `i_cfg_bt_start` | input | 1 bit | HDR-BT registers | u_csr `o_i3c_bt_ctrl_start` |
| `i_cfg_bt_abort` | input | 1 bit | HDR-BT registers | u_csr `o_i3c_bt_ctrl_abort` |
| `o_clr_bt_start` | output | 1 bit | HDR-BT registers | u_csr `i_hw_clr_i3c_bt_ctrl_start` |
| `o_clr_bt_abort` | output | 1 bit | HDR-BT registers | u_csr `i_hw_clr_i3c_bt_ctrl_abort` |
| `o_sts_bt` | output | [24:0] | HDR-BT registers | u_csr `i_i3c_bt_sts_tid`, u_csr `i_i3c_bt_sts_err`, u_csr `i_i3c_bt_sts_busy` and others |
| `o_tx_level` | output | [8:0] | Command engine: queues | u_ctrl_cmd `i_tx_level` |
| `o_tx_start_lvl` | output | [8:0] | Command engine: queues | u_ctrl_cmd `i_tx_start_lvl` |
| `o_rx_free` | output | [8:0] | Command engine: queues | u_ctrl_cmd `i_rx_free` |
| `o_rx_start_lvl` | output | [8:0] | Command engine: queues | u_ctrl_cmd `i_rx_start_lvl` |
| `o_resp_full` | output | 1 bit | Command engine: queues | u_ctrl_cmd `i_resp_full` |
| `o_ibi_full` | output | 1 bit | Command engine: queues | u_ctrl_cmd `i_ibi_full` |
| `o_ibi_dat_full` | output | 1 bit | Command engine: queues | u_ctrl_cmd `i_ibi_dat_full` |
| `o_bus_en` | output | 1 bit | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `i_bus_en`, u_ctrl_bit `i_cfg_bus_en` |
| `o_soft_rst` | output | 1 bit | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `i_soft_rst`, u_ctrl_bit `i_soft_rst`, u_ctrl_hdr `i_soft_rst` |
| `i_ctrl_busy` | input | 1 bit | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_ctrl_busy` |
| `i_dev_search` | input | 1 bit | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_dev_search` |
| `i_daa_valid` | input | 1 bit | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_daa_valid` |
| `i_daa_data` | input | [71:0] | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_daa_data` |
| `i_cmd_event` | input | [7:0] | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_cmd_event` |
| `i_sc_event_ctrl` | input | [12:0] | Command engine: control, device entry, address assignment result and events | u_ctrl_cmd `o_sc_event` |
| `i_sc_event_tgt` | input | [5:0] | Command engine: control, device entry, address assignment result and events | u_tgt_core `o_sc_event` |
| `i_tgt_max_we` | input | 1 bit | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_tgt_core `o_csr_max_we` |
| `i_tgt_max` | input | [31:0] | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_tgt_core `o_csr_mrl`, u_tgt_core `o_csr_mwl` |
| `i_own_addr_we` | input | 1 bit | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_tgt_core `o_csr_hc_addr_we` |
| `i_own_addr` | input | [7:0] | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_tgt_core `o_csr_hc_addr` |
| `o_we_tgt_max` | output | 1 bit | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_csr `i_hw_we_i3c_t_max_mrl`, u_csr `i_hw_we_i3c_t_max_mwl` |
| `o_ld_tgt_max` | output | [31:0] | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_csr `i_hw_wdata_i3c_t_max_mrl`, u_csr `i_hw_wdata_i3c_t_max_mwl` |
| `o_we_hc_addr` | output | 1 bit | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_csr `i_hw_we_i3c_hc_addr_valid`, u_csr `i_hw_we_i3c_hc_addr_addr` |
| `o_ld_hc_addr` | output | [7:0] | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_csr `i_hw_wdata_i3c_hc_addr_valid`, u_csr `i_hw_wdata_i3c_hc_addr_addr` |
| `o_we_acr_op` | output | 1 bit | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | u_csr `i_hw_we_i3c_sc_ctrl_acr_op` |
| `o_tgt_arm` | output | 1 bit | Target core | u_tgt_core `i_tgt_arm` |
| `i_tgt_msg` | input | [63:0] | Target core | u_tgt_core `o_tgt_msg` |
| `i_mem_word` | input | [7:0][71:0] | Safety ports. Queue numbers: 0 command, 1 response, 2 IBI, 3 transmit, 4 receive, 5 target transmit, 6 target receive, 7 target message | Copy only: u_host `o_mem_word`, delayed by 2 |
| `o_mem_ctl` | output | [7:0][25:0] | Safety ports. Queue numbers: 0 command, 1 response, 2 IBI, 3 transmit, 4 receive, 5 target transmit, 6 target receive, 7 target message | u_sfty_dcls (compare) |
| `o_mem_word` | output | [7:0][71:0] | Safety ports. Queue numbers: 0 command, 1 response, 2 IBI, 3 transmit, 4 receive, 5 target transmit, 6 target receive, 7 target message | u_sfty_dcls |
| `i_inj_ecc` | input | [8:0] | Test error {two bits, one bit for each queue} | u_sfty_mon `o_inj_ecc` |
| `o_inj_ecc_use` | output | 1 bit | The test error was used | u_sfty_mon `i_inj_ecc_use` |
| `o_ecc_event` | output | [1:0] | {uncorrectable word, corrected word} | u_sfty_mon `i_ecc_event` |
| `o_que_event` | output | [1:0] | {read of an empty queue, word lost at a full queue} | u_sfty_mon `i_que_event` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_MAX_VER` | 2 | 0 = v1.0, 1 = v1.1.1, 2 = v1.2 | Selects the CCC set and limits |
| `PARA_EN_CTRL` | 1 | 0, 1 | Command, bit and HDR engines |
| `PARA_EN_TGT` | 1 | 0, 1 | Target engines and detector |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |
| `PARA_EN_HOT_JOIN` | 1 | 0, 1 | Used by the parameter check only |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Used by the parameter check only |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Used by the parameter check only |
| `PARA_DEV_NUM` | 16 | 4, 8, 16, 32 | Table size |
| `PARA_CMD_DEPTH` | 16 | 4 to 128, power of two | Queue size |
| `PARA_RESP_DEPTH` | 16 | 4 to 128, power of two | Queue size |
| `PARA_IBI_DEPTH` | 16 | 4 to 128, power of two | Queue size |
| `PARA_TX_DEPTH` | 64 | 8 to 256, power of two | Queue size |
| `PARA_RX_DEPTH` | 64 | 8 to 256, power of two | Queue size |
| `PARA_TGT_TX_DEPTH` | 64 | 8 to 256, power of two | Queue size |
| `PARA_TGT_RX_DEPTH` | 64 | 8 to 256, power of two | Queue size |
| `PARA_MEM_TYPE` | 0 | 0 = flop array, 1 = SRAM macro | Read latency is the same in both cases |
| `PARA_ECC` | 0 | 0, 1 | 1: queues store a code with each word. The top sets it with `PARA_ASIL_TARGET` > 0 |
| `PARA_COPY` | 0 | 0, 1 | 1: copy of the lockstep, without queue memories |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

None: the module holds flags and counters only; each start and each request is a single set and clear flop.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01, MFN-02 | success: a word written to the data port reaches the transmit queue, DMA handshake | i_clk_core, i_reg_wr_en, i_reg_wdata, w_push, w_level, o_tx_valid, o_tx_data, i_tx_ready, o_dma_tx_req | [MWF-01](figures/i3c_host_wf_port.svg) |
| MWF-02 | MFN-03 | success, and corner: event and clear together: target interrupt, clear in the same cycle as a new event | i_clk_core, i_tgt_event (req), software clear, raw bit, enable bit, o_int_tgt | [MWF-02](figures/i3c_host_wf_irq.svg) |
| MWF-03 | MFN-04 | error, then success: HDR-BT start refused, then accepted | i_clk_core, write of start = 1, command queue empty, o_bt_start, i3c_bt_sts.busy, i3c_bt_sts.err, bt_err event, done bit of i_bt_result | [MWF-03](figures/i3c_host_wf_bt.svg) |
| WF-009 | MFN-05 | TOP section 10.3: in-band interrupt with a mandatory byte | phase, SCL, SDA, SDA driver, SCL driven low, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt), request state | [WF-009](../figures/i3c_wf_ibi_mdb.svg) |
| WF-014 | MFN-04 | TOP section 10.3: HDR-BT write of one block of 32 bytes | i3c_bt_ctrl.start, i3c_bt_sts.busy, i3c_irq_raw.bt_done, i3c_bt_sts.err, frame, SDA driver, HDR engine state | [WF-014](../figures/i3c_wf_bt_write.svg) |
| WF-015 | MFN-02 | TOP section 10.3: transmit queue write over APB with a DMA request, then a refused access | i_clk_core, o_dma_tx_req, i_dma_tx_ack, transmit queue push, i_clk_apb, i_apb_psel, i_apb_penable, i_apb_pwrite, i_apb_paddr | [WF-015](../figures/i3c_wf_apb_dma.svg) |

![MWF-01: a word written to the data port reaches the transmit queue, DMA handshake](figures/i3c_host_wf_port.svg)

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
   "Register",
   {
    "name": "i_reg_wr_en",
    "wave": "010........"
   },
   {
    "name": "i_reg_wdata",
    "wave": "x=x........",
    "data": [
     "D0"
    ]
   }
  ],
  [
   "Queue",
   {
    "name": "w_push",
    "wave": "0.10......."
   },
   {
    "name": "w_level",
    "wave": "=..=...=...",
    "data": [
     "0",
     "1",
     "0"
    ]
   },
   {
    "name": "o_tx_valid",
    "wave": "0....1.0..."
   },
   {
    "name": "o_tx_data",
    "wave": "x....=.x...",
    "data": [
     "D0"
    ]
   },
   {
    "name": "i_tx_ready",
    "wave": "0.....10..."
   }
  ],
  [
   "DMA",
   {
    "name": "o_dma_tx_req",
    "wave": "1.....0..1."
   },
   {
    "name": "i_dma_tx_ack",
    "wave": "0....10...."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: a word written to the data port reaches the transmit queue, DMA handshake"
 },
 "foot": {
  "text": "One cell is one clock cycle."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: target interrupt, clear in the same cycle as a new event](figures/i3c_host_wf_irq.svg)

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
   "Event",
   {
    "name": "i_tgt_event (req)",
    "wave": "010..10....."
   },
   {
    "name": "software clear",
    "wave": "0....10.10.."
   }
  ],
  [
   "Interrupt",
   {
    "name": "raw bit",
    "wave": "0.1......0.."
   },
   {
    "name": "enable bit",
    "wave": "1..........."
   },
   {
    "name": "o_int_tgt",
    "wave": "0..1......0."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: target interrupt, clear in the same cycle as a new event"
 },
 "foot": {
  "text": "One cell is one clock cycle. The second event stays recorded."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-03: HDR-BT start refused, then accepted](figures/i3c_host_wf_bt.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p.......|..."
   }
  ],
  [
   "Register",
   {
    "name": "write of start = 1",
    "wave": "010..10.|..."
   }
  ],
  [
   "Queue",
   {
    "name": "command queue empty",
    "wave": "0...1...|..."
   }
  ],
  [
   "HDR-BT",
   {
    "name": "o_bt_start",
    "wave": "0.....10|..."
   },
   {
    "name": "i3c_bt_sts.busy",
    "wave": "0.....1.|.0."
   },
   {
    "name": "i3c_bt_sts.err",
    "wave": "=.=...=.|...",
    "data": [
     "0x0",
     "0x9",
     "0x0"
    ]
   },
   {
    "name": "bt_err event",
    "wave": "0.10....|..."
   },
   {
    "name": "done bit of i_bt_result",
    "wave": "0.......|10."
   }
  ]
 ],
 "head": {
  "text": "MWF-03: HDR-BT start refused, then accepted"
 },
 "foot": {
  "text": "One cell is one clock cycle. The first start comes while a command waits in the queue."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_cmd_port`, `i3c_resp_port`, `i3c_data_port`, `i3c_ibi_port` | as in the workbook | Queue ports of the controller |
| `i3c_t_tx_port`, `i3c_t_rx_port`, `i3c_t_msg` | as in the workbook | Queue ports of the target |
| `i3c_que_thr`, `i3c_buf_thr`, `i3c_t_thr` | rw | Thresholds |
| `i3c_dma_ctrl`, `i3c_t_ctrl.tx_dma`, `i3c_t_ctrl.rx_dma` | rw | DMA enables |
| `i3c_bt_ctrl`, `i3c_bt_cmd`, `i3c_bt_len`, `i3c_bt_sts` | as in the workbook | HDR-BT command |
| `i3c_hci_*`, `i3c_pio_*`, `i3c_irq_*`, `i3c_t_irq_*` | as in the workbook | Interrupt causes |
| `i3c_dat`, `i3c_dct_*` | as in the workbook | Device tables |
| `i3c_config.ver_sel`, `i3c_config.ver_eff` | rw, ro | Version selection |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Table entry to match index, DP-003: 18 levels in one step, about 9 after the split, counted from the structure | Two registered stages, 2 cycles |

Area and power estimate: about 400 flops without the queues and tables; the queues hold about 10500, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset empties all queues and clears all requests.
- A push into a full queue is dropped and the level does not change. `o_que_event` reports it, also for the target message queue.
- An acknowledge without a request is ignored.
- If an event and a software clear fall in the same cycle, the event stays recorded.
- A start of HDR-BT while the command queue is not empty gives error 0x9 and sends nothing.
- One test error is used for one word. It stays blocked until the monitor removes the request.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-001, TEST-021 | Write or read event of a port register: one word is pushed or popped |
| MFN-02 | Simulation: TEST-016 | Fill level passes the threshold: `o_dma_*_req` and the status bit |
| MFN-03 | Simulation: TEST-001, TEST-021 | Event pulse or level: raw bit, then output |
| MFN-04 | Simulation: TEST-008 | `i3c_bt_ctrl.start` = 1: start pulse, or error 0x9 |
| MFN-05 | Simulation: TEST-002 | Address of a target request: entry and found flag |
| MFN-06 | Simulation: TEST-023 | Push at full and read of empty: status bits |
| MFN-07 | Simulation: TEST-025 | One and two wrong bits in each queue: events |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
