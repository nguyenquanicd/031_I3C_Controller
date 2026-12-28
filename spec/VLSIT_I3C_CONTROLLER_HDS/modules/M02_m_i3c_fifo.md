---
module: "m_i3c_fifo"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.2"
---

# M02. m_i3c_fifo module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. The RTL is `rtl/m_i3c_fifo.sv`; verification results are in `verification/dv_spec.md`.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_fifo` |
| Parent and instance names | m_i3c_host / u_fifo (one instance for each of the 8 queues) |
| Purpose | Synchronous queue with a registered fill level and a prefetched output word. |
| TOP requirements implemented | REQ-FUNC-001, REQ-IF-011, REQ-SAFE-004, REQ-SAFE-005 |
| Clock and reset domains | CLK-CORE, `i_rst_n_core` |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Depth and width by parameter | Power of two | REQ-FUNC-001 |
| MF-02 | First word is visible without a read request | Always | REQ-CLK-002 |
| MF-03 | Synchronous clear | Always | REQ-FUNC-001 |
| MF-04 | Code over word and index (SM-05) | `PARA_ECC` = 1 | REQ-SAFE-004 |
| MF-05 | Lockstep copy without storage | `PARA_COPY` = 1 | REQ-SAFE-005 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Push | `i_push` = 1 and not full | Word stored, level + 1 | 1 | REQ-FUNC-001 |
| MFN-02 | Pop | `i_pop` = 1 and not empty | Next word at the output, level - 1 | 1 | REQ-FUNC-001 |
| MFN-03 | Blocked push | `i_push` = 1 and full | Nothing changes | 0 | REQ-FUNC-001 |
| MFN-04 | Clear | `i_clr` = 1 | Level 0, output not valid | 1 | REQ-FUNC-001 |
| MFN-05 | Correct one wrong bit | One stored bit is wrong | Correct word at the output, `o_ecc_event[0]` | 1 after the word | REQ-SAFE-004 |
| MFN-06 | Report a wrong word | Two wrong bits or a wrong index | `o_ecc_event[1]` | 1 after the word | REQ-SAFE-004 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Write control | function | Blocks a push when the queue is full and advances the write pointer. With `PARA_GROUP` = 1 it keeps the slot at the write pointer free for a head word, puts data words behind it, and makes the group visible when the head word is written (`i_push_head`). | Write pointer (log2 depth) | `reg_full` (Level counter); port group PUSH | `w_wr_en`, `w_wr_addr`, `w_wr_data` (u_mem); `w_push_ok` (Level counter); port group PUSH |
| u_mem | instance (`m_i3c_mem`) | Stores the words. | See M03 | `w_wr_en`, `w_wr_addr`, `w_wr_data` (Write control); `w_rd_en`, `w_rd_addr` (Prefetch register) | `w_rd_data` (Prefetch register) |
| Prefetch register | function | Reads ahead so that the first word is always at the output. It keeps one more word in reserve while a read runs. | Read pointer, 2 output words, 2 valid flags | `w_rd_data` (u_mem); `reg_empty` (Level counter); port group POP | `w_rd_en`, `w_rd_addr` (u_mem); `w_pop_ok` (Level counter); port group POP |
| Level counter | function | Counts up at a push and down at a pop. Both together leave it unchanged. Full and empty are registered. | Level (log2 depth + 1), full, empty | `w_push_ok` (Write control); `w_pop_ok` (Prefetch register); port group LVL | `reg_full` (Write control); `reg_empty` (Prefetch register); port group LVL |
| u_i3c_sfty_ecc_enc, u_i3c_sfty_ecc_dec | instance (`m_i3c_sfty_ecc`) | Make the code of a pushed word, and check and correct the read word. Only with `PARA_ECC` = 1. | None (syndrome register in this module) | `w_wr_idx` (Write control); `w_mem_word` (u_mem) | `w_wr_word` (u_mem); `w_rd_data` (Prefetch register); port group SAFE |

The port groups are listed in section 5.2.

### 4.2 Block diagram

