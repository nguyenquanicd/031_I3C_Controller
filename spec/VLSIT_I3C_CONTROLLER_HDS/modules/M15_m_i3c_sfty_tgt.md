---
module: "m_i3c_sfty_tgt"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M15. m_i3c_sfty_tgt module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_sfty_tgt.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_sfty_tgt` |
| Parent and instance names | m_i3c_top / u_sfty_tgt |
| Purpose | Safety mechanisms SM-08A and SM-08B: a second, independent decoder of the bus. It compares what the bus shows with what the target core takes, sends and stores. |
| TOP requirements implemented | REQ-SAFE-007 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` only. The three pins are asynchronous inputs (CDC-010). |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Received bytes, sent bytes and message ends of private, group and I2C messages | SM-08A, always | REQ-SAFE-007 |
| MF-02 | Acknowledge and SDA drive enable of the target | SM-08A, always | REQ-SAFE-007 |
| MF-03 | Command codes, addresses, groups, enables and limits | SM-08B, `PARA_FULL` = 1 | REQ-SAFE-007 |
| MF-04 | Address assignment, replies with a known value, requests | SM-08B, `PARA_FULL` = 1 | REQ-SAFE-007 |
| MF-05 | HDR-DDR and HDR-BT data in both directions | SM-08B, `PARA_FULL` = 1, `PARA_EN_HDR_DDR`, `PARA_EN_HDR_BT` | REQ-SAFE-007 |
| MF-06 | Error injection, one kind of check at a time | Always; kind 3 only with `PARA_FULL` = 1 | REQ-SAFE-007 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Received byte check | Ninth bit of a byte, entry of the core | `o_err` when the entries differ | 3 to 4 after the later one of the two entries is in its queue | REQ-SAFE-007 |
| MFN-02 | Lost or extra entry | One side waits alone | `o_err` | 63 cycles, in HDR 63 SCL rises | REQ-SAFE-007 |
| MFN-03 | Sent byte check | Eighth bit of a byte that the target sent | `o_err` when it is not the byte of the core, or when the end bit is wrong | About 5 after the SCL rise | REQ-SAFE-007 |
| MFN-04 | Acknowledge and drive check | SCL rise | `o_err` when the pad enable does not fit the frame | 2 to 3 after the SCL rise | REQ-SAFE-007 |
| MFN-05 | Settings check | SCL fall after a command | `o_err` when a setting of the core differs for 15 cycles | About 18 | REQ-SAFE-007 |
| MFN-06 | Error injection | `i_inj` and the next check of the kind | One wrong bit in the compare, `o_inj_done` | 1 to `o_inj_done` | REQ-SAFE-007 |

Latency counts cycles of CLK-CORE. The synchronizers add 2 to 3 cycles between a pin and the SCL rise of this table.

### 3.1 Checks in each mode

| Object | `PARA_FULL` = 0 | `PARA_FULL` = 1 |
|---|---|---|
| Private, group and I2C write | Address class, direction, virtual target, every byte, order, number of bytes, end | The same |
| Private and I2C read | Start entry, every sent byte, end bit, end entry | The same |
| Acknowledge | Broadcast header and private or group write to an own address must be acknowledged. No acknowledge without a reason. A read is acknowledged only with a byte for that virtual target. | The same, and known answers to command codes: event enables, activity state, limits, SETDASA, SETNEWDA, GETPID, GETBCR, GETDCR, GETMWL, GETMRL |
| SDA drive enable | No drive in an address header without a request, in a received byte, after the end of the own part, in an HDR mode that the target does not have, and on an idle bus | The same, and no drive in an HDR header, in HDR write data and in an HDR message for another target |
| Broadcast code that goes to software | - | Code, data bytes, end |
| Settings after a command | - | Dynamic addresses (ENTDAA, SETDASA, SETNEWDA, SETAASA, RSTDAA), group addresses (SETGRPA, RSTGRPA), event enables (ENEC, DISEC), SETMWL, SETMRL |
| ENTDAA | - | Sent identity bits, loss of arbitration, assigned address, acknowledge |
| Replies | - | GETPID, GETBCR, GETDCR, GETMWL, bytes 1 and 2 of GETMRL, address byte of GETACCCR, and the end bit |
| Request | - | Header bits, loss of arbitration, mandatory byte, payload, result entry |
| HDR-DDR | - | Start entry, command, write data, read data, early end, underflow flag |
| HDR-BT | - | Start entry, command bytes, write data, read data, zero bytes in place of missing data |

### 3.2 Checks left out

The rule is DEC-050: the checker is silent where the bus and the ports do not give a certain answer. An item of this table is not covered by SM-08.

