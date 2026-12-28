---
module: "m_i3c_mem"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.2"
---

# M03. m_i3c_mem module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_mem.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_mem` |
| Parent and instance names | m_i3c_fifo / u_mem |
| Purpose | Storage of one queue as a flop array or as an SRAM macro. It is the only technology-dependent storage of the IP. |
| TOP requirements implemented | REQ-CLK-002, REQ-RTL-001 |
| Clock and reset domains | CLK-CORE; no reset on the words |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Flop array | `PARA_MEM_TYPE` = 0 | REQ-RTL-001 |
| MF-02 | SRAM macro | `PARA_MEM_TYPE` = 1 | REQ-CLK-002 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Write | `i_wr_en` = 1 | Word stored | 1 | REQ-CLK-002 |
| MFN-02 | Read | `i_rd_en` = 1 | Word at `o_rd_data` | 1 | REQ-CLK-002 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Storage array | function | Flops with one write enable for each word. With `PARA_MEM_TYPE` = 1 the wrapper of the macro takes its place. | PARA_DEPTH x PARA_WIDTH | port group WR | `reg_mem` (Read register) |
| Read register | function | Selects a word in two 16-to-1 stages (DP-008) and registers it. The first stage uses the address of the cycle before. | Read word, group select | `reg_mem` (Storage array); port group RD | port group RD |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_mem](figures/m_i3c_mem_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_mem_block_diagram.drawio",
  "table_suffix": "M_I3C_MEM",
  "layout": {
    "gap_h": 170,
    "gap_v": 190,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_mem",
      "(m_i3c_mem)"
    ],
    "block_label": [
      "u_mem",
      "(m_i3c_mem)"
    ],
    "block_row": [
      "m_i3c_mem",
      "Storage of one queue as a flop array or as an SRAM macro. It is the only technology-dependent storage of the IP.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_mem frame",
    "Storage of one queue as a flop array or as an SRAM macro. It is the only technology-dependent storage of the IP.",
    "Section 1"
  ],
  "frame_interfaces": [
    "WR",
    "RD"
  ],
  "blocks": [
    {
      "key": "arr",
      "label": [
        "Storage array",
        "(function)"
      ],
      "width": 180,
      "row": 0,
      "col": 0,
      "row_name": "Storage array (function)",
      "function": "Flops with one write enable for each word. With `PARA_MEM_TYPE` = 1 the wrapper of the macro takes its place.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "rd",
      "label": [
        "Read register",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 0,
      "row_name": "Read register (function)",
      "function": "Selects a word in two 16-to-1 stages (DP-008) and registers it. The first stage uses the address of the cycle before.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "WORDS",
      "src": "arr",
      "src_side": "B",
      "dst": "rd",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "WR",
      "block": "arr",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "WR",
        "Write port"
      ]
    },
    {
      "id": "RD",
      "block": "rd",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "RD",
        "Read port"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "WORDS",
      "name": "Stored words",
      "category": "Internal",
      "active": "Storage array starts",
      "signals": "Storage array -> Read register: reg_mem"
    },
    {
      "id": "WR",
      "name": "Write port",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_wr_en, i_wr_addr, i_wr_data"
    },
    {
      "id": "RD",
      "name": "Read port",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_rd_en, i_rd_addr; out: o_rd_data"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_mem. Source: `figures/m_i3c_mem_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_wr_en` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Write enable | m_i3c_fifo |
| `i_wr_addr` | input | log2(PARA_DEPTH) | data, valid with i_wr_en | CLK-CORE | 0 | Write address | m_i3c_fifo |
| `i_wr_data` | input | PARA_WIDTH | data, valid with i_wr_en | CLK-CORE | 0 | Write word | m_i3c_fifo |
| `i_rd_en` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Read enable | m_i3c_fifo |
| `i_rd_addr` | input | log2(PARA_DEPTH) | data, valid with i_rd_en | CLK-CORE | 0 | Read address | m_i3c_fifo |
| `o_rd_data` | output | PARA_WIDTH | data, valid 1 cycle after i_rd_en | CLK-CORE | Unknown | Read word | m_i3c_fifo |

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| WR, Write port | `i_wr_en`, `i_wr_addr`, `i_wr_data` | Peer | No back-pressure |
| RD, Read port | `i_rd_en`, `i_rd_addr`, `o_rd_data` | This module | Data 1 cycle after the enable; it holds its value until the next read |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_DEPTH` | 16 | 4 to 256, power of two | Number of words |
| `PARA_WIDTH` | 32 | 8 to 72 | Word width; with the queue code 39 bits, or 72 bits for the command queue |
| `PARA_MEM_TYPE` | 0 | 0, 1 | Flop array or macro wrapper |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

None: the module is storage only.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01, MFN-02 | success: write, then read of the same word | i_clk_core, i_wr_en, i_wr_addr, i_wr_data, i_rd_en, i_rd_addr, o_rd_data | [MWF-01](figures/i3c_mem_wf_rw.svg) |

![MWF-01: write, then read of the same word](figures/i3c_mem_wf_rw.svg)

```wavedrom
{
 "signal": [
  [
   "Clock",
   {
    "name": "i_clk_core",
    "wave": "p......."
   }
  ],
  [
   "Write",
   {
    "name": "i_wr_en",
    "wave": "01.0...."
   },
   {
    "name": "i_wr_addr",
    "wave": "x==x....",
    "data": [
     "3",
     "4"
    ]
   },
   {
    "name": "i_wr_data",
    "wave": "x==x....",
    "data": [
     "D3",
     "D4"
    ]
   }
  ],
  [
   "Read",
   {
    "name": "i_rd_en",
    "wave": "0..1.0.."
   },
   {
    "name": "i_rd_addr",
    "wave": "x..==x..",
    "data": [
     "3",
     "4"
    ]
   },
   {
    "name": "o_rd_data",
    "wave": "x...==..",
    "data": [
     "D3",
     "D4"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-01: write, then read of the same word"
 },
 "foot": {
  "text": "One cell is one clock cycle. The read word holds until the next read."
 },
 "config": {
  "hscale": 1
 }
}
```

## 9. Registers used

None. The parent supplies all settings.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| CLK-CORE | 600 MHz | 15 gates | Read address to read word, DP-008: about 16 levels for 256 words in one step, about 8 after the split, counted from the structure | Two selection stages. The queue supplies the address one cycle early when the depth is above 16 |

Area and power estimate: depth x width flops, or one macro, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- The words have no reset. The queue never reads a word that was not written.
- Read and write of the same address in one cycle do not occur; the queue prevents them.
- The macro wrapper must keep the read word stable while `i_rd_en` is 0.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-018 | `i_wr_en` = 1: word stored |
| MFN-02 | Simulation: TEST-018 | `i_rd_en` = 1: word at `o_rd_data` |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
| MOI-02 | A macro wrapper is needed for `PARA_MEM_TYPE` = 1 | Author | Closed 2026-12-23: m_vlsit_sfifo_ram_macro (DEC-013) |