![Block diagram of m_i3c_fifo](figures/m_i3c_fifo_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_fifo_block_diagram.drawio",
  "table_suffix": "M_I3C_FIFO",
  "layout": {
    "gap_h": 170,
    "gap_v": 190,
    "margin": 40,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_fifo",
      "(m_i3c_fifo)"
    ],
    "block_label": [
      "u_fifo",
      "(m_i3c_fifo)"
    ],
    "block_row": [
      "m_i3c_fifo",
      "Synchronous queue with a registered fill level and a prefetched output word.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_fifo frame",
    "Synchronous queue with a registered fill level and a prefetched output word.",
    "Section 1"
  ],
  "frame_interfaces": [
    "PUSH",
    "POP",
    "LVL"
  ],
  "blocks": [
    {
      "key": "wr",
      "label": [
        "Write control",
        "(function)"
      ],
      "width": 180,
      "row": 0,
      "col": 0,
      "row_name": "Write control (function)",
      "function": "Blocks a push when the queue is full and advances the write pointer.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "mem",
      "label": [
        "u_mem",
        "(m_i3c_mem)"
      ],
      "width": 160,
      "row": 0,
      "col": 1,
      "row_name": "u_mem (m_i3c_mem)",
      "function": "Stores the words.",
      "source": "Section 4.1"
    },
    {
      "key": "pf",
      "label": [
        "Prefetch register",
        "(function)"
      ],
      "width": 220,
      "row": 0,
      "col": 2,
      "row_name": "Prefetch register (function)",
      "function": "Reads ahead so that the first word is always at the output. It keeps one more word in reserve while a read runs.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "lvl",
      "label": [
        "Level counter",
        "(function)"
      ],
      "width": 180,
      "row": 1,
      "col": 1,
      "row_name": "Level counter (function)",
      "function": "Counts up at a push and down at a pop. Both together leave it unchanged. Full and empty are registered.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "WMEM",
      "src": "wr",
      "src_side": "R",
      "dst": "mem",
      "dst_side": "L"
    },
    {
      "id": "RMEM",
      "src": "mem",
      "src_side": "R",
      "dst": "pf",
      "dst_side": "L"
    },
    {
      "id": "INC",
      "src": "wr",
      "src_side": "B",
      "dst": "lvl",
      "dst_side": "L"
    },
    {
      "id": "DEC",
      "src": "pf",
      "src_side": "B",
      "dst": "lvl",
      "dst_side": "R"
    }
  ],
  "externals": [
    {
      "id": "PUSH",
      "block": "wr",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "PUSH",
        "Push port"
      ]
    },
    {
      "id": "POP",
      "block": "pf",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "POP",
        "Pop port"
      ]
    },
    {
      "id": "LVL",
      "block": "lvl",
      "side": "B",
      "dir": "out",
      "pos": 0,
      "text": [
        "LVL",
        "Level and clear"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "WMEM",
      "name": "Memory write",
      "category": "Internal",
      "active": "Write control starts",
      "signals": "Write control -> u_mem: w_wr_en, w_wr_addr, w_wr_data"
    },
    {
      "id": "RMEM",
      "name": "Memory read",
      "category": "Internal",
      "active": "u_mem starts",
      "signals": "u_mem -> Prefetch register: w_rd_data; Prefetch register -> u_mem: w_rd_en, w_rd_addr"
    },
    {
      "id": "INC",
      "name": "Accepted push",
      "category": "Internal",
      "active": "Write control starts",
      "signals": "Write control -> Level counter: w_push_ok; Level counter -> Write control: reg_full"
    },
    {
      "id": "DEC",
      "name": "Accepted pop",
      "category": "Internal",
      "active": "Prefetch register starts",
      "signals": "Prefetch register -> Level counter: w_pop_ok; Level counter -> Prefetch register: reg_empty"
    },
    {
      "id": "PUSH",
      "name": "Push port",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_push, i_push_data; out: o_full"
    },
    {
      "id": "POP",
      "name": "Pop port",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_pop; out: o_valid, o_pop_data"
    },
    {
      "id": "LVL",
      "name": "Level and clear",
      "category": "Port",
      "active": "This module",
      "signals": "in: i_clr; out: o_level"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_fifo. Source: `figures/m_i3c_fifo_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | clock | CLK-CORE | Running | Core clock | Parent `i_clk_core` |
| `i_rst_n_core` | input | 1 | reset | CLK-CORE | 0 in reset | Core reset, active low | Parent `i_rst_n_core` |
| `i_push` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Stores `i_push_data` | Parent |
| `i_push_data` | input | PARA_WIDTH | data, valid with i_push | CLK-CORE | 0 | Word to store | Parent |
| `i_push_head` | input | 1 | level, valid with i_push | CLK-CORE | 0 | The word is the head word of a group; used only with `PARA_GROUP` = 1 | Parent |
| `o_full` | output | 1 | level | CLK-CORE | 0 | No space | Parent |
| `o_dat_full` | output | 1 | level | CLK-CORE | 0 | No space for a data word of a group; the slot of the head word is kept free | Parent |
| `i_pop` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Removes the first word | Parent |
| `o_valid` | output | 1 | level | CLK-CORE | 0 | `o_pop_data` is valid | Parent |
| `o_pop_data` | output | PARA_WIDTH | data, valid with o_valid | CLK-CORE | 0 | First word | Parent |
| `o_level` | output | log2(PARA_DEPTH) + 1 | level | CLK-CORE | 0 | Number of stored words | Parent |
| `i_clr` | input | 1 | pulse, 1 cycle | CLK-CORE | 0 | Empties the queue | Parent |
| `i_mem_word` | input | 72 | data, valid with o_mem_use of the first copy | CLK-CORE | 0 | Word of the memory of the first copy, used only with `PARA_COPY` = 1 | Parent |
| `o_mem_ctl` | output | 26 | level | CLK-CORE | 0 | {write, read, write address, read address, code} for the compare | Parent |
| `o_mem_word` | output | 72 | data, valid with o_mem_use | CLK-CORE | 0 | Stored word in front of the check, with the test error | Parent |
| `o_mem_use` | output | 1 | level | CLK-CORE | 0 | A word of the memory is used in this cycle | Parent |
| `i_ecc_flip` | input | 2 | level | CLK-CORE | 0 | Test error: bits of the stored word to invert | Parent |
| `o_ecc_event` | output | 2 | pulse, 1 cycle | CLK-CORE | 0 | {uncorrectable word, corrected word} | Parent |

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| PUSH, Push port | `i_push`, `i_push_data`, `o_full` | Peer | A push is accepted when `o_full` is 0 |
| POP, Pop port | `i_pop`, `o_valid`, `o_pop_data` | This module | A pop is accepted when `o_valid` is 1 |
| LVL, Level and clear | `o_level`, `i_clr` | This module | Clear wins over push and pop |
| SAFE, Code and lockstep | `i_mem_word`, `o_mem_ctl`, `o_mem_word`, `o_mem_use`, `i_ecc_flip`, `o_ecc_event` | This module | No handshake; 0 with `PARA_ECC` = 0 |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_DEPTH` | 16 | 4 to 256, power of two | Number of words and pointer width |
| `PARA_WIDTH` | 32 | 8 to 64 | Word width |
| `PARA_MEM_TYPE` | 0 | 0, 1 | Passed to u_mem; the latency at the ports does not change |
| `PARA_GROUP` | 0 | 0, 1 | 1: data words stay hidden until the head word of their group is written in front of them (IBI queue) |
| `PARA_ECC` | 0 | 0, 1 | 1: code of 7 bits (8 bits for 64-bit words) in each stored word |
| `PARA_COPY` | 0 | 0, 1 | 1: copy of the lockstep; it has no memory and uses `i_mem_word`. Needs `PARA_ECC` = 1 |

The port list does not change with a parameter. Ports of a removed function are tied to 0.

## 7. FSMs

None: the queue is controlled by two pointers, a counter and two valid flags.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-01, MFN-02 | success: two pushes into an empty queue, then two pops | i_clk_core, i_push, i_push_data, o_full, o_level, i_pop, o_valid, o_pop_data | [MWF-01](figures/i3c_fifo_wf_push_pop.svg) |
| MWF-02 | MFN-03, MFN-04 | error: push into a full queue; corner: clear: blocked push, push with pop at full, clear | i_clk_core, i_push, i_push_data, o_full, o_level, i_pop, o_valid, o_pop_data, i_clr | [MWF-02](figures/i3c_fifo_wf_full.svg) |

![MWF-01: two pushes into an empty queue, then two pops](figures/i3c_fifo_wf_push_pop.svg)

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
   "Push",
   {
    "name": "i_push",
    "wave": "01.0......"
   },
   {
    "name": "i_push_data",
    "wave": "x==x......",
    "data": [
     "D0",
     "D1"
    ]
   },
   {
    "name": "o_full",
    "wave": "0........."
   }
  ],
  [
   "Level",
   {
    "name": "o_level",
    "wave": "=.==...==.",
    "data": [
     "0",
     "1",
     "2",
     "1",
     "0"
    ]
   }
  ],
  [
   "Pop",
   {
    "name": "i_pop",
    "wave": "0.....1.0."
   },
   {
    "name": "o_valid",
    "wave": "0...1...0."
   },
   {
    "name": "o_pop_data",
    "wave": "x...=..=x.",
    "data": [
     "D0",
     "D1"
    ]
   }
  ]
 ],
 "head": {
  "text": "MWF-01: two pushes into an empty queue, then two pops"
 },
 "foot": {
  "text": "One cell is one clock cycle. The first word appears 3 cycles after its push."
 },
 "config": {
  "hscale": 1
 }
}
```

![MWF-02: blocked push, push with pop at full, clear](figures/i3c_fifo_wf_full.svg)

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
   "Push",
   {
    "name": "i_push",
    "wave": "01..0...."
   },
   {
    "name": "i_push_data",
    "wave": "x===x....",
    "data": [
     "D15",
     "D16",
     "D17"
    ]
   },
   {
    "name": "o_full",
    "wave": "0.1.0...."
   }
  ],
  [
   "Level",
   {
    "name": "o_level",
    "wave": "=.=.=..=.",
    "data": [
     "15",
     "16",
     "15",
     "0"
    ]
   }
  ],
  [
   "Pop",
   {
    "name": "i_pop",
    "wave": "0..10...."
   },
   {
    "name": "o_valid",
    "wave": "1......0."
   },
   {
    "name": "o_pop_data",
    "wave": "=...=..x.",
    "data": [
     "D0",
     "D1"
    ]
   }
  ],
  [
   "Control",
   {
    "name": "i_clr",
    "wave": "0.....10."
   }
  ]
 ],
 "head": {
  "text": "MWF-02: blocked push, push with pop at full, clear"
 },
 "foot": {
  "text": "One cell is one clock cycle. PARA_DEPTH = 16."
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
| CLK-CORE | 600 MHz | 15 gates | Level and pointer to full flag, DP-007: about 10 levels (9-bit count), counted from the structure | Registered flags, computed from the next level |

Area and power estimate: depth x width storage flops plus about 100 flops for each instance, at the default parameters. Flops hold their value when their block is idle. Nothing has been synthesized.

## 11. Reset, errors and corner cases

- Reset and clear set the level to 0. The storage is not cleared.
- A push and a pop in the same cycle are both done when the queue is neither full nor empty.
- At full, a push is blocked even if a pop comes in the same cycle.
- A word pushed into an empty queue reaches the output after 3 cycles.
- Pointers return to 0 by dropping the carry, because the depth is a power of two.
- With `PARA_ECC` = 1 the index in the code is the pointer with its carry bit, so a word from a wrong place or from the round before is found.
- An uncorrectable word is passed on unchanged and reported one cycle later. The safety monitor then stops new commands.
- The code adds no cycle. The correction is in the path from the storage to the output word.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 | Simulation: TEST-001, TEST-021 | `i_push` = 1 and not full: word stored, level + 1 |
| MFN-02 | Simulation: TEST-001, TEST-021 | `i_pop` = 1 and not empty: next word at the output, level - 1 |
| MFN-03 | Simulation: TEST-001, TEST-021 | `i_push` = 1 and full: nothing changes |
| MFN-04 | Simulation: TEST-001, TEST-021 | `i_clr` = 1: level 0, output not valid |
| MFN-05, MFN-06 | Simulation: TEST-025 | One and two wrong bits, wrong index: correction or report |
| Corner cases of section 11 | Formal | Each statement holds |

The test IDs are in TOP section 15.2. The tests and their results are in `verification/dv_spec.md` of the IP.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