| ID | Not checked | Reason |
|---|---|---|
| NC-01 | Missing acknowledge of an HDR header | The engine may refuse a header for reasons that are not on a port, for example a message that is just being loaded. An acknowledge that is wrong is checked. |
| NC-02 | Missing acknowledge of a private read | The same reason. An acknowledge without data is checked. |
| NC-03 | Checksum and token values of HDR; the parity and checksum flags of the HDR end entry | The parity and CRC checkers of the target engines cover them. Their injected errors also change these flags. |
| NC-04 | Contents of GETSTATUS, GETCAPS, GETMXDS and the third byte of GETMRL, and the acknowledge of these codes and of RSTACT and ENDXFER | The values are not on the ports of the checker, or they change with the state of software |
| NC-05 | Missing acknowledge of the ENTDAA read header | A target without an address may refuse it for reasons of its own. An acknowledge without need is checked. |
| NC-06 | Early-load and underflow flags of an I2C read end entry | The bus does not show whether the next byte was loaded |
| NC-07 | Early end of an HDR-DDR message by the target, and preamble errors | They depend on ENDXFER settings that are not on a port. The message counts as lost. |
| NC-08 | Judgement of an HDR-BT write with a wrong checksum, or with a block that the controller ends early | See NC-03. The data entries are compared. |
| NC-09 | HDR-BT block length against `i_tx_len` | The engine cuts a message into blocks alone; the bytes are compared |
| NC-10 | Effect of the target reset pattern on the addresses | It depends on reset settings that are not on a port. The checker takes over the settings of the core until the next header. |
| NC-11 | Difference between the tags "data" and "last data" in HDR | The end entry is compared instead |
| NC-12 | Frame in which a setting changed, or in which the target was switched on; frame after a role change | The engine may use the old or the new value. The checker waits for the next STOP. |
| NC-13 | `i_mrl` and `i_mwl` before the first SETMRL or SETMWL of a frame | The start value comes from software |
| NC-14 | Number of the virtual target when one address hits more than one | More than one answer is right |
| NC-15 | Bits of an HDR element in which SDA moves in the same core cycle as SCL | See section 5.2, timing in HDR modes. The bits are masked, or the message counts as lost. |
| NC-16 | Parity error that only the engine reports | The engine has its own flag to software; the checker goes to LOST without an alarm |
| NC-17 | Sent bytes after the checker missed a part of a read | The copy of the transmit crossing counts again after the next drop of unsent bytes |

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Line sampler | function with instances `u_sync_scl`, `u_sync_sda`, `u_sync_oe` of `m_vlsit_afifo_cell_sync` | Synchronizes the three pins one by one and keeps the last two or three samples. Finds edges, START and STOP. START and STOP need SCL high in three samples. | Samples (2 + 3 + 3), events (4) | port group PINS | `reg_rise`, `reg_fall`, `reg_start`, `reg_stop`, `reg_sda`, `reg_oe` (Frame decoder and all others) |
| Frame decoder | function | State machine of section 7.1. Compares the address, finds the reasons for an acknowledge, counts bits and bytes, checks the pad enable, watches the settings. | State (3), counters (7), shift register (8), address hits, reasons (8) | port group CFG; Line sampler | Expected entries (Entry compare); sent byte (Sent byte check); segment (Reply check); HDR mode (HDR decoder) |
| Entry compare | function | Two queues of four entries: expected and core. Compares the heads when both have an entry. Measures how long one side waits. | 4 x 21 bits, 4 x 12 bits, wait counter (6) | Frame decoder; HDR decoder; port group TAPR | Compare and wait errors (Alarm and injection) |
| Sent byte check | function | Copy of the transmit crossing (eight bytes). Each byte that the target sent has to be the oldest byte of the copy. After the last byte the end bit has to be low. | 8 x 9 bits, pointers (8), last flag | Frame decoder; HDR decoder; port group TAPT | Byte and end errors (Alarm and injection) |
| Settings model | function, SM-08B | Changes its own copy of the settings from the decoded command and compares it with the core | Addresses (8 bits for each virtual target), groups (8 bits each), enables (3), limits (2 x 16) | Reply check; port group RES | Settings error (Alarm and injection) |
| Reply check | function, SM-08B | Classifies the command codes, checks address assignment, replies with a known value, and requests | Code class, bit counter (7), reply byte | Frame decoder; port group REQ | Setting changes (Settings model); reply errors (Alarm and injection) |
| HDR decoder | function, SM-08B | State machine of section 7.2. Collects both edges of SCL into elements and marks each bit as sure or unsure. | State (3), element bits with marks, entry queue (5 bytes) | Frame decoder | Expected entries (Entry compare); sent bytes (Sent byte check) |
| Alarm and injection | function | One pulse for each detected fault; uses an injected error once for each level of `i_inj` | Alarm, used flag | All checks; port group INJ | port group ALM |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_sfty_tgt](figures/m_i3c_sfty_tgt_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_sfty_tgt_block_diagram.drawio",
  "table_suffix": "M_I3C_SFTY_TGT",
  "layout": {
    "gap_h": 190,
    "gap_v": 140,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_sfty_tgt",
      "(m_i3c_sfty_tgt)"
    ],
    "block_label": [
      "u_sfty_tgt",
      "(m_i3c_sfty_tgt)"
    ],
    "block_row": [
      "m_i3c_sfty_tgt",
      "Independent bus checker of the target: decodes the bus again and compares it with the target core.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_sfty_tgt frame",
    "Independent bus checker of the target: decodes the bus again and compares it with the target core.",
    "Section 1"
  ],
  "frame_interfaces": [
    "PINS",
    "CFG",
    "TAPR",
    "TAPT",
    "RES",
    "REQ",
    "INJ",
    "ALM"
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
      "col": 0,
      "row_name": "Line sampler",
      "function": "Three synchronizers, edge, START and STOP detection.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "frm",
      "label": [
        "Frame decoder",
        "(function)"
      ],
      "width": 160,
      "row": 0,
      "col": 1,
      "row_name": "Frame decoder",
      "function": "State machine of the SDR frame, address compare, acknowledge and pad enable check.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "cmp",
      "label": [
        "Entry compare",
        "(function)"
      ],
      "width": 160,
      "row": 0,
      "col": 2,
      "row_name": "Entry compare",
      "function": "Queue of expected entries, queue of core entries, wait limit.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "alm",
      "label": [
        "Alarm and injection",
        "(function)"
      ],
      "width": 200,
      "row": 1,
      "col": 3,
      "row_name": "Alarm and injection",
      "function": "Collects the errors, uses an injected error once.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "stm",
      "label": [
        "Settings model",
        "(function)"
      ],
      "width": 200,
      "row": 2,
      "col": 0,
      "row_name": "Settings model (SM-08B)",
      "function": "Own copy of addresses, groups, enables and limits.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "hdr",
      "label": [
        "HDR decoder",
        "(function)"
      ],
      "width": 160,
      "row": 2,
      "col": 1,
      "row_name": "HDR decoder (SM-08B)",
      "function": "State machine of HDR-DDR and HDR-BT messages.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rep",
      "label": [
        "Reply check",
        "(function)"
      ],
      "width": 160,
      "row": 1,
      "col": 0,
      "row_name": "Reply check (SM-08B)",
      "function": "Address assignment, replies to command codes, requests.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "txc",
      "label": [
        "Sent byte check",
        "(function)"
      ],
      "width": 200,
      "row": 1,
      "col": 2,
      "row_name": "Sent byte check",
      "function": "Copy of the transmit crossing against the bytes on SDA.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "LINE",
      "src": "smp",
      "src_side": "R",
      "dst": "frm",
      "dst_side": "L"
    },
    {
      "id": "EXPS",
      "src": "frm",
      "src_side": "R",
      "dst": "cmp",
      "dst_side": "L"
    },
    {
      "id": "CERR",
      "src": "cmp",
      "src_side": "R",
      "dst": "alm",
      "dst_side": "T"
    },
    {
      "id": "SEG",
      "src": "frm",
      "src_side": "B",
      "dst": "rep",
      "dst_side": "T"
    },
    {
      "id": "ACT",
      "src": "rep",
      "src_side": "B",
      "dst": "stm",
      "dst_side": "T"
    },
    {
      "id": "HFRM",
      "src": "frm",
      "src_side": "B",
      "dst": "hdr",
      "dst_side": "T"
    },
    {
      "id": "SBYT",
      "src": "frm",
      "src_side": "B",
      "dst": "txc",
      "dst_side": "L"
    },
    {
      "id": "EXPH",
      "src": "hdr",
      "src_side": "R",
      "dst": "cmp",
      "dst_side": "B"
    },
    {
      "id": "TERR",
      "src": "txc",
      "src_side": "R",
      "dst": "alm",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "PINS",
      "block": "smp",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "PINS",
        "Pins, pad enable"
      ]
    },
    {
      "id": "CFG",
      "block": "frm",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFG",
        "Role, settings"
      ]
    },
    {
      "id": "TAPR",
      "block": "cmp",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "TAPR",
        "Receive tap"
      ]
    },
    {
      "id": "TAPT",
      "block": "txc",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "TAPT",
        "Transmit tap"
      ]
    },
    {
      "id": "RES",
      "block": "stm",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "RES",
        "Settings of the core"
      ]
    },
    {
      "id": "REQ",
      "block": "rep",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "REQ",
        "Request"
      ]
    },
    {
      "id": "INJ",
      "block": "alm",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "INJ",
        "Error injection"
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
        "Alarm"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "LINE",
      "name": "Line events",
      "category": "Internal",
      "active": "Line sampler starts",
      "signals": "Line sampler -> Frame decoder: reg_rise, reg_fall, reg_start, reg_stop, reg_sda, reg_oe"
    },
    {
      "id": "EXPS",
      "name": "Expected entries, SDR",
      "category": "Internal",
      "active": "Frame decoder starts",
      "signals": "Frame decoder -> Entry compare: w_a_exp_vld, w_a_exp_tag, w_a_exp_data"
    },
    {
      "id": "CERR",
      "name": "Compare errors",
      "category": "Internal",
      "active": "Entry compare starts",
      "signals": "Entry compare -> Alarm and injection: reg_cmp_err, reg_wait_err"
    },
    {
      "id": "SEG",
      "name": "Segment of a command",
      "category": "Internal",
      "active": "Frame decoder starts",
      "signals": "Frame decoder -> Reply check (SM-08B): reg_kind, reg_code, reg_sh, w_ack_rise"
    },
    {
      "id": "ACT",
      "name": "Setting changes",
      "category": "Internal",
      "active": "Reply check (SM-08B) starts",
      "signals": "Reply check (SM-08B) -> Settings model (SM-08B): reg_act_rstda, reg_act_aasa, reg_act_rstgrp, reg_act_event, reg_act_mwl, reg_act_mrl, reg_act_newda, reg_act_setgrp, w_daa_take"
    },
    {
      "id": "HFRM",
      "name": "HDR frame",
      "category": "Internal",
      "active": "Frame decoder starts",
      "signals": "Frame decoder -> HDR decoder (SM-08B): w_st_hdr, reg_mode, w_restart, w_exit"
    },
    {
      "id": "SBYT",
      "name": "Sent byte",
      "category": "Internal",
      "active": "Frame decoder starts",
      "signals": "Frame decoder -> Sent byte check: reg_byte_full, reg_sh"
    },
    {
      "id": "EXPH",
      "name": "Expected entries, HDR",
      "category": "Internal",
      "active": "HDR decoder (SM-08B) starts",
      "signals": "HDR decoder (SM-08B) -> Entry compare: w_b_exp_vld, w_b_exp"
    },
    {
      "id": "TERR",
      "name": "Sent byte errors",
      "category": "Internal",
      "active": "Sent byte check starts",
      "signals": "Sent byte check -> Alarm and injection: reg_txc_err, w_t_err"
    },
    {
      "id": "PINS",
      "name": "Pins and pad enable",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_pad_scl, i_pad_sda, i_tgt_sda_oe"
    },
    {
      "id": "CFG",
      "name": "Role and settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_role_sel, i_tgt_en, i_ent_on, i_ent_sa_vld, i_ent_sa, i_ent_pid, i_ent_bcr, i_ent_dcr, i_ent_nack_priv, i_ent_daa_ent, i_ent_daa_dasa, i_ent_daa_aasa, i_cfg_i2c_en, i_cfg_ddr_en, i_cfg_bt_en, i_cfg_ver_eff"
    },
    {
      "id": "TAPR",
      "name": "Receive tap",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tap_rx_pop, i_tap_rx_entry, i_tap_evt"
    },
    {
      "id": "TAPT",
      "name": "Transmit tap",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tap_tx_wr, i_tap_tx_byte, i_tap_tx_flush, i_tx_vt, i_tx_len"
    },
    {
      "id": "RES",
      "name": "Settings that the core holds",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_da_vld, i_da, i_grp_vld, i_grp, i_ibi_on, i_crr_on, i_hj_on, i_mrl, i_mwl"
    },
    {
      "id": "REQ",
      "name": "Request of the core",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_req_pend, i_req_type, i_req_vt, i_req_mdb_en, i_req_mdb, i_req_plen, i_req_data"
    },
    {
      "id": "INJ",
      "name": "Error injection",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_inj, i_inj_grp; out: o_inj_done"
    },
    {
      "id": "ALM",
      "name": "Alarm",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_err"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn. The blocks marked SM-08B exist only with PARA_FULL = 1. Not drawn: the error flag w_b_err of these blocks to Alarm and injection.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_sfty_tgt. Source: `figures/m_i3c_sfty_tgt_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

Settings model, Reply check and HDR decoder exist only with `PARA_FULL` = 1. Two connections are not drawn: the error flag `w_b_err` of these three blocks goes to Alarm and injection, and the bytes that the target sent in HDR go from the HDR decoder to Sent byte check.

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_pad_scl` | input | 1 | level | Asynchronous | 1 | SCL pin | Parent `i_pad_scl` |
| `i_pad_sda` | input | 1 | level | Asynchronous | 1 | SDA pin | Parent `i_pad_sda` |
| `i_tgt_sda_oe` | input | 1 | level | Asynchronous | 0 | SDA drive enable of the target, before the pad logic | u_pad `i_tgt_sda_oe` |
| `i_role_sel` | input | 1 | level | CLK-CORE | 0 | 1: the controller role drives the pads | u_pad `i_role_sel` |
| `i_tgt_en` | input | 1 | level | CLK-CORE | 0 | The target follows the bus | u_tgt_core `o_tgt_en` |
| `i_tap_rx_pop` | input | 1 | pulse | CLK-CORE | 0 | The core takes an entry | u_tgt_core `o_tap_rx_pop` |
| `i_tap_rx_entry` | input | 12 | data, valid with i_tap_rx_pop | CLK-CORE | 0 | Entry {tag, byte} | u_tgt_core `o_tap_rx_entry` |
| `i_tap_tx_wr` | input | 1 | pulse | CLK-CORE | 0 | The core writes a byte to send | u_tgt_core `o_tap_tx_wr` |
| `i_tap_tx_byte` | input | 9 | data, valid with i_tap_tx_wr | CLK-CORE | 0 | Byte {last, data} | u_tgt_core `o_tap_tx_byte` |
| `i_tap_tx_flush` | input | 1 | pulse | CLK-CORE | 0 | The core drops all unsent bytes | u_tgt_core `o_tap_tx_flush` |
| `i_tap_evt` | input | 12 | pulse | CLK-CORE | 0 | Event pulses: 1 STOP, 2 target reset pattern, 3 HDR exit, 4 parity error | u_tgt_core `o_tap_evt` |
| `i_tx_vt` | input | 2 | level | CLK-CORE | 0 | Virtual target of the message to send | u_tgt_core `o_tx_vt` |
| `i_tx_len` | input | 16 | level | CLK-CORE | 0 | Length of the message to send | u_tgt_core `o_tx_len` |
| `i_ent_on` | input | 4 | static | CLK-CORE | Workbook | Virtual target is used | u_tgt_core `o_ent_on` |
| `i_ent_sa_vld` | input | 4 | static | CLK-CORE | Workbook | Static address is valid | u_tgt_core `o_ent_sa_vld` |
| `i_ent_sa` | input | 4 x 7 | static | CLK-CORE | Workbook | Static address | u_tgt_core `o_ent_sa` |
| `i_ent_pid` | input | 4 x 48 | static | CLK-CORE | Workbook | Provisioned ID | u_tgt_core `o_ent_pid` |
| `i_ent_bcr` | input | 4 x 8 | static | CLK-CORE | Workbook | Bus characteristics | u_tgt_core `o_ent_bcr` |
| `i_ent_dcr` | input | 4 x 8 | static | CLK-CORE | Workbook | Device characteristics | u_tgt_core `o_ent_dcr` |
| `i_ent_nack_priv` | input | 1 | level | CLK-CORE | 0 | Refuse private messages | u_tgt_core `o_ent_nack_priv` |
| `i_ent_daa_ent` | input | 1 | static | CLK-CORE | 1 | Address assignment by ENTDAA is allowed | u_tgt_core `o_ent_daa_ent` |
| `i_ent_daa_dasa` | input | 1 | static | CLK-CORE | 1 | Address assignment by SETDASA is allowed | u_tgt_core `o_ent_daa_dasa` |
| `i_ent_daa_aasa` | input | 1 | static | CLK-CORE | 1 | Address assignment by SETAASA is allowed | u_tgt_core `o_ent_daa_aasa` |
| `i_cfg_i2c_en` | input | 1 | static | CLK-CORE | 0 | I2C messages to the static address | u_csr `o_i3c_t_ctrl_i2c_en` |
| `i_cfg_ddr_en` | input | 1 | static | CLK-CORE | 0 | HDR-DDR is on | Parent, target HDR-DDR enable |
| `i_cfg_bt_en` | input | 1 | static | CLK-CORE | 0 | HDR-BT is on | Parent, target HDR-BT enable |
| `i_cfg_ver_eff` | input | 2 | static | CLK-CORE | Workbook | Protocol version in use. It decides which command codes are known | Parent `w_ver_eff` |
| `i_da_vld` | input | 4 | level | CLK-CORE | 0 | Dynamic address is valid | u_tgt_core `o_csr_da_vld` |
| `i_da` | input | 4 x 7 | level | CLK-CORE | 0 | Dynamic address | u_tgt_core `o_csr_da` |
| `i_grp_vld` | input | 16 | level | CLK-CORE | 0 | Group address is valid; entry = target x groups + group | u_tgt_core `o_csr_grp_vld` |
| `i_grp` | input | 16 x 7 | level | CLK-CORE | 0 | Group address | u_tgt_core `o_csr_grp` |
| `i_ibi_on` | input | 1 | level | CLK-CORE | 1 | Interrupts are enabled by the controller | u_tgt_core `o_csr_ibi_on` |
| `i_crr_on` | input | 1 | level | CLK-CORE | 1 | Role requests are enabled by the controller | u_tgt_core `o_csr_crr_on` |
| `i_hj_on` | input | 1 | level | CLK-CORE | 1 | Hot-Join is enabled by the controller | u_tgt_core `o_csr_hj_on` |
| `i_mrl` | input | 16 | level | CLK-CORE | Workbook | Read length limit | u_tgt_core `o_csr_mrl` |
| `i_mwl` | input | 16 | level | CLK-CORE | Workbook | Write length limit | u_tgt_core `o_csr_mwl` |
| `i_req_pend` | input | 1 | level | CLK-CORE | 0 | A request waits for its answer | u_tgt_core `o_req_pend` |
| `i_req_type` | input | 2 | level | CLK-CORE | 0 | 0 interrupt, 1 controller role, 2 Hot-Join | u_tgt_core `o_req_type` |
| `i_req_vt` | input | 2 | level | CLK-CORE | 0 | Virtual target of the request | u_tgt_core `o_req_vt` |
| `i_req_mdb_en` | input | 1 | level | CLK-CORE | 0 | A mandatory byte is sent | u_tgt_core `o_req_mdb_en` |
| `i_req_mdb` | input | 8 | level | CLK-CORE | 0 | Mandatory byte | u_tgt_core `o_req_mdb` |
| `i_req_plen` | input | 3 | level | CLK-CORE | 0 | Number of payload bytes | u_tgt_core `o_req_plen` |
| `i_req_data` | input | 32 | level | CLK-CORE | 0 | Payload | u_tgt_core `o_req_data` |
| `i_inj` | input | 1 | level | CLK-CORE | 0 | Use one injected error | u_sfty_mon |
| `i_inj_grp` | input | 4 | level | CLK-CORE | 0 | Kind of check: 0 received byte, 1 sent byte, 2 acknowledge, 3 setting | u_sfty_mon |
| `o_inj_done` | output | 1 | pulse | CLK-CORE | 0 | The injected error was used | u_sfty_mon |
| `o_err` | output | 1 | pulse | CLK-CORE | 0 | Alarm | u_sfty_mon |

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| PINS, Pins and pad enable | `i_pad_scl`, `i_pad_sda`, `i_tgt_sda_oe` | Peer | Asynchronous levels, one synchronizer for each |
| CFG, Role and settings | `i_role_sel`, `i_tgt_en`, `i_ent_*`, `i_cfg_*` | Peer | Levels. A change during a frame ends the checks of that frame. |
| TAPR, Receive tap | `i_tap_rx_pop`, `i_tap_rx_entry`, `i_tap_evt` | Peer | One pulse for each entry or event |
| TAPT, Transmit tap | `i_tap_tx_wr`, `i_tap_tx_byte`, `i_tap_tx_flush`, `i_tx_vt`, `i_tx_len` | Peer | One pulse for each byte or drop |
| RES, Settings that the core holds | `i_da_vld`, `i_da`, `i_grp_vld`, `i_grp`, `i_ibi_on`, `i_crr_on`, `i_hj_on`, `i_mrl`, `i_mwl` | Peer | Levels |
| REQ, Request of the core | `i_req_*` | Peer | Levels, stable while `i_req_pend` is 1 |
| INJ, Error injection | `i_inj`, `i_inj_grp`, `o_inj_done` | Peer | Level until `o_inj_done`; it has to go to 0 before the next use |
| ALM, Alarm | `o_err` | This module | One-cycle pulse |

- **Order, not cycle:** the decoder and the core reach the same byte at different times. The core gets it 2 to 3 cycles after the SCL edge through its pointer synchronizer, and can hold it for up to 5 more cycles while it closes a word. The decoder has it 3 to 5 cycles after the edge. Both sides write into a queue, and only the order is compared.
- **SDR at 200 MHz and 12.5 MHz SCL:** one SCL period is 16 cycles and a half period is at least 6 cycles, so each edge is seen. One byte takes 144 cycles. The wait limit of 63 cycles is longer than the largest difference of the two sides and shorter than a byte.
- **SDR data:** SDA is stable for the whole high phase, so the sample of the SCL rise is right also when one synchronizer is one cycle late. The own drive is taken from two cycles before the edge.
- **HDR modes:** data change at every SCL edge. The controller has to hold SDA for only 3 ns after an edge, which can be less than one core cycle. The decoder therefore takes the sample before the edge and compares it with the sample at the edge. If they are equal the bit is sure. If not, the bit is unsure: with one unsure bit at most in each parity class a good parity proves the value; otherwise the bits are masked or the message counts as lost. This costs coverage at a low core clock instead of giving a false alarm.
- **HDR entries:** the engine needs further SCL edges to pass an entry on. The wait limit counts SCL rises there. After a restart pattern the queues are emptied 31 cycles later, before the first entry of the next message. When the message after the restart is already lost at that time, its entries are dropped until the next restart or START. Entries that were decoded before a loss are still compared; the drop starts after them.
- **Core clock:** the core clock has to run while the target follows the bus. When software stops it, bit 5 of `i3c_sfty_en` has to be 0.

### 5.3 As-built ports

The port table 5.1 has every port of the RTL. The port `i_cfg_ver_eff` and the parameter `PARA_MAX_VER` give the protocol version in use. Some command codes exist only from a certain version, so the checker needs it.

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; both outputs are 0 |
| `PARA_FULL` | 1 | 0, 1 | 0 builds SM-08A only |
| `PARA_MAX_VER` | 2 | 0 to 2 | Limits `i_cfg_ver_eff`, as in `m_i3c_tgt_ccc` |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Check of the role change reply |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | 0: the target only waits out HDR-DDR |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | 0: the target only waits out HDR-BT |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Address comparators and models |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Group comparators and models for each virtual target |

The port list does not change with a parameter.

## 7. FSMs

### 7.1 Checker frame decoder

Follows the SDR frame on the bus. Clock CLK-CORE.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_TCHK_IDLE | No frame | None | ADDR: `w_start` |
| ENUM_ST_TCHK_ADDR | Takes the eight header bits | Address compare; no drive without a request | ACK: `w_bit_last` |
| ENUM_ST_TCHK_ACK | Judges the ninth bit | Acknowledge error, start entry | WR: `w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_WR)`<br>RD: `w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_RD)`<br>HDR: `w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_HDR)`<br>SKIP: `w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_SKIP)` |
| ENUM_ST_TCHK_WR | Receives bytes for this target | Expected data entries; no drive | SKIP: `w_bit_t && (w_wr_state == ENUM_ST_TCHK_SKIP)`<br>HDR: `w_bit_t && (w_wr_state == ENUM_ST_TCHK_HDR)` |
| ENUM_ST_TCHK_RD | Follows bytes that this target sends | Sent bytes, end entry | SKIP: `w_rd_none \|\| w_i2c_unf` |
| ENUM_ST_TCHK_SKIP | Rest of the frame is not for this target | No drive | By the rules below |
| ENUM_ST_TCHK_HDR | The bus is in an HDR mode, or the target waits for the exit pattern after an unsafe header | Section 7.2 | SKIP: `w_exit` |
| ENUM_ST_TCHK_LOST | The checker cannot follow the frame | All checks off | IDLE: `i_tap_evt[1]` |

From any state, in this order: to ENUM_ST_TCHK_LOST with `i_role_sel || (i_tgt_en && w_lost)`; to ENUM_ST_TCHK_IDLE with `!i_role_sel && (!i_tgt_en || (!w_lost && w_stop))`; to ENUM_ST_TCHK_ADDR with `!i_role_sel && i_tgt_en && !w_lost && !w_stop && w_start`. `w_start` and `w_stop` are 0 in the states HDR and LOST. LOST is left with the STOP event of the core, or when the target is switched off.

![FSM state diagram: Checker frame decoder](figures/i3c_fsm_tchk.svg)

```json
{
  "page_name": "FSM_TCHK",
  "out_name": "i3c_fsm_tchk.drawio",
  "function": "Checker frame decoder",
  "initial": "ENUM_ST_TCHK_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_TCHK_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_ADDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_ACK",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_WR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_RD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_SKIP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_HDR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCHK_LOST",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_TCHK_IDLE",
      "dst": "ENUM_ST_TCHK_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_ADDR",
      "dst": "ENUM_ST_TCHK_ADDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_ACK",
      "dst": "ENUM_ST_TCHK_ACK",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_WR",
      "dst": "ENUM_ST_TCHK_WR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_RD",
      "dst": "ENUM_ST_TCHK_RD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_SKIP",
      "dst": "ENUM_ST_TCHK_SKIP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_HDR",
      "dst": "ENUM_ST_TCHK_HDR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_LOST",
      "dst": "ENUM_ST_TCHK_LOST",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCHK_IDLE",
      "dst": "ENUM_ST_TCHK_ADDR",
      "label": "START",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_ADDR",
      "dst": "ENUM_ST_TCHK_ACK",
      "label": "8 bits",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_ACK",
      "dst": "ENUM_ST_TCHK_WR",
      "label": "write or command",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_ACK",
      "dst": "ENUM_ST_TCHK_RD",
      "label": "read",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_ACK",
      "dst": "ENUM_ST_TCHK_SKIP",
      "label": "no acknowledge",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_ACK",
      "dst": "ENUM_ST_TCHK_HDR",
      "label": "unsafe header",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_WR",
      "dst": "ENUM_ST_TCHK_SKIP",
      "label": "parity error",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_WR",
      "dst": "ENUM_ST_TCHK_HDR",
      "label": "HDR entry",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_RD",
      "dst": "ENUM_ST_TCHK_SKIP",
      "label": "read ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_HDR",
      "dst": "ENUM_ST_TCHK_SKIP",
      "label": "exit pattern",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCHK_LOST",
      "dst": "ENUM_ST_TCHK_IDLE",
      "label": "STOP of the core",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "START",
      "expression": "w_start"
    },
    {
      "label": "8 bits",
      "expression": "w_bit_last"
    },
    {
      "label": "write or command",
      "expression": "w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_WR)"
    },
    {
      "label": "read",
      "expression": "w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_RD)"
    },
    {
      "label": "no acknowledge",
      "expression": "w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_SKIP)"
    },
    {
      "label": "unsafe header",
      "expression": "w_ack_rise && (reg_ack_state == ENUM_ST_TCHK_HDR)"
    },
    {
      "label": "parity error",
      "expression": "w_bit_t && (w_wr_state == ENUM_ST_TCHK_SKIP)"
    },
    {
      "label": "HDR entry",
      "expression": "w_bit_t && (w_wr_state == ENUM_ST_TCHK_HDR)"
    },
    {
      "label": "read ended",
      "expression": "w_rd_none || w_i2c_unf"
    },
    {
      "label": "exit pattern",
      "expression": "w_exit"
    },
    {
      "label": "STOP of the core",
      "expression": "i_tap_evt[1]"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_TCHK_IDLE": [
        300,
        300
      ],
      "ENUM_ST_TCHK_ADDR": [
        806,
        300
      ],
      "ENUM_ST_TCHK_ACK": [
        1312,
        300
      ],
      "ENUM_ST_TCHK_WR": [
        1940,
        700
      ],
      "ENUM_ST_TCHK_RD": [
        1200,
        960
      ],
      "ENUM_ST_TCHK_SKIP": [
        1900,
        1300
      ],
      "ENUM_ST_TCHK_HDR": [
        2700,
        300
      ],
      "ENUM_ST_TCHK_LOST": [
        300,
        760
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TCHK_LOST",
      "expression": "i_role_sel || (i_tgt_en && w_lost)",
      "note": "The controller role has the pads, or the checker cannot follow the frame."
    },
    {
      "id": "G2",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TCHK_IDLE",
      "expression": "!i_role_sel && (!i_tgt_en || (!w_lost && w_stop))",
      "note": "Target off, or STOP on the bus."
    },
    {
      "id": "G3",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TCHK_ADDR",
      "expression": "!i_role_sel && i_tgt_en && !w_lost && !w_stop && w_start",
      "note": "START or repeated START."
    }
  ]
}
```

*Figure 7-1. FSM state diagram: Checker frame decoder. Source: `figures/i3c_fsm_tchk.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

