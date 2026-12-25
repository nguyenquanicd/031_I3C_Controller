---
module: "m_i3c_tgt_ccc"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M08. m_i3c_tgt_ccc module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_tgt_ccc.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_tgt_ccc` |
| Parent and instance names | m_i3c_top / u_tgt_ccc |
| Purpose | Decodes common command codes, answers direct reads and holds the dynamic and group addresses. |
| TOP requirements implemented | REQ-FUNC-004, REQ-FUNC-008, REQ-FUNC-009 |
| Clock and reset domains | CLK-SCL, `i_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Command set of the effective version | `PARA_MAX_VER`, `i3c_config.ver_eff` | REQ-FUNC-009 |
| MF-02 | ENTDAA, SETDASA, SETAASA, SETNEWDA | Always | REQ-FUNC-004 |
| MF-03 | Group addresses | `PARA_GRP_NUM` above 0 | REQ-FUNC-008 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Take an address | ENTDAA won and correct parity | `o_dyn_addr` valid | Next SCL falling edge | REQ-FUNC-004 |
| MFN-02 | Refuse an address | Wrong parity | No acknowledge | Same SCL edge | REQ-FUNC-004 |
| MFN-03 | Change a setting | Command with data | `o_ccc_state` changes | Last bit of the data | REQ-FUNC-004 |
| MFN-04 | Answer a read | Direct GET command | Reply bytes | One byte early | REQ-FUNC-004 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Assignment shifter | function | Sends the 64 identification bits with arbitration, then receives address and parity. | Shift register (64), lost flag | `w_daa_run` (CCC engine); port group CFGC | `w_daa_lost`, `w_da_par_ok` (CCC engine) |
| Code decoder | function | Keeps the command code and the defining byte and checks them against the version. | Code (8), defining byte (8) | port group CIN; port group CLKS | `w_is_direct`, `w_is_bcast`, `w_need_defb`, `w_has_param` (CCC engine) |
| CCC engine | function | State machine of the command (section 7). | State (3), byte count (3) | `w_daa_lost`, `w_da_par_ok` (Assignment shifter); `w_is_direct`, `w_is_bcast`, `w_need_defb`, `w_has_param` (Code decoder) | `w_daa_run` (Assignment shifter); `w_reply_sel`, `w_reply_idx` (Reply select); `w_upd_en`, `w_upd_sel` (Address and state) |
| Reply select | function | Selects the reply byte from identity, limits, status and capabilities, one byte early. | Reply byte (9) | `w_reply_sel`, `w_reply_idx` (CCC engine) | port group COUT |
| Address and state | function | Holds addresses, length limits, enables, activity state and the reset action. | Dynamic (4 x 8), group (16 x 8), limits (40), flags (12) | `w_upd_en`, `w_upd_sel` (CCC engine) | port group ADDR |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_tgt_ccc](figures/m_i3c_tgt_ccc_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_tgt_ccc_block_diagram.drawio",
  "table_suffix": "M_I3C_TGT_CCC",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_tgt_ccc",
      "(m_i3c_tgt_ccc)"
    ],
    "block_label": [
      "u_tgt_ccc",
      "(m_i3c_tgt_ccc)"
    ],
    "block_row": [
      "m_i3c_tgt_ccc",
      "Decodes common command codes, answers direct reads and holds the dynamic and group addresses.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_tgt_ccc frame",
    "Decodes common command codes, answers direct reads and holds the dynamic and group addresses.",
    "Section 1"
  ],
  "frame_interfaces": [
    "CIN",
    "COUT",
    "ADDR",
    "CFGC",
    "CLKS"
  ],
  "blocks": [
    {
      "key": "daa",
      "label": [
        "Assignment shifter",
        "(function)"
      ],
      "width": 220,
      "row": 0,
      "col": 1,
      "row_name": "Assignment shifter (function)",
      "function": "Sends the 64 identification bits with arbitration, then receives address and parity.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "dec",
      "label": [
        "Code decoder",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Code decoder (function)",
      "function": "Keeps the command code and the defining byte and checks them against the version.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "fsm",
      "label": [
        "CCC engine",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 1,
      "row_name": "CCC engine (function)",
      "function": "State machine of the command (section 7).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rep",
      "label": [
        "Reply select",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 2,
      "row_name": "Reply select (function)",
      "function": "Selects the reply byte from identity, limits, status and capabilities, one byte early.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "reg",
      "label": [
        "Address and state",
        "(function)"
      ],
      "width": 220,
      "row": 2,
      "col": 1,
      "row_name": "Address and state (function)",
      "function": "Holds addresses, length limits, enables, activity state and the reset action.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "DAAC",
      "src": "daa",
      "src_side": "B",
      "dst": "fsm",
      "dst_side": "T"
    },
    {
      "id": "CODE",
      "src": "dec",
      "src_side": "R",
      "dst": "fsm",
      "dst_side": "L"
    },
    {
      "id": "REPC",
      "src": "fsm",
      "src_side": "R",
      "dst": "rep",
      "dst_side": "L"
    },
    {
      "id": "UPD",
      "src": "fsm",
      "src_side": "B",
      "dst": "reg",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "CIN",
      "block": "dec",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CIN",
        "Received bytes"
      ]
    },
    {
      "id": "COUT",
      "block": "rep",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "COUT",
        "reply, ACK"
      ]
    },
    {
      "id": "ADDR",
      "block": "reg",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "ADDR",
        "addresses"
      ]
    },
    {
      "id": "CFGC",
      "block": "daa",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGC",
        "Identity"
      ]
    },
    {
      "id": "CLKS",
      "block": "dec",
      "side": "T",
      "dir": "in",
      "pos": 0,
      "text": [
        "CLKS",
        "Clock and reset"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "DAAC",
      "name": "Assignment control",
      "category": "Internal",
      "active": "Assignment shifter starts",
      "signals": "Assignment shifter -> CCC engine: w_daa_lost, w_da_par_ok; CCC engine -> Assignment shifter: w_daa_run"
    },
    {
      "id": "CODE",
      "name": "Decoded code",
      "category": "Internal",
      "active": "Code decoder starts",
      "signals": "Code decoder -> CCC engine: w_is_direct, w_is_bcast, w_need_defb, w_has_param"
    },
    {
      "id": "REPC",
      "name": "Reply control",
      "category": "Internal",
      "active": "CCC engine starts",
      "signals": "CCC engine -> Reply select: w_reply_sel, w_reply_idx"
    },
    {
      "id": "UPD",
      "name": "Register update",
      "category": "Internal",
      "active": "CCC engine starts",
      "signals": "CCC engine -> Address and state: w_upd_en, w_upd_sel"
    },
    {
      "id": "CIN",
      "name": "Received bytes",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_ccc_valid, i_ccc_byte, i_ccc_start, i_ccc_hdr"
    },
    {
      "id": "COUT",
      "name": "Reply and acknowledge",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_ccc_tx_byte, o_ccc_ack"
    },
    {
      "id": "ADDR",
      "name": "Addresses and state",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_dyn_addr, o_grp_addr, o_ccc_state"
    },
    {
      "id": "CFGC",
      "name": "Identity",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_ccc"
    },
    {
      "id": "CLKS",
      "name": "Clock and reset",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_clk_scl, i_rst_n_scl"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_tgt_ccc. Source: `figures/m_i3c_tgt_ccc_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_scl` | input | 1 | clock | CLK-SCL | Stopped | SCL clock after the scan multiplexer | u_pad `o_clk_scl` |
| `i_rst_n_scl` | input | 1 | reset | CLK-SCL | 0 in reset | Reset of the SCL and SDA domains, active low | u_pad `o_rst_n_scl` |
| `i_ccc_valid` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A byte of a command was received | u_tgt_sdr `o_ccc_valid` |
| `i_ccc_byte` | input | 8 | data, valid with ccc_valid | CLK-SCL | 0 | Received byte | u_tgt_sdr `o_ccc_byte` |
| `i_ccc_start` | input | 1 | pulse, 1 SCL cycle | CLK-SCL | 0 | A header was received | u_tgt_sdr `o_ccc_start` |
| `i_ccc_hdr` | input | 3 | data, valid with ccc_start | CLK-SCL | 0 | Header is 7'h7E, own address, or read | u_tgt_sdr `o_ccc_hdr` |
| `o_ccc_tx_byte` | output | 8 + 1 | data, valid during a reply | CLK-SCL | 0 | Reply byte and last mark | u_tgt_sdr `i_ccc_tx_byte` |
| `o_ccc_ack` | output | 1 | level | CLK-SCL | 0 | The command allows an acknowledge | u_tgt_sdr `i_ccc_ack` |
| `o_dyn_addr` | output | 4 x 8 | level | CLK-SCL | 0 | Dynamic address and valid bit of each virtual target | u_tgt_sdr `i_dyn_addr` |
| `o_grp_addr` | output | 16 x 8 | level | CLK-SCL | 0 | Group addresses and valid bits | u_tgt_sdr `i_grp_addr` |
| `o_ccc_state` | output | Fields | level | CLK-SCL | 0 | Enables, limits, activity state, reset action | u_tgt_sdr `i_ccc_state` |
| `i_cfg_ccc` | input | Fields | static | CLK-SCL | Workbook | Identifier, characteristics, capabilities, status, effective version | u_csr |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| CIN, Received bytes | `i_ccc_valid`, `i_ccc_byte`, `i_ccc_start`, `i_ccc_hdr` | Peer | One pulse for each byte, no back-pressure |
| COUT, Reply and acknowledge | `o_ccc_tx_byte`, `o_ccc_ack` | This module | Valid before the SCL falling edge that uses it |
| ADDR, Addresses and state | `o_dyn_addr`, `o_grp_addr`, `o_ccc_state` | This module | Levels |
| CFGC, Identity | `i_cfg_ccc` | Peer | Quasi-static, CDC-006 |
| CLKS, Clock and reset | `i_clk_scl`, `i_rst_n_scl` | Peer | SCL domain |

### 5.3 As-built ports

In 5.1 the rows `o_ccc_state`, `i_cfg_ccc` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_tgt_clr` | input | 1 bit | Clock, reset and switch-off | u_tgt_core `o_tgt_clr` |
| `i_ccc_dyn_hit` | input | [3:0] | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_dyn_hit` |
| `i_ccc_sa_hit` | input | [3:0] | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_sa_hit` |
| `i_ccc_grp_hit` | input | [15:0] | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_grp_hit` |
| `i_ccc_rstart` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_rstart` |
| `i_ccc_fresh` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_fresh` |
| `i_ccc_stop` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_stop` |
| `i_ccc_hdr_on` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_hdr_on` |
| `i_ccc_tx_pop` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_tx_pop` |
| `i_ccc_tx_end` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_tx_end` |
| `i_ccc_err` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_err` |
| `i_ccc_rst_patt` | input | 1 bit | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | u_tgt_sdr `o_ccc_rst_patt` |
| `i_daa_step` | input | 1 bit | Address assignment: one step for each SCL falling edge of the procedure | u_tgt_sdr `o_daa_step` |
| `i_sda_pin` | input | 1 bit | Address assignment: one step for each SCL falling edge of the procedure | u_tgt_sdr `i_sda_pin`, u_pad `o_sda_pin` |
| `o_ccc_code_st` | output | 1 bit | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_ccc_code_st` |
| `o_ccc_dir_st` | output | 1 bit | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_ccc_dir_st` |
| `o_ccc_sw` | output | 1 bit | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_ccc_sw` |
| `o_ccc_code` | output | [7:0] | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_ccc_code` |
| `o_daa_on` | output | 1 bit | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_daa_on` |
| `o_daa_low` | output | 1 bit | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_daa_low` |
| `o_ccc_event` | output | [5:0] | Reply, acknowledge and state for u_tgt_sdr | u_tgt_sdr `i_ccc_event` |
| `o_ccc_ibi_on` | output | 1 bit | Settings made by the controller | u_tgt_core `i_ccc_ibi_on` |
| `o_ccc_crr_on` | output | 1 bit | Settings made by the controller | u_tgt_core `i_ccc_crr_on` |
| `o_ccc_hj_on` | output | 1 bit | Settings made by the controller | u_tgt_core `i_ccc_hj_on` |
| `o_ccc_act_sts` | output | [1:0] | Settings made by the controller | u_tgt_core `i_ccc_act_sts` |
| `o_ccc_rst_act` | output | [3:0] | Settings made by the controller | u_tgt_core `i_ccc_rst_act` |
| `o_ccc_escal` | output | 1 bit | Settings made by the controller | u_tgt_core `i_ccc_escal` |
| `o_ccc_mrl` | output | [15:0] | Settings made by the controller | u_tgt_core `i_ccc_mrl` |
| `o_ccc_mwl` | output | [15:0] | Settings made by the controller | u_tgt_core `i_ccc_mwl` |
| `o_ccc_acc_nak` | output | 1 bit | Settings made by the controller | u_tgt_core `i_ccc_acc_nak` |
| `o_ccc_end_crc` | output | 1 bit | Settings made by the controller | u_tgt_hdr `i_cfg_end_crc` |
| `i_cfg_ent_on` | input | [3:0] | Identity of the virtual targets | u_tgt_sdr `i_cfg_ent_on`, u_tgt_core `o_ent_on` |
| `i_cfg_sa_vld` | input | [3:0] | Identity of the virtual targets | u_tgt_sdr `i_cfg_sa_vld`, u_tgt_core `o_ent_sa_vld` |
| `i_cfg_sa` | input | [3:0][6:0] | Identity of the virtual targets | u_tgt_sdr `i_cfg_sa`, u_tgt_core `o_ent_sa` |
| `i_cfg_pid` | input | [3:0][47:0] | Identity of the virtual targets | u_tgt_core `o_ent_pid` |
| `i_cfg_bcr` | input | [3:0][7:0] | Identity of the virtual targets | u_tgt_core `o_ent_bcr` |
| `i_cfg_dcr` | input | [3:0][7:0] | Identity of the virtual targets | u_tgt_core `o_ent_dcr` |
| `i_cfg_per_time` | input | [7:0] | Options of the target | u_tgt_core `o_ent_per_time` |
| `i_cfg_chip_time` | input | [7:0] | Options of the target | u_tgt_core `o_ent_chip_time` |
| `i_cfg_gcap1` | input | [2:0] | Options of the target | u_tgt_core `o_ent_gcap1` |
| `i_cfg_gcap2` | input | [3:0] | Options of the target | u_tgt_core `o_ent_gcap2` |
| `i_cfg_sc_on` | input | 1 bit | Options of the target | u_tgt_core `o_ent_sc_on` |
| `i_cfg_daa_ent` | input | 1 bit | Options of the target | u_tgt_core `o_ent_daa_ent` |
| `i_cfg_daa_dasa` | input | 1 bit | Options of the target | u_tgt_core `o_ent_daa_dasa` |
| `i_cfg_daa_aasa` | input | 1 bit | Options of the target | u_tgt_core `o_ent_daa_aasa` |
| `i_cfg_rst_chip` | input | 1 bit | Options of the target | u_tgt_core `o_ent_rst_chip` |
| `i_cfg_clr_da` | input | 1 bit | Options of the target | u_tgt_core `o_ent_clr_da` |
| `i_daa_ok` | input | 1 bit | Options of the target | u_tgt_core `o_daa_ok` |
| `i_da_pre_toggle` | input | 1 bit | Options of the target | u_tgt_core `o_da_pre_toggle` |
| `i_da_pre_addr` | input | [6:0] | Options of the target | u_tgt_core `o_da_pre_addr` |
| `i_cfg_mrl` | input | [15:0] | Options of the target | u_csr `o_i3c_t_max_mrl` |
| `i_cfg_mwl` | input | [15:0] | Options of the target | u_csr `o_i3c_t_max_mwl` |
| `i_cfg_ibi_len` | input | [7:0] | Options of the target | u_csr `o_i3c_t_speed_ibi_len` |
| `i_cfg_turn` | input | [15:0] | Options of the target | u_csr `o_i3c_t_speed_turn` |
| `i_cfg_rd_max` | input | [2:0] | Options of the target | u_csr `o_i3c_t_speed_rd_max` |
| `i_cfg_wr_max` | input | [2:0] | Options of the target | u_csr `o_i3c_t_speed_wr_max` |
| `i_cfg_ddr_en` | input | 1 bit | Options of the target | u_host `o_tgt_ddr_en`, u_tgt_sdr `i_cfg_ddr_en`, u_tgt_hdr `i_cfg_ddr_en` |
| `i_cfg_bt_en` | input | 1 bit | Options of the target | u_host `o_tgt_bt_en`, u_tgt_sdr `i_cfg_bt_en`, u_tgt_hdr `i_cfg_bt_en` |
| `i_cfg_ver_eff` | input | [1:0] | Options of the target | u_csr `i_i3c_config_ver_eff`, u_host `o_ver_eff`, u_ctrl_cmd `i_ver_eff` |
| `i_sts_vendor` | input | [7:0] | Live status, already in the SCL domain | u_tgt_core `o_sts_vendor` |
| `i_sts_act_mode` | input | [1:0] | Live status, already in the SCL domain | u_tgt_core `o_sts_act_mode` |
| `i_sts_pend` | input | [3:0] | Live status, already in the SCL domain | u_tgt_core `o_sts_pend` |
| `i_sts_slept` | input | 1 bit | Live status, already in the SCL domain | u_tgt_core `o_sts_slept` |
| `i_sts_dly_nak` | input | 1 bit | Live status, already in the SCL domain | u_tgt_core `o_sts_dly_nak` |
| `i_sts_acc_ok` | input | 1 bit | Live status, already in the SCL domain | u_tgt_core `o_sts_acc_ok` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_TGT` | 1 | 0, 1 | 0 builds no logic; the outputs keep their idle value (DEC-034) |
| `PARA_MAX_VER` | 2 | 0 = v1.0, 1 = v1.1.1, 2 = v1.2 | Selects the CCC set and limits |
| `PARA_GRP_NUM` | 2 | 0 to 4 | Address comparators |
| `PARA_VTGT_NUM` | 2 | 1 to 4 | Address and identity registers |
| `PARA_EN_HANDOFF` | 1 | 0, 1 | Handoff states |
| `PARA_EN_HDR_DDR` | 1 | 0, 1 | Framing and CRC-5 |
| `PARA_EN_HDR_BT` | 1 | 0, 1 | Framing, CRC-16 and CRC-32 |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

### 7.1 Target CCC engine

Decodes common command codes, answers direct reads and takes a dynamic address. Clock CLK-SCL, falling edge. The transition priorities are in TOP section 10.1.

| State | Function | Outputs | Exits |
|---|---|---|---|
| ENUM_ST_TCCC_IDLE | Waits for a write to 7'h7E | None | CODE: `w_hdr_7e && !reg_rnw` |
| ENUM_ST_TCCC_CODE | Receives the command code | Code register | DEFB: `w_byte_last && w_need_defb`<br>DATA: `w_byte_last && w_is_bcast && w_has_param && !w_need_defb`<br>DIR: `w_byte_last && w_is_direct && !w_need_defb`<br>DAA: `w_byte_last && w_is_entdaa && !w_da_valid`<br>IDLE: `w_byte_last && w_no_param` |
| ENUM_ST_TCCC_DEFB | Receives the defining byte | Defining byte register | DATA: `w_byte_last && w_is_bcast`<br>DIR: `w_byte_last && w_is_direct` |
| ENUM_ST_TCCC_DATA | Receives the parameters | Updates limits, enables, groups | IDLE: `w_frame_new` |
| ENUM_ST_TCCC_DIR | Waits for the header of the next target | None | REPLY: `w_own_addr && reg_rnw`<br>DATA: `w_own_addr && !reg_rnw` |
| ENUM_ST_TCCC_REPLY | Sends the answer | Bytes to the SDR engine | DIR: `w_byte_last && w_last_byte` |
| ENUM_ST_TCCC_DAA | Sends the 48-bit ID and characteristics with arbitration; takes the address | Address register | IDLE: `w_byte_last && w_da_par_ok` |

From any state to ENUM_ST_TCCC_IDLE: `(w_stop_seen \|\| w_hdr_7e_end) && !w_hdr_mode_on`. A STOP, or a 7'h7E header after a direct command, ends the command.

![FSM state diagram: Target CCC engine](figures/i3c_fsm_tccc.svg)

```json
{
  "page_name": "FSM_TCCC",
  "out_name": "i3c_fsm_tccc.drawio",
  "function": "Target CCC engine",
  "initial": "ENUM_ST_TCCC_IDLE",
  "reset": {
    "signal": "i_rst_n_core",
    "active_level": "low"
  },
  "states": [
    {
      "name": "ENUM_ST_TCCC_IDLE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_CODE",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DEFB",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DATA",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DIR",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_REPLY",
      "conditional_exit": true,
      "hold_conditions": []
    },
    {
      "name": "ENUM_ST_TCCC_DAA",
      "conditional_exit": true,
      "hold_conditions": []
    }
  ],
  "transitions": [
    {
      "src": "ENUM_ST_TCCC_IDLE",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_CODE",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DEFB",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DATA",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_REPLY",
      "dst": "ENUM_ST_TCCC_REPLY",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DAA",
      "dst": "ENUM_ST_TCCC_DAA",
      "label": "",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_IDLE",
      "dst": "ENUM_ST_TCCC_CODE",
      "label": "broadcast write",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DEFB",
      "label": "defining byte",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "broadcast data",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "direct code",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_DAA",
      "label": "ENTDAA",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_CODE",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "no data",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "broadcast",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DEFB",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "direct",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_REPLY",
      "label": "own read",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DIR",
      "dst": "ENUM_ST_TCCC_DATA",
      "label": "own write",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_REPLY",
      "dst": "ENUM_ST_TCCC_DIR",
      "label": "reply sent",
      "route_type": "curved"
    },
    {
      "src": "ENUM_ST_TCCC_DATA",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "data ended",
      "route_type": "straight"
    },
    {
      "src": "ENUM_ST_TCCC_DAA",
      "dst": "ENUM_ST_TCCC_IDLE",
      "label": "address taken",
      "route_type": "straight"
    }
  ],
  "condition_aliases": [
    {
      "label": "broadcast write",
      "expression": "w_hdr_7e && !reg_rnw"
    },
    {
      "label": "defining byte",
      "expression": "w_byte_last && w_need_defb"
    },
    {
      "label": "broadcast data",
      "expression": "w_byte_last && w_is_bcast && w_has_param && !w_need_defb"
    },
    {
      "label": "direct code",
      "expression": "w_byte_last && w_is_direct && !w_need_defb"
    },
    {
      "label": "ENTDAA",
      "expression": "w_byte_last && w_is_entdaa && !w_da_valid"
    },
    {
      "label": "no data",
      "expression": "w_byte_last && w_no_param"
    },
    {
      "label": "broadcast",
      "expression": "w_byte_last && w_is_bcast"
    },
    {
      "label": "direct",
      "expression": "w_byte_last && w_is_direct"
    },
    {
      "label": "own read",
      "expression": "w_own_addr && reg_rnw"
    },
    {
      "label": "own write",
      "expression": "w_own_addr && !reg_rnw"
    },
    {
      "label": "reply sent",
      "expression": "w_byte_last && w_last_byte"
    },
    {
      "label": "data ended",
      "expression": "w_frame_new"
    },
    {
      "label": "address taken",
      "expression": "w_byte_last && w_da_par_ok"
    }
  ],
  "layout": {
    "margin": 160,
    "positions": {
      "ENUM_ST_TCCC_IDLE": [
        300,
        630
      ],
      "ENUM_ST_TCCC_CODE": [
        806,
        630
      ],
      "ENUM_ST_TCCC_DAA": [
        576,
        300
      ],
      "ENUM_ST_TCCC_DEFB": [
        1220,
        745
      ],
      "ENUM_ST_TCCC_DATA": [
        990,
        1125
      ],
      "ENUM_ST_TCCC_DIR": [
        1726,
        630
      ],
      "ENUM_ST_TCCC_REPLY": [
        1726,
        300
      ]
    }
  },
  "global_overrides": [
    {
      "id": "G1",
      "source": "ANY STATE",
      "destination": "ENUM_ST_TCCC_IDLE",
      "expression": "(w_stop_seen || w_hdr_7e_end) && !w_hdr_mode_on",
      "note": "A STOP, or a 7'h7E header after a direct command, ends the command."
    }
  ]
}
```

*Figure 7-1. FSM state diagram: Target CCC engine. Source: `figures/i3c_fsm_tccc.drawio` (draw.io, VLSIT library, generated by `vlsit_fsm_diagram.py`).*

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: assigned address with correct parity | i_clk_scl, bit on SDA, CCC engine, w_da_par_ok, o_ccc_ack, o_dyn_addr | [MWF-01](figures/i3c_tgt_ccc_wf_daa.svg) |
| MWF-02 | MFN-02 | error: TE3: assigned address with wrong parity | i_clk_scl, bit on SDA, CCC engine, w_da_par_ok, o_ccc_ack, o_dyn_addr | [MWF-02](figures/i3c_tgt_ccc_wf_daa_par.svg) |
| MWF-03 | MFN-04 | success: answer to a direct GETBCR | i_clk_scl, bit on SDA, i_ccc_start, CCC engine, o_ccc_ack, o_ccc_tx_byte | [MWF-03](figures/i3c_tgt_ccc_wf_get.svg) |
| WF-008 | MFN-01 | TOP section 10.3: ENTDAA, one target takes an address, then no target is left | frame, SDA driver, SDA mode, sequencer state, result table write, i3c_t_addr.da_vld, i3c_t_irq_raw.addr | [WF-008](../figures/i3c_wf_entdaa.svg) |
| WF-010 | MFN-03 | TOP section 10.3: in-band interrupt refused, then disabled with DISEC | frame, SDA driver, command engine state, IBI queue push, request state, i3c_t_req_sts.result, i3c_t_sts.ibi_on | [WF-010](../figures/i3c_wf_ibi_nack.svg) |

![MWF-01: assigned address with correct parity](figures/i3c_tgt_ccc_wf_daa.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "01010101"
   },
   {
    "name": "bit on SDA",
    "wave": "=.=.=.=.",
    "data": [
     "A0",
     "PAR",
     "ACK",
     "Sr"
    ]
   }
  ],
  [
   "State",
   {
    "name": "CCC engine",
    "wave": "=...=...",
    "data": [
     "DAA",
     "IDLE"
    ]
   }
  ],
  [
   "Check",
   {
    "name": "w_da_par_ok",
    "wave": "0..1.0.."
   }
  ],
  [
   "Output",
   {
    "name": "o_ccc_ack",
    "wave": "0..1..0."
   },
   {
    "name": "o_dyn_addr",
    "wave": "=...=...",
    "data": [
     "none",
     "0x0A"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-01: assigned address with correct parity"
 },
 "foot": {
  "text": "One cell is half an SCL period."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: assigned address with wrong parity](figures/i3c_tgt_ccc_wf_daa_par.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "0101010101|."
   },
   {
    "name": "bit on SDA",
    "wave": "=.=.=.=.=.|.",
    "data": [
     "A0",
     "PAR",
     "NACK",
     "Sr",
     "7'h7E, R"
    ]
   }
  ],
  [
   "State",
   {
    "name": "CCC engine",
    "wave": "=.........|.",
    "data": [
     "DAA"
    ]
   }
  ],
  [
   "Check",
   {
    "name": "w_da_par_ok",
    "wave": "0.........|."
   }
  ],
  [
   "Output",
   {
    "name": "o_ccc_ack",
    "wave": "0.........|."
   },
   {
    "name": "o_dyn_addr",
    "wave": "=.........|.",
    "data": [
     "none"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-02: assigned address with wrong parity"
 },
 "foot": {
  "text": "One cell is half an SCL period. The target takes part again after the next 7'h7E read header."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-03: answer to a direct GETBCR](figures/i3c_tgt_ccc_wf_get.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_clk_scl",
    "wave": "010101|010101"
   },
   {
    "name": "bit on SDA",
    "wave": "=.=.=.|=.=.=.",
    "data": [
     "RnW",
     "ACK",
     "B7",
     "B0",
     "T = 0",
     "Sr"
    ]
   }
  ],
  [
   "Input",
   {
    "name": "i_ccc_start",
    "wave": "01.0..|......"
   }
  ],
  [
   "State",
   {
    "name": "CCC engine",
    "wave": "=.=...|....=.",
    "data": [
     "DIR",
     "REPLY",
     "DIR"
    ]
   }
  ],
  [
   "Output",
   {
    "name": "o_ccc_ack",
    "wave": "01..0.|......"
   },
   {
    "name": "o_ccc_tx_byte",
    "wave": "x.=...|....x.",
    "data": [
     "BCR, last"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-03: answer to a direct GETBCR"
 },
 "foot": {
  "text": "One cell is half an SCL period. The reply byte is ready before the first falling edge that uses it."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_t_pidh`, `i3c_t_pidl`, `i3c_t_char` | as in the workbook | Identity |
| `i3c_t_max`, `i3c_t_speed`, `i3c_t_gsts` | as in the workbook | Reply data |
| `i3c_t_addr`, `i3c_t_grp`, `i3c_t_sts` | as in the workbook | Results |
| `i3c_sc_*` | as in the workbook | Identity in the standby role |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-SCL | 12.9 MHz, 24 ns shortest half period | 15 gates | Reply select over about 40 bytes: about 10 levels, counted from the structure | Selected one byte early; the limit is half an SCL period |

Area and power estimate: about 330 flops, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset and RSTDAA clear all addresses.
- A command that is not in the effective version is not acknowledged in its direct form and is ignored in its broadcast form.
- ENTDAA is ignored when the address is already valid.
- A direct command for another target leaves the state unchanged.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-004, TEST-022 | ENTDAA won and correct parity: `o_dyn_addr` valid |
| MFN-02 | Simulation: TEST-004, TEST-022 | Wrong parity: no acknowledge |
| MFN-03 | Simulation: TEST-004, TEST-022 | Command with data: `o_ccc_state` changes |
| MFN-04 | Simulation: TEST-004, TEST-022 | Direct GET command: reply bytes |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
