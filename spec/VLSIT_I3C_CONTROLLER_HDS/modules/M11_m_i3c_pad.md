---
module: "m_i3c_pad"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.2"
---

# M11. m_i3c_pad module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_pad.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_pad` |
| Parent and instance names | m_i3c_top / u_pad |
| Purpose | Joins the output flops of both engines, selects the role, and drives every pad control. All contention rules are proved here. |
| TOP requirements implemented | REQ-IF-001 to REQ-IF-010, REQ-RESET-001 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core`; CLK-SCL, `o_rst_n_scl` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | One control scheme for I2C and I3C | Always | REQ-IF-001 |
| MF-02 | Pad controls without glitches | Always | REQ-IF-002 |
| MF-03 | Scan clock and reset for the pin domains | Scan mode | REQ-RESET-001 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Drive as controller | Request of the bit engine | Pad value and enable in order | 1 | REQ-IF-004 |
| MFN-02 | Drive as target | SCL edge or start request | SDA value through one XOR cell; enable through two XOR cells and the wait gate (PAD-10); the first-bit mark reaches the wait gate through one XOR cell | 6 gates after the flop | REQ-IF-002 |
| MFN-03 | Change the role | Role select | Multiplexer switches while both enables are 0 | 2 | REQ-IF-003 |
| MFN-04 | Release in reset | Reset | Enables 0 without a clock | 0 | REQ-RESET-001 |
| MFN-05 | Release after an alarm | `i_sfty_release` = 1 | Both enables 0 at once, for both roles | 0 | REQ-SAFE-008 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| u_cell_clk | instance (`VLSIT_CELL_CKMUX2`) | Library multiplexers that replace SCL, SDA and the domain reset by the scan clock and reset. | None | port group PIN | `w_clk_scl` (u_cell_tgt); port group CLKO |
| u_cell_tgt | instance (`VLSIT_CELL_XOR2`) | Library XOR cells that join the two edge flops and the two start toggles (PAD-03, PAD-04). | None | `w_clk_scl` (u_cell_clk); port group TPAD | `w_tgt_sda_val`, `w_tgt_sda_en` (u_cell_role) |
| Controller stage | function | Output flops of the controller. Value first, enable one cycle later, and the reverse at release (PAD-01). | Value (2), enable (2), delay flops (4) | port group CPAD | `reg_scl`, `reg_scl_oe`, `reg_sda`, `reg_sda_oe` (u_cell_role) |
| u_cell_role | instance (`VLSIT_CELL_MUX2`) | Library multiplexers that pass one engine to the pads (PAD-06). | None | `reg_scl`, `reg_scl_oe`, `reg_sda`, `reg_sda_oe` (Controller stage); `w_tgt_sda_val`, `w_tgt_sda_en` (u_cell_tgt); `reg_role_sel` (Static control) | `w_scl_oe`, `w_sda_oe`, `w_scl_val`, `w_sda_val` (Scan gate) |
| Scan gate | function | Last gate before the port. It forces both enables to 0 in scan mode and while `i_sfty_release` is 1. | None | `w_scl_oe`, `w_sda_oe`, `w_scl_val`, `w_sda_val` (u_cell_role) | port group PADO |
| u_sync_pin | instance (`m_vlsit_afifo_cell_sync`) | Synchronizers of both pins, preset to 1 (CDC-002). | 4 flops | None | `w_scl_sync`, `w_sda_sync` (Static control); port group SYNC |
| Static control | function | Holds drive select, pull-up, keeper and filter controls and lets them change only while the bus is free. | Controls (7), bus free flag | `w_scl_sync`, `w_sda_sync` (u_sync_pin); port group CFGP | `reg_role_sel` (u_cell_role); port group PADC |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_pad](figures/m_i3c_pad_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_pad_block_diagram.drawio",
  "table_suffix": "M_I3C_PAD",
  "layout": {
    "gap_h": 170,
    "gap_v": 130,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_pad",
      "(m_i3c_pad)"
    ],
    "block_label": [
      "u_pad",
      "(m_i3c_pad)"
    ],
    "block_row": [
      "m_i3c_pad",
      "Joins the output flops of both engines, selects the role, and drives every pad control. All contention rules are proved here.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_pad frame",
    "Joins the output flops of both engines, selects the role, and drives every pad control. All contention rules are proved here.",
    "Section 1"
  ],
  "frame_interfaces": [
    "PIN",
    "CLKO",
    "TPAD",
    "CPAD",
    "SYNC",
    "PADO",
    "PADC",
    "CFGP"
  ],
  "blocks": [
    {
      "key": "clk",
      "label": [
        "u_cell_clk",
        "(library cells)"
      ],
      "width": 200,
      "row": 0,
      "col": 0,
      "row_name": "u_cell_clk (VLSIT_CELL_CKMUX2)",
      "function": "Library multiplexers that replace SCL, SDA and the domain reset by the scan clock and reset.",
      "source": "Section 4.1"
    },
    {
      "key": "tgt",
      "label": [
        "u_cell_tgt",
        "(library cells)"
      ],
      "width": 200,
      "row": 0,
      "col": 1,
      "row_name": "u_cell_tgt (VLSIT_CELL_XOR2)",
      "function": "Library XOR cells that join the two edge flops and the two start toggles (PAD-03, PAD-04).",
      "source": "Section 4.1"
    },
    {
      "key": "ctl",
      "label": [
        "Controller stage",
        "(function)"
      ],
      "width": 240,
      "row": 1,
      "col": 0,
      "row_name": "Controller stage (function)",
      "function": "Output flops of the controller. Value first, enable one cycle later, and the reverse at release (PAD-01).",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "mux",
      "label": [
        "u_cell_role",
        "(library cells)"
      ],
      "width": 200,
      "row": 1,
      "col": 1,
      "row_name": "u_cell_role (VLSIT_CELL_MUX2)",
      "function": "Library multiplexers that pass one engine to the pads (PAD-06).",
      "source": "Section 4.1"
    },
    {
      "key": "gat",
      "label": [
        "Scan gate",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 2,
      "row_name": "Scan gate (function)",
      "function": "Last gate before the port. It forces both enables to 0 in scan mode.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "syn",
      "label": [
        "u_sync_pin",
        "(library cells)"
      ],
      "width": 200,
      "row": 2,
      "col": 0,
      "row_name": "u_sync_pin (m_vlsit_afifo_cell_sync)",
      "function": "Synchronizers of both pins, preset to 1 (CDC-002).",
      "source": "Section 4.1"
    },
    {
      "key": "sta",
      "label": [
        "Static control",
        "(function)"
      ],
      "width": 200,
      "row": 2,
      "col": 1,
      "row_name": "Static control (function)",
      "function": "Holds drive select, pull-up, keeper and filter controls and lets them change only while the bus is free.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "CKT",
      "src": "clk",
      "src_side": "R",
      "dst": "tgt",
      "dst_side": "L"
    },
    {
      "id": "COUT",
      "src": "ctl",
      "src_side": "R",
      "dst": "mux",
      "dst_side": "L"
    },
    {
      "id": "TOUT",
      "src": "tgt",
      "src_side": "B",
      "dst": "mux",
      "dst_side": "T"
    },
    {
      "id": "SELR",
      "src": "sta",
      "src_side": "T",
      "dst": "mux",
      "dst_side": "B"
    },
    {
      "id": "POUT",
      "src": "mux",
      "src_side": "R",
      "dst": "gat",
      "dst_side": "L"
    },
    {
      "id": "FREE",
      "src": "syn",
      "src_side": "R",
      "dst": "sta",
      "dst_side": "L"
    }
  ],
  "externals": [
    {
      "id": "PIN",
      "block": "clk",
      "side": "T",
      "dir": "in",
      "pos": -50,
      "text": [
        "PIN",
        "Pins and scan"
      ]
    },
    {
      "id": "CLKO",
      "block": "clk",
      "side": "T",
      "dir": "out",
      "pos": 50,
      "text": [
        "CLKO",
        "Pin domain clocks"
      ]
    },
    {
      "id": "TPAD",
      "block": "tgt",
      "side": "R",
      "dir": "in",
      "pos": 0,
      "text": [
        "TPAD",
        "Target request"
      ]
    },
    {
      "id": "CPAD",
      "block": "ctl",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "CPAD",
        "ctrl request"
      ]
    },
    {
      "id": "SYNC",
      "block": "syn",
      "side": "L",
      "dir": "out",
      "pos": 0,
      "text": [
        "SYNC",
        "synced lines"
      ]
    },
    {
      "id": "PADO",
      "block": "gat",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "PADO",
        "Pad drive"
      ]
    },
    {
      "id": "PADC",
      "block": "sta",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "PADC",
        "Pad options"
      ]
    },
    {
      "id": "CFGP",
      "block": "sta",
      "side": "B",
      "dir": "in",
      "pos": 0,
      "text": [
        "CFGP",
        "Settings"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "CKT",
      "name": "Pin clock",
      "category": "Internal",
      "active": "u_cell_clk starts",
      "signals": "u_cell_clk -> u_cell_tgt: w_clk_scl"
    },
    {
      "id": "COUT",
      "name": "Controller drive",
      "category": "Internal",
      "active": "Controller stage starts",
      "signals": "Controller stage -> u_cell_role: reg_scl, reg_scl_oe, reg_sda, reg_sda_oe"
    },
    {
      "id": "TOUT",
      "name": "Target drive",
      "category": "Internal",
      "active": "u_cell_tgt starts",
      "signals": "u_cell_tgt -> u_cell_role: w_tgt_sda_val, w_tgt_sda_en"
    },
    {
      "id": "SELR",
      "name": "Role select",
      "category": "Internal",
      "active": "Static control starts",
      "signals": "Static control -> u_cell_role: reg_role_sel"
    },
    {
      "id": "POUT",
      "name": "Selected drive",
      "category": "Internal",
      "active": "u_cell_role starts",
      "signals": "u_cell_role -> Scan gate: w_scl_oe, w_sda_oe, w_scl_val, w_sda_val"
    },
    {
      "id": "FREE",
      "name": "Line levels",
      "category": "Internal",
      "active": "u_sync_pin starts",
      "signals": "u_sync_pin -> Static control: w_scl_sync, w_sda_sync"
    },
    {
      "id": "PIN",
      "name": "Pins and scan",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_pad_scl, i_pad_sda, i_dft_scan_mode, i_dft_scan_en, i_dft_scan_clk, i_dft_scan_rst_n"
    },
    {
      "id": "CLKO",
      "name": "Pin domain clocks",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_clk_scl, o_clk_sda, o_rst_n_scl, o_sda_pin"
    },
    {
      "id": "TPAD",
      "name": "Target request",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_tgt_sda, i_tgt_sda_oe, i_tgt_flt_dis, i_tgt_en, i_tgt_clr, i_start_set, i_start_clr"
    },
    {
      "id": "CPAD",
      "name": "Controller request",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_ctrl_scl, i_ctrl_scl_oe, i_ctrl_sda, i_ctrl_sda_oe, i_ctrl_pu_en, i_ctrl_hk_en, i_drv_sel, i_role_sel"
    },
    {
      "id": "SYNC",
      "name": "Synchronized lines",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_scl_sync, o_sda_sync"
    },
    {
      "id": "PADO",
      "name": "Pad drive",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_pad_scl, o_pad_scl_oe, o_pad_sda, o_pad_sda_oe"
    },
    {
      "id": "PADC",
      "name": "Pad options",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_pad_scl_pu_en, o_pad_scl_hk_en, o_pad_sda_pu_en, o_pad_sda_hk_en, o_pad_drv_sel, o_pad_flt_dis"
    },
    {
      "id": "CFGP",
      "name": "Settings",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_cfg_pad"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_pad. Source: `figures/m_i3c_pad_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_ctrl_scl` | input | 1 | level | CLK-CORE | 0 | SCL value of the controller | u_ctrl_bit `o_ctrl_scl` |
| `i_ctrl_scl_oe` | input | 1 | level | CLK-CORE | 0 | SCL enable of the controller | u_ctrl_bit `o_ctrl_scl_oe` |
| `i_ctrl_sda` | input | 1 | level | CLK-CORE | 0 | SDA value of the controller | u_ctrl_bit `o_ctrl_sda` |
| `i_ctrl_sda_oe` | input | 1 | level | CLK-CORE | 0 | SDA enable of the controller | u_ctrl_bit `o_ctrl_sda_oe` |
| `i_ctrl_pu_en` | input | 2 | level | CLK-CORE | 0 | Open-drain pull-up request for SCL and SDA | u_ctrl_bit `o_ctrl_pu_en` |
| `i_ctrl_hk_en` | input | 2 | level | CLK-CORE | 0 | High-Keeper request for SCL and SDA | u_ctrl_bit `o_ctrl_hk_en` |
| `i_drv_sel` | input | 2 | static while the bus is busy | CLK-CORE | 0 | Drive select of section 6.5.1 | u_ctrl_bit `o_drv_sel` |
| `i_role_sel` | input | 1 | level | CLK-CORE | 0 | 0 = target drives, 1 = controller drives | u_ctrl_bit `o_role_sel` |
| `o_scl_sync` | output | 1 | level | CLK-CORE | 1 | SCL after two flops | u_ctrl_bit `i_scl_sync` |
| `o_sda_sync` | output | 1 | level | CLK-CORE | 1 | SDA after two flops | u_ctrl_bit `i_sda_sync` |
| `i_tgt_sda` | input | 2 | level | CLK-SCL | 0 | Value of SDA from the rising-edge and the falling-edge flop | u_tgt_sdr `o_tgt_sda` |
| `i_tgt_sda_oe` | input | 2 | level | CLK-SCL | 0 | Enable of SDA from the two flops | u_tgt_sdr `o_tgt_sda_oe` |
| `i_tgt_flt_dis` | input | 1 | level | CLK-SCL | 0 | The target asks to bypass the spike filter | u_tgt_sdr `o_tgt_flt_dis` |
| `i_tgt_en` | input | 1 | static | CLK-CORE | 0 | Target enable; with `i_tgt_clr` it masks an old bypass request | u_tgt_core `o_tgt_en` |
| `i_tgt_clr` | input | 1 | level | CLK-CORE | 1 | Clear after a switch-off, until the first SCL clock after the switch-on | u_tgt_core `o_tgt_clr` |
| `i_start_set` | input | 1 | level | CLK-CORE | 0 | Feed-through of start_toggle | u_tgt_sdr `o_start_set` |
| `i_start_clr` | input | 1 | level | CLK-SCL | 0 | Toggle that ends the request at the first SCL falling edge | u_tgt_sdr `o_start_clr` |
| `o_clk_scl` | output | 1 | clock | CLK-SCL | Pin level | SCL after the scan multiplexer | u_tgt_sdr `i_clk_scl` |
| `o_clk_sda` | output | 1 | clock | CLK-SDA | Pin level | SDA after the scan multiplexer | u_tgt_sdr `i_clk_sda` |
| `o_rst_n_scl` | output | 1 | reset | CLK-SCL | 0 | Reset of the SCL and SDA domains, active low | u_tgt_sdr `i_rst_n_scl` |
| `o_sda_pin` | output | 1 | level | Asynchronous | Pin level | SDA pin, used as data | u_tgt_sdr `i_sda_pin` |
| `i_cfg_pad` | input | Fields | static | CLK-CORE | Workbook | Bus type and pad options | u_csr |
| `i_pad_scl` | input | 1 | level, both edges used | Asynchronous | 1 | SCL from the pad | Parent port |
| `i_pad_sda` | input | 1 | level, both edges used | Asynchronous | 1 | SDA from the pad | Parent port |
| `i_dft_scan_mode` | input | 1 | static | Asynchronous | 0 | Scan mode | Parent port |
| `i_dft_scan_en` | input | 1 | level | Scan clock | 0 | Scan shift enable, passed to clock gates if synthesis adds any | Parent port |
| `i_dft_scan_clk` | input | 1 | clock | Scan clock | 0 | Scan clock | Parent port |
| `i_dft_scan_rst_n` | input | 1 | reset | Asynchronous | 1 | Scan reset, active low | Parent port |
| `o_pad_scl` | output | 1 | level | CLK-CORE | 0 | SCL value | Parent port |
| `o_pad_scl_oe` | output | 1 | level | CLK-CORE | 0 | SCL enable | Parent port |
| `o_pad_sda` | output | 1 | level | CLK-CORE or CLK-SCL | 0 | SDA value | Parent port |
| `o_pad_sda_oe` | output | 1 | level | CLK-CORE or CLK-SCL | 0 | SDA enable | Parent port |
| `o_pad_scl_pu_en` | output | 1 | level | CLK-CORE | 0 | SCL pull-up | Parent port |
| `o_pad_scl_hk_en` | output | 1 | level | CLK-CORE | 0 | SCL High-Keeper | Parent port |
| `o_pad_sda_pu_en` | output | 1 | level | CLK-CORE | 0 | SDA pull-up | Parent port |
| `o_pad_sda_hk_en` | output | 1 | level | CLK-CORE | 0 | SDA High-Keeper | Parent port |
| `o_pad_drv_sel` | output | 2 | static while the bus is busy | CLK-CORE | 0x0 | Drive select | Parent port |
| `o_pad_flt_dis` | output | 1 | level | CLK-CORE or CLK-SCL | 0 | Filter bypass | Parent port |

"Fields" means one port for each register field, with the width given in the workbook.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| PIN, Pins and scan | `i_pad_scl`, `i_pad_sda`, `i_dft_scan_mode`, `i_dft_scan_en`, `i_dft_scan_clk`, `i_dft_scan_rst_n` | Peer | Asynchronous pins |
| CLKO, Pin domain clocks | `o_clk_scl`, `o_clk_sda`, `o_rst_n_scl`, `o_sda_pin` | This module | Clock tree roots |
| TPAD, Target request | `i_tgt_sda`, `i_tgt_sda_oe`, `i_tgt_flt_dis`, `i_tgt_en`, `i_tgt_clr`, `i_start_set`, `i_start_clr` | Peer | Registered on SCL edges |
| CPAD, Controller request | `i_ctrl_scl`, `i_ctrl_scl_oe`, `i_ctrl_sda`, `i_ctrl_sda_oe`, `i_ctrl_pu_en`, `i_ctrl_hk_en`, `i_drv_sel`, `i_role_sel` | Peer | Registered levels |
| SYNC, Synchronized lines | `o_scl_sync`, `o_sda_sync` | This module | Levels |
| PADO, Pad drive | `o_pad_scl`, `o_pad_scl_oe`, `o_pad_sda`, `o_pad_sda_oe` | This module | TOP section 6.5 |
| PADC, Pad options | `o_pad_scl_pu_en`, `o_pad_scl_hk_en`, `o_pad_sda_pu_en`, `o_pad_sda_hk_en`, `o_pad_drv_sel`, `o_pad_flt_dis` | This module | TOP section 6.5 |
| CFGP, Settings | `i_cfg_pad` | Peer | Quasi-static |

- **Reset path:** `o_rst_n_scl` is the core reset outside scan mode. Its release needs no synchronizer, because the target enable is 0 at that time (TOP section 7.3).

### 5.3 As-built ports

In 5.1 the rows `i_cfg_pad` stand for groups of ports. The RTL has the single ports below in their place.

The table is read from the port list of the RTL. Direction and range are those of the code; the function is the comment of the port group. All ports of this table are levels or one-cycle strobes of the clock domain of their group; the names `_we`, `_req`, `_start` and `_done` mark strobes and `_toggle` marks a change of level for each event.

| Port | Direction | Range | Port group | Connected to |
|---|---|---|---|---|
| `i_tgt_oe_wait` | input | 1 bit | Target request; vectors are {falling edge flop, rising edge flop} | u_tgt_sdr `o_tgt_oe_wait` |
| `i_tgt_one_n` | input | [1:0] | Target request; vectors are {falling edge flop, rising edge flop} | u_tgt_sdr `o_tgt_one_n` |
| `i_cfg_bus_type` | input | [1:0] | Settings, quasi-static | u_csr `o_i3c_config_bus_type`, u_ctrl_cmd `i_cfg_bus_type`, u_ctrl_bit `i_cfg_bus_type` |
| `i_cfg_flt_keep` | input | 1 bit | Settings, quasi-static | u_csr `o_i3c_pad_ctrl_flt_keep`, u_tgt_sdr `i_cfg_flt_keep` |
| `i_cfg_hk_off` | input | 1 bit | Settings, quasi-static | u_csr `o_i3c_pad_ctrl_hk_off` |
| `i_cfg_i2c_scl_pu` | input | 1 bit | Settings, quasi-static | u_csr `o_i3c_pad_ctrl_i2c_scl_pu` |
| `i_cfg_i2c_sda_pu` | input | 1 bit | Settings, quasi-static | u_csr `o_i3c_pad_ctrl_i2c_sda_pu` |
| `o_sts_flt_dis` | output | 1 bit | Status for the register block: filter bypass, SDA enable, SCL enable | u_csr `i_i3c_pad_sts_flt_dis` |
| `o_sts_sda_oe` | output | 1 bit | Status for the register block: filter bypass, SDA enable, SCL enable | u_csr `i_i3c_pad_sts_sda_oe` |
| `o_sts_scl_oe` | output | 1 bit | Status for the register block: filter bypass, SDA enable, SCL enable | u_csr `i_i3c_pad_sts_scl_oe` |
| `o_sts_role` | output | 1 bit | Safety: role that drives the pads now, 1 = controller | u_sfty_mon `i_role_ctrl`, u_sfty_tgt `i_role_sel` |
| `i_sfty_release` | input | 1 bit | Safety: 1 = both output enables are 0 | u_sfty_mon `o_sfty_release` |
| `o_tap_drv` | output | [7:0] | Safety, for the second copy: value, enable, pull-up and keeper flops of the controller stage, 2 bits each | u_sfty_dcls `i_pad_tap` |
| `o_tap_set` | output | [6:0] | Safety, for the second copy: synchronized enable of the target, drive select (2), role, I2C bus, filter off, was controller | u_sfty_dcls `i_pad_tap` |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_EN_CTRL` | 1 | 0, 1 | Command, bit and HDR engines |
| `PARA_EN_TGT` | 1 | 0, 1 | Target engines and detector |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