### 7.2 Checker HDR decoder

Splits an HDR message into elements. It exists only with `PARA_FULL` = 1. Clock CLK-CORE. `reg_h_done` marks the last SCL edge of an element, and `w_done_state` is the decision from its bits.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_HCHK_SKIP | No message, or not for this target, or lost | No drive for another target | PRE: `w_h_init && !w_bt`<br>HEAD: `w_h_init && w_bt` |
| ENUM_ST_HCHK_PRE | Two preamble bits of HDR-DDR | End entry | HEAD: `reg_h_done && (w_done_state == ENUM_ST_HCHK_HEAD)`<br>PAY: `reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)` |
| ENUM_ST_HCHK_HEAD | Command word, or header block | Address compare | TURN: `reg_h_done && (w_done_state == ENUM_ST_HCHK_TURN)` |
| ENUM_ST_HCHK_TURN | Accept bit of the target | Start entry; accept without a reason is an error | PAY: `reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)`<br>CTL: `reg_h_done && (w_done_state == ENUM_ST_HCHK_CTL)` |
| ENUM_ST_HCHK_PAY | Data word, or 32 bytes of a block | Data entries or sent bytes | PRE: `reg_h_done && (w_done_state == ENUM_ST_HCHK_PRE)`<br>CTL: `reg_h_done && (w_done_state == ENUM_ST_HCHK_CTL)` |
| ENUM_ST_HCHK_CTL | Control byte of an HDR-BT block | Block length, end entry | PAY: `reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)` |

From any state, in this order: to ENUM_ST_HCHK_SKIP with `!w_h_on || w_restart_amb`; to ENUM_ST_HCHK_PRE or ENUM_ST_HCHK_HEAD with `w_h_init`, by `w_bt`; to ENUM_ST_HCHK_SKIP with `w_turn && !w_turn_ok`; to ENUM_ST_HCHK_SKIP with `reg_h_done && (w_done_state == ENUM_ST_HCHK_SKIP)`. The last rule covers the end of a message, a wrong header and a message that the checker lost.

![FSM state diagram: Checker HDR decoder](figures/i3c_fsm_hchk.svg)

```json
{
  "page_name": "FSM_HCHK",
  "out_name": "i3c_fsm_hchk.drawio",
  "function": "Checker HDR decoder",
  "initial": "ENUM_ST_HCHK_SKIP",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_HCHK_SKIP",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_HCHK_PRE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_HCHK_HEAD",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_HCHK_TURN",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_HCHK_PAY",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_HCHK_CTL",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_HCHK_SKIP",
      "dst": "ENUM_ST_HCHK_SKIP",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_PRE",
      "dst": "ENUM_ST_HCHK_PRE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_HEAD",
      "dst": "ENUM_ST_HCHK_HEAD",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_TURN",
      "dst": "ENUM_ST_HCHK_TURN",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_PAY",
      "dst": "ENUM_ST_HCHK_PAY",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_CTL",
      "dst": "ENUM_ST_HCHK_CTL",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_SKIP",
      "dst": "ENUM_ST_HCHK_PRE",
      "label": "DDR message",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_SKIP",
      "dst": "ENUM_ST_HCHK_HEAD",
      "label": "BT message",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_PRE",
      "dst": "ENUM_ST_HCHK_HEAD",
      "label": "first preamble",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_PRE",
      "dst": "ENUM_ST_HCHK_PAY",
      "label": "next word",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_HEAD",
      "dst": "ENUM_ST_HCHK_TURN",
      "label": "header right",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_TURN",
      "dst": "ENUM_ST_HCHK_PAY",
      "label": "accepted, DDR",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_TURN",
      "dst": "ENUM_ST_HCHK_CTL",
      "label": "accepted, BT",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_HCHK_PAY",
      "dst": "ENUM_ST_HCHK_PRE",
      "label": "word done",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_PAY",
      "dst": "ENUM_ST_HCHK_CTL",
      "label": "block done",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_HCHK_CTL",
      "dst": "ENUM_ST_HCHK_PAY",
      "label": "next block",
      "route_type": "curved"
    }
  ],
  "condition_aliases": [
    {
      "label": "DDR message",
      "expression": "w_h_init && !w_bt"
    },
    {
      "label": "BT message",
      "expression": "w_h_init && w_bt"
    },
    {
      "label": "first preamble",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_HEAD)"
    },
    {
      "label": "next word",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)"
    },
    {
      "label": "header right",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_TURN)"
    },
    {
      "label": "accepted, DDR",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)"
    },
    {
      "label": "accepted, BT",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_CTL)"
    },
    {
      "label": "word done",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_PRE)"
    },
    {
      "label": "block done",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_CTL)"
    },
    {
      "label": "next block",
      "expression": "reg_h_done && (w_done_state == ENUM_ST_HCHK_PAY)"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_HCHK_SKIP": [
        300,
        300
      ],
      "ENUM_ST_HCHK_HEAD": [
        1000,
        300
      ],
      "ENUM_ST_HCHK_TURN": [
        1700,
        300
      ],
      "ENUM_ST_HCHK_PRE": [
        650,
        900
      ],
      "ENUM_ST_HCHK_PAY": [
        1350,
        900
      ],
      "ENUM_ST_HCHK_CTL": [
        2050,
        900
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_HCHK_SKIP",
      "expression": "!w_h_on || w_restart_amb",
      "note": "No HDR mode that the target has, or a restart that is not certain."
    },
    {
      "id": "G2",
      "source": "ANY STATE",
      "destination": "ENUM_ST_HCHK_PRE",
      "expression": "w_h_on && !w_restart_amb && w_h_init && !w_bt",
      "note": "Restart pattern or entry, HDR-DDR."
    },
    {
      "id": "G3",
      "source": "ANY STATE",
      "destination": "ENUM_ST_HCHK_HEAD",
      "expression": "w_h_on && !w_restart_amb && w_h_init && w_bt",
      "note": "Restart pattern or entry, HDR-BT."
    },
    {
      "id": "G4",
      "source": "ANY STATE",
      "destination": "ENUM_ST_HCHK_SKIP",
      "expression": "w_h_on && !w_restart_amb && !w_h_init && ((w_turn && !w_turn_ok) || (!(w_turn && !w_turn_ok) && reg_h_done && (w_done_state == ENUM_ST_HCHK_SKIP)))",
      "note": "Not accepted, message ended, wrong header, or lost."
    }
  ]
}
```