None: the pad stage only delays, joins and selects signals; the role state machine is in M05.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01 | success: push-pull drive, then release to the pull-up | i_clk_core, i_ctrl_sda, i_ctrl_sda_oe, i_ctrl_pu_en (SDA), o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en | [MWF-01](figures/i3c_pad_wf_ctrl.svg) |
| MWF-02 | MFN-02 | success: acknowledge of a target: driven while SCL is low, released when SCL rises | i_pad_scl, phase, value flops, enable flop, falling edge, enable flop, rising edge, o_pad_sda, o_pad_sda_oe | [MWF-02](figures/i3c_pad_wf_tgt.svg) |
| MWF-03 | MFN-03 | corner: role change while an enable is 1: the role multiplexer waits for released lines | i_clk_core, i_role_sel, i_ctrl_scl_oe, o_pad_scl_oe, o_pad_scl_hk_en, reg_role_sel | [MWF-03](figures/i3c_pad_wf_role.svg) |
| WF-001 | MFN-01, MFN-04 | TOP section 10.3: reset, then I3C bus enable | i_clk_core, i_rst_n_core, i3c_config.bus_type, i3c_hc_ctrl.bus_en, bus free time over, o_pad_drv_sel, o_pad_flt_dis, o_pad_scl, o_pad_scl_oe | [WF-001](../figures/i3c_wf_reset_pad.svg) |
| WF-005 | MFN-01 | TOP section 10.3: SDR write: open-drain header, push-pull data | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-005](../figures/i3c_wf_sdr_write.svg) |
| WF-006 | MFN-02 | TOP section 10.3: SDR read: the target drives data and ends with T = 0 | phase, SCL, SDA, SDA driver, o_pad_sda, o_pad_sda_oe, o_pad_sda_pu_en, o_pad_sda_oe (tgt) | [WF-006](../figures/i3c_wf_sdr_read.svg) |
| WF-012 | MFN-03 | TOP section 10.3: controller role handoff after GETACCCR | phase, SCL, SDA, role state (old), o_pad_scl_oe (old), o_pad_scl_hk_en (old), o_pad_sda_pu_en (old), role state (new), o_pad_scl_oe (new) | [WF-012](../figures/i3c_wf_role_handoff.svg) |