*Figure 7-2. FSM state diagram: Checker HDR decoder. Source: `figures/i3c_fsm_hchk.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: received byte, both sides agree | SCL, reg_rise, reg_exp_we, w_exp_av, i_tap_rx_pop, i_tap_rx_entry, w_tap_av, w_pair, reg_cmp_vld, o_err | [MWF-01](figures/i3c_sfty_tgt_wf_rx.svg) |
| MWF-02 | MFN-02 | error: the core loses a byte | reg_exp_we, w_exp_av, i_tap_rx_pop, reg_wait, reg_wait_err, o_err, frame decoder | [MWF-02](figures/i3c_sfty_tgt_wf_lostbyte.svg) |
| MWF-03 | MFN-04 | error: private write without its acknowledge | SCL, i_tgt_sda_oe, reg_h_wr, reg_rise, w_ack_rise, reg_ack_err, reg_step_err, o_err, frame decoder | [MWF-03](figures/i3c_sfty_tgt_wf_ack.svg) |

![MWF-01: received byte, both sides agree](figures/i3c_sfty_tgt_wf_rx.svg)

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
      "Bus",
      {
        "name": "SCL",
        "wave": "01........."
      }
    ],
    [
      "Bus",
      {
        "name": "reg_rise (parity bit)",
        "wave": "0..10......"
      }
    ],
    [
      "Expected",
      {
        "name": "reg_exp_we",
        "wave": "0...10....."
      }
    ],
    [
      "Expected",
      {
        "name": "w_exp_av",
        "wave": "0....1..0.."
      }
    ],
    [
      "Core",
      {
        "name": "i_tap_rx_pop",
        "wave": "0.....10..."
      }
    ],
    [
      "Core",
      {
        "name": "i_tap_rx_entry",
        "wave": "x.....=x...",
        "data": [
          "B3"
        ]
      }
    ],
    [
      "Core",
      {
        "name": "w_tap_av",
        "wave": "0......10.."
      }
    ],
    [
      "Compare",
      {
        "name": "w_pair",
        "wave": "0......10.."
      }
    ],
    [
      "Compare",
      {
        "name": "reg_cmp_vld",
        "wave": "0.......10."
      }
    ],
    [
      "Alarm",
      {
        "name": "o_err",
        "wave": "0.........."
      }
    ]
  ],
  "head": {
    "text": "MWF-01: received byte, both sides agree"
  },
  "foot": {
    "text": "One cell is one clock cycle. The order of the two entries can be the other way round."
  },
  "config": {
    "hscale": 1
  }
}
```

![MWF-02: the core loses a byte](figures/i3c_sfty_tgt_wf_lostbyte.svg)

```wavedrom
{
  "signal": [
    [
      "Clock",
      {
        "name": "i_clk_core",
        "wave": "p...|......"
      }
    ],
    [
      "Expected",
      {
        "name": "reg_exp_we",
        "wave": "010.|......"
      }
    ],
    [
      "Expected",
      {
        "name": "w_exp_av",
        "wave": "0.1.|..0..."
      }
    ],
    [
      "Core",
      {
        "name": "i_tap_rx_pop",
        "wave": "0...|......"
      }
    ],
    [
      "Compare",
      {
        "name": "reg_wait",
        "wave": "=..=|=.=...",
        "data": [
          "0",
          "1",
          "63",
          "0"
        ]
      }
    ],
    [
      "Compare",
      {
        "name": "reg_wait_err",
        "wave": "0...|.10..."
      }
    ],
    [
      "Alarm",
      {
        "name": "o_err",
        "wave": "0...|..10.."
      }
    ],
    [
      "State",
      {
        "name": "frame decoder",
        "wave": "=...|..=...",
        "data": [
          "WR",
          "LOST"
        ]
      }
    ]
  ],
  "head": {
    "text": "MWF-02: the core loses a byte"
  },
  "foot": {
    "text": "The wait counter is cut out of the figure. The alarm comes 63 cycles after the expected entry, plus the output stages."
  },
  "config": {
    "hscale": 1
  }
}
```