![MWF-01: push-pull drive, then release to the pull-up](figures/i3c_pad_wf_ctrl.svg)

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
   "Request",
   {
    "name": "i_ctrl_sda",
    "wave": "01.....0...."
   },
   {
    "name": "i_ctrl_sda_oe",
    "wave": "01.....0...."
   },
   {
    "name": "i_ctrl_pu_en (SDA)",
    "wave": "10.....1...."
   }
  ],
  [
   "Pad",
   {
    "name": "o_pad_sda",
    "wave": "0.1.......0."
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0..1.....0.."
   },
   {
    "name": "o_pad_sda_pu_en",
    "wave": "1...0...1..."
   }
  ]
 ],
 "head": {
  "text": "MWF-01: push-pull drive, then release to the pull-up"
 },
 "foot": {
  "text": "One cell is one clock cycle. PAD-01 and PAD-05 fix the order."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: acknowledge of a target: driven while SCL is low, released when SCL rises](figures/i3c_pad_wf_tgt.svg)

```wavedrom
{
 "signal": [
  [
   "Bus",
   {
    "name": "i_pad_scl",
    "wave": "01010101"
   },
   {
    "name": "phase",
    "wave": "=.=.=.=.",
    "data": [
     "RnW",
     "ACK",
     "D7",
     "D6"
    ]
   }
  ],
  [
   "Request",
   {
    "name": "value flops",
    "wave": "==......",
    "data": [
     "1",
     "0"
    ]
   },
   {
    "name": "enable flop, falling edge",
    "wave": "0.1....."
   },
   {
    "name": "enable flop, rising edge",
    "wave": "0..1...."
   }
  ],
  [
   "Pad",
   {
    "name": "o_pad_sda",
    "wave": "10......"
   },
   {
    "name": "o_pad_sda_oe",
    "wave": "0.10...."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: acknowledge of a target: driven while SCL is low, released when SCL rises"
 },
 "foot": {
  "text": "One cell is half an SCL period. Each enable flop changes on one edge only; the XOR cell joins them."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-03: the role multiplexer waits for released lines](figures/i3c_pad_wf_role.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p........"
   }
  ],
  [
   "Request",
   {
    "name": "i_role_sel",
    "wave": "10......."
   },
   {
    "name": "i_ctrl_scl_oe",
    "wave": "1...0...."
   }
  ],
  [
   "Pad",
   {
    "name": "o_pad_scl_oe",
    "wave": "1....0..."
   },
   {
    "name": "o_pad_scl_hk_en",
    "wave": "1........"
   }
  ],
  [
   "Role",
   {
    "name": "reg_role_sel",
    "wave": "1.....0.."
   }
  ]
 ],
 "head": {
  "text": "MWF-03: the role multiplexer waits for released lines"
 },
 "foot": {
  "text": "One cell is one clock cycle."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

| Register.field | Access | Use in this module |
|---|---|---|
| `i3c_config.bus_type` | rw | Drive select |
| `i3c_pad_ctrl` | rw | Pull-up, keeper, filter and Fm+ options |
| `i3c_pad_sts` | ro | Pin levels and pad controls |

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-SCL | 12.9 MHz, 24 ns shortest half period | 15 gates | SCL domain flop to pad port, enable after an end-of-data bit of 1: value XOR, value multiplexer, NAND3, AND2, role multiplexer, scan gate; all other cases are shorter; counted from the structure | Part of the 12 ns budget of DP-005 |

Area and power estimate: about 25 flops and 10 library cells, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset clears all enables without a clock.
- On an I2C bus the value outputs are held at 0 and only the enables move.
- A role change that arrives while an enable is 1 waits until both enables are 0.
- Before oe falls, the open-drain pull-up is already on (PAD-05).
- In scan mode the pads are released.
- `i_sfty_release` acts in the same gate as the scan mode. It comes from a flop and changes only one input of the gate. The pull-up and keeper controls do not change.
- m_i3c_sfty_dcls holds a second copy of the controller stage and compares it in every cycle (TOP DEC-051). `o_tap_drv` and `o_tap_set` only read the flops; they change nothing in the path to the pads. The multiplexers and gates behind the flops and the target drive are not part of this copy.
- The first-bit mark ends at the SCL rising edge that releases SDA, so the wait gate is closed before the next falling edge (PAD-10).
- At an SCL rising edge the wait flag may fall while the value rises. The flag must reach the wait gate first (TOP EXC-008). Two buffers in the value input of the gate add margin; they are not in the path to the pad.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-013 | Request of the bit engine: pad value and enable in order |
| MFN-02 | Simulation: TEST-013 | SCL edge or start request: SDA through one XOR cell |
| MFN-03 | Simulation: TEST-013 | Role select: multiplexer switches while both enables are 0 |
| MFN-04 | Simulation: TEST-014 | Reset: enables 0 without a clock |
| MFN-05 | Simulation: TEST-028 | Error of the pad monitor: enables 0 |
| Corner cases of section 11 | Formal | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