![MWF-03: private write without its acknowledge](figures/i3c_sfty_tgt_wf_ack.svg)

```wavedrom
{
  "signal": [
    [
      "Clock",
      {
        "name": "i_clk_core",
        "wave": "p........."
      }
    ],
    [
      "Bus",
      {
        "name": "SCL",
        "wave": "0.1......."
      }
    ],
    [
      "Pad",
      {
        "name": "i_tgt_sda_oe",
        "wave": "0........."
      }
    ],
    [
      "Decoder",
      {
        "name": "reg_h_wr",
        "wave": "1........."
      }
    ],
    [
      "Decoder",
      {
        "name": "reg_rise",
        "wave": "0...10...."
      }
    ],
    [
      "Decoder",
      {
        "name": "w_ack_rise",
        "wave": "0....10..."
      }
    ],
    [
      "Decoder",
      {
        "name": "reg_ack_err",
        "wave": "0....10..."
      }
    ],
    [
      "Alarm",
      {
        "name": "reg_step_err",
        "wave": "0.....10.."
      }
    ],
    [
      "Alarm",
      {
        "name": "o_err",
        "wave": "0......10."
      }
    ],
    [
      "State",
      {
        "name": "frame decoder",
        "wave": "=.....==..",
        "data": [
          "ACK",
          "SKIP",
          "LOST"
        ]
      }
    ]
  ],
  "head": {
    "text": "MWF-03: private write without its acknowledge"
  },
  "foot": {
    "text": "Without the fault the pad enable is 1 before the SCL rise of the ninth bit."
  },
  "config": {
    "hscale": 1
  }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_sfty_en`, `i3c_sfty_sts.chk` | as in the workbook | Switch and status of the alarm, both in m_i3c_sfty_mon |
| `i3c_sfty_inj` | as in the workbook | Kind of check (`grp`) for an injected error, through m_i3c_sfty_mon |
| `i3c_t_ctrl`, `i3c_t_addr`, `i3c_t_grp` | as in the workbook | Settings and addresses, through m_i3c_tgt_core |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | 16 gates with `PARA_FULL` = 1, from the state of the frame decoder through the acknowledge decision to the expected entry; 14 with `PARA_FULL` = 0. Generic netlist of Yosys, not a library. | One gate above the target. Accepted: the limit of the IP allows 16. |

Area estimate from the same generic netlist at the default parameters: about 910 flops and 3970 generic gates with `PARA_FULL` = 1, about 480 flops and 1400 generic gates with `PARA_FULL` = 0. No target library was used. Power was not measured.

## 11. Reset, errors and corner cases

- Reset puts the samples to the idle level of the lines, so the release of reset is not a START.
- **Alarm:** `o_err` is a pulse. The frame decoder goes to LOST at the same time, so one fault gives one alarm and not a chain of them.
- **Repeated START, STOP inside a byte:** the bit counter starts again and the cut byte makes no expected entry, as in the engine.
- **Early end of a read by the controller:** the bytes that were sent are compared; the core drops the rest and the copy follows with the same pulse.
- **Refused header, address of another target:** no entry is expected and SDA must not be driven.
- **Overflow of the receive queue:** the taps are in front of the queue of the core, so a full queue changes nothing for the checker.
- **Dropped transmit message:** `i_tap_tx_flush` empties the copy.
- **Target switched off or on, setting changed in a frame:** the frame is not checked (NC-12). After the switch-on the settings have to be stable for 15 cycles before a START.
- **Lost arbitration of a request:** after the lost bit SDA must not be driven, and a result entry "lost" is expected. A request that starts in the same moment as a header of the controller can join or not; such a header is judged as unsure.
- **ENTDAA:** the identity bits are checked against the drive enable, and stop after the first lost bit.
- **HDR exit and target reset pattern:** the falling edges of SDA are counted while SCL is low. An edge near an SCL edge can belong to either side; a restart is then unsure and the message counts as lost.
- **Error reported by the engine itself:** a parity or checksum error has its own flag for software. If only the engine saw it, the checker goes to LOST without an alarm, because the parity and CRC checkers of the engines are a mechanism of their own.
- **Shared parts:** the pins, the core clock and the reset are common to the engine and the checker. Other mechanisms have to cover them.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 to MFN-05, fault-free | Simulation of the target tests with an independent controller model; core clock 200 MHz to 600 MHz, random synchronizer delay | `o_err` stays 0 |
| MFN-01 | Simulation with a forced fault | Changed byte, changed start or end entry at the receive tap: alarm |
| MFN-02 | Simulation with a forced fault | Removed or doubled entry: alarm |
| MFN-03 | Simulation with a forced fault | Changed byte or last flag at the transmit tap: alarm |
| MFN-04 | Simulation with a forced fault | Pad enable stuck at 0 or 1: alarm |
| MFN-05 | Simulation with a forced fault | Changed address, group, enable or limit: alarm with `PARA_FULL` = 1 |
| MFN-06 | Simulation | Each kind gives one `o_inj_done` and one alarm |
| Corner cases of section 11 | Simulation | Each statement holds |

The table is the plan for the IP environment. The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates from a generic netlist; confirm them by synthesis when a library is chosen | IP owner | Open |
| MOI-02 | The checks left out in section 3.2 lower the coverage of SM-08; use them in the safety analysis | IP owner | Open |
