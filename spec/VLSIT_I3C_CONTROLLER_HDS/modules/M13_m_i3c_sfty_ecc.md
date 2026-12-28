---
module: "m_i3c_sfty_ecc"
top_specification: "../VLSIT_I3C_CONTROLLER_HDS.md"
revision: "0.1"
---

# M13. m_i3c_sfty_ecc module specification

This file is one part of the IP specification. The [TOP specification](../VLSIT_I3C_CONTROLLER_HDS.md) holds the requirements, registers and targets of the whole IP and has priority. Section 18 there defines the safety mechanisms. The RTL is `rtl/m_i3c_sfty_ecc.sv`. The safety functions are not verified yet; the tests are in TOP section 15.2.

## 1. Overview

| Item | Value |
|---|---|
| Module | `m_i3c_sfty_ecc` |
| Parent and instance names | m_i3c_fifo / u_i3c_sfty_ecc_enc, u_i3c_sfty_ecc_dec; m_i3c_sfty_mon / u_i3c_sfty_ecc_addr, u_i3c_sfty_ecc_wdata, u_i3c_sfty_ecc_rdata |
| Purpose | Code generator and checker for single error correction and double error detection (SECDED). One module gives the code, the syndrome and the corrected word. |
| TOP requirements implemented | REQ-SAFE-002, REQ-SAFE-004 |
| Clock and reset domains | None; combinational |

## 2. Features

| Feature ID | Feature | Configuration or applicability | Requirement |
|---|---|---|---|
| MF-01 | Code of 7 bits for up to 57 data bits | `PARA_CODE_W` = 7 | REQ-SAFE-002, REQ-SAFE-004 |
| MF-02 | Code of 8 bits for up to 72 data bits | `PARA_CODE_W` = 8 | REQ-SAFE-004 |
| MF-03 | Fixed inversion, so that a word of all 0 or all 1 is not valid | Always | REQ-SAFE-002 |

## 3. Functions

| Function ID | Function | Trigger | Observable result | Latency (cycles) | Requirement |
|---|---|---|---|---|---|
| MFN-01 | Code | Any change of `i_data` | `o_code` | 0 | REQ-SAFE-002, REQ-SAFE-004 |
| MFN-02 | Check and correct | `i_code` differs from the code | `o_syn`, corrected `o_word` | 0 | REQ-SAFE-004 |
| MFN-03 | Classify | Registered syndrome at `i_syn` | `o_cor` or `o_unc` | 0 | REQ-SAFE-002, REQ-SAFE-004 |

Latency counts cycles of the clock domain of the function.

## 4. Architecture

### 4.1 Function blocks and child instances

| Block | Type | Function | State elements | Inputs (from) | Outputs (to) |
|---|---|---|---|---|---|
| Code rows | function | One parity tree for each code bit over the selected data bits, with the fixed inversion. | None | port group DATA | `o_code`, `o_syn` (Correction); port group CODE |
| Correction | function | Compares the syndrome with the column of each data bit and inverts the bit that matches. | None | `o_syn` (Code rows); port group DATA | port group CODE |
| Classification | function | One wrong bit when the registered syndrome equals a column of a data bit or of a code bit; any other value that is not 0 cannot be corrected. | None | port group FLAG | port group FLAG |

The port groups are listed in section 5.2.

**Construction.** Each bit of the word has its own column with an odd number of ones; the columns of the code bits have one. The index bits have columns with an even number of ones, 7 code bits: 0000011, 0000110, 0001100, 0011000, 0110000, 1100000, 1000111, 1001101, 1011001; 8 code bits: 00000011 and its shifts up to 11000000, then 10000111 and 10001101, from the lowest index bit up. A sum of index columns is even, so it never equals the column of a word bit or of a code bit, and a word from a wrong place is never corrected. Two wrong bits give an even number of ones, which is never a column. The masks are constants in the RTL, one for each code bit. The lowest bits of the masks do not depend on the data width, so section 18.3 of the TOP specification lists the masks for 24 and 32 data bits. The inversion is 0x2A.

### 4.2 Block diagram

![Block diagram of m_i3c_sfty_ecc](figures/m_i3c_sfty_ecc_block_diagram.svg)

```json
{
  "page_name": "BLOCK_DIAGRAM",
  "out_name": "m_i3c_sfty_ecc_block_diagram.drawio",
  "table_suffix": "M_I3C_SFTY_ECC",
  "layout": {
    "gap_h": 170,
    "gap_v": 170,
    "margin": 60,
    "block_h": 60
  },
  "top": {
    "frame_label": [
      "u_i3c_sfty_ecc",
      "(m_i3c_sfty_ecc)"
    ],
    "block_label": [
      "u_i3c_sfty_ecc",
      "(m_i3c_sfty_ecc)"
    ],
    "block_row": [
      "m_i3c_sfty_ecc",
      "Code generator and checker, combinational.",
      "Section 1"
    ]
  },
  "frame_row": [
    "m_i3c_sfty_ecc frame",
    "Code generator and checker, combinational.",
    "Section 1"
  ],
  "frame_interfaces": [
    "DATA",
    "CODE",
    "REGSY",
    "FLAG"
  ],
  "blocks": [
    {
      "key": "row",
      "label": [
        "Code rows",
        "(function)"
      ],
      "width": 140,
      "row": 0,
      "col": 0,
      "row_name": "Code rows (function)",
      "function": "One parity tree for each code bit, with the fixed inversion.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "cor",
      "label": [
        "Correction",
        "(function)"
      ],
      "width": 120,
      "row": 0,
      "col": 1,
      "row_name": "Correction (function)",
      "function": "Inverts the data bit that the syndrome names.",
      "source": "Section 4.1",
      "block_type": "function"
    },
    {
      "key": "cls",
      "label": [
        "Classification",
        "(function)"
      ],
      "width": 140,
      "row": 1,
      "col": 0,
      "row_name": "Classification (function)",
      "function": "Correctable or not, from the registered syndrome.",
      "source": "Section 4.1",
      "block_type": "function"
    }
  ],
  "connectors": [
    {
      "id": "SYN",
      "src": "row",
      "src_side": "R",
      "dst": "cor",
      "dst_side": "L"
    },
    {
      "id": "COLS",
      "src": "row",
      "src_side": "B",
      "dst": "cls",
      "dst_side": "T"
    }
  ],
  "externals": [
    {
      "id": "DATA",
      "block": "row",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "DATA",
        "Data and code"
      ]
    },
    {
      "id": "CODE",
      "block": "cor",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "CODE",
        "Code and word"
      ]
    },
    {
      "id": "REGSY",
      "block": "cls",
      "side": "L",
      "dir": "in",
      "pos": 0,
      "text": [
        "REGSY",
        "Registered syndrome"
      ]
    },
    {
      "id": "FLAG",
      "block": "cls",
      "side": "R",
      "dir": "out",
      "pos": 0,
      "text": [
        "FLAG",
        "Flags"
      ]
    }
  ],
  "nets": [],
  "interfaces": [
    {
      "id": "SYN",
      "name": "Syndrome",
      "category": "Internal",
      "active": "Code rows starts",
      "signals": "Code rows -> Correction: o_syn"
    },
    {
      "id": "COLS",
      "name": "Columns",
      "category": "Internal",
      "active": "Code rows starts",
      "signals": "Code rows -> Classification: w_col"
    },
    {
      "id": "DATA",
      "name": "Data and code",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_data, i_code"
    },
    {
      "id": "CODE",
      "name": "Code and word",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_code, o_syn, o_word"
    },
    {
      "id": "REGSY",
      "name": "Registered syndrome",
      "category": "Port",
      "active": "Peer",
      "signals": "in: i_syn"
    },
    {
      "id": "FLAG",
      "name": "Flags",
      "category": "Port",
      "active": "This module",
      "signals": "out: o_cor, o_unc"
    }
  ],
  "legend_note": "Dashed boxes are logic written in this module, solid boxes are instances. Clock and reset reach every block and are not drawn.",
  "library_sha256": "15DFB183E267D2A94F8CAB316E01EB3D2E9D2F9C006DC816790A394F4123506C"
}
```

*Figure 4-2. Block diagram of m_i3c_sfty_ecc. Source: `figures/m_i3c_sfty_ecc_block_diagram.drawio` (draw.io, VLSIT library, drawn by `vlsit_spec_diagram.py`).*

## 5. Interface

### 5.1 Port table

| Port | Direction | Width | Signal type | Clock domain | Reset value | Function | Connected to |
|---|---|---|---|---|---|---|---|
| `i_data` | input | [PARA_DATA_W-1:0] | level | Combinational, clock of the parent | 0 | Data with its index, and the code that came with it | Parent |
| `i_code` | input | [PARA_CODE_W-1:0] | level | Combinational, clock of the parent | 0 | Data with its index, and the code that came with it | Parent |
| `o_code` | output | [PARA_CODE_W-1:0] | level | Combinational, clock of the parent | 0 | Code of the data, syndrome and corrected word | Parent |
| `o_syn` | output | [PARA_CODE_W-1:0] | level | Combinational, clock of the parent | 0 | Code of the data, syndrome and corrected word | Parent |
| `o_word` | output | [PARA_WORD_W-1:0] | level | Combinational, clock of the parent | 0 | Code of the data, syndrome and corrected word | Parent |
| `i_syn` | input | [PARA_CODE_W-1:0] | level | Combinational, clock of the parent | 0 | Flags of a syndrome that the user has registered | Parent |
| `o_cor` | output | 1 bit | level | Combinational, clock of the parent | 0 | Flags of a syndrome that the user has registered | Parent |
| `o_unc` | output | 1 bit | level | Combinational, clock of the parent | 0 | Flags of a syndrome that the user has registered | Parent |

The table is read from the port list of the RTL; the function is the comment of the port group.

### 5.2 Interface groups and protocol

| Group | Ports | Active side | Protocol |
|---|---|---|---|
| DATA, Data and code | `i_data`, `i_code` | Peer | None, combinational |
| CODE, Code and word | `o_code`, `o_syn`, `o_word` | This module | None, combinational |
| FLAG, Classification | `i_syn`, `o_cor`, `o_unc` | This module | The parent registers `o_syn` and returns it in the next cycle |

## 6. Parameters

| Parameter | Default | Legal values | Effect on ports, logic and latency |
|---|---|---|---|
| `PARA_DATA_W` | 32 | 8 to 57 with 7 code bits, 8 to 72 with 8 code bits | Number of data bits, the word in the low bits and an index above it |
| `PARA_WORD_W` | 32 | 1 to PARA_DATA_W | Number of low data bits that can be corrected. A wrong bit above them
  // is an uncorrectable error, because the index comes from the reader |
| `PARA_CODE_W` | 7 | 7 or 8 | Number of code bits |

`PARA_DATA_W` includes the index bits of a queue word. `PARA_WORD_W` is the part that is corrected; a wrong index bit is reported and not corrected.

## 7. FSMs

None: the module has no state.

## 8. Waveforms

Figures with a WF number belong to the TOP specification.

| WF ID | Function | Scenario | Signals | Figure |
|---|---|---|---|---|
| MWF-01 | MFN-02, MFN-03 | error: one wrong bit is corrected and reported | i_clk_core, i_data, i_code, o_syn, o_word, i_syn, o_cor, o_unc | [MWF-01](figures/i3c_sfty_ecc_wf_cor.svg) |

![MWF-01: one wrong bit in a word](figures/i3c_sfty_ecc_wf_cor.svg)

```wavedrom
{
 "signal": [
  {
   "name": "i_clk_core",
   "wave": "p....."
  },
  {
   "name": "i_data",
   "wave": "x=.x..",
   "data": [
    "D+err"
   ]
  },
  {
   "name": "i_code",
   "wave": "x=.x..",
   "data": [
    "code of D"
   ]
  },
  {
   "name": "o_syn",
   "wave": "x=.x..",
   "data": [
    "column"
   ]
  },
  {
   "name": "o_word",
   "wave": "x=.x..",
   "data": [
    "D"
   ]
  },
  {
   "name": "i_syn",
   "wave": "0.=.0.",
   "data": [
    "column"
   ]
  },
  {
   "name": "o_cor",
   "wave": "0.1.0."
  },
  {
   "name": "o_unc",
   "wave": "0....."
  }
 ],
 "head": {
  "text": "MWF-01: one wrong bit in a word"
 },
 "foot": {
  "text": "The clock is that of the parent, which registers o_syn and returns it at i_syn."
 },
 "config": {
  "hscale": 1
 }
}
```


## 9. Registers used

None.

## 10. PPA

| Clock domain | Target frequency | Depth target (TOP 13.1) | Deepest path of this module (estimate and method) | Decision |
|---|---|---|---|---|
| Clock of the parent | 600 MHz | 15 gates | Data to corrected word: parity tree of about 36 bits (6 gates), compare of the syndrome (3), correction (1); counted from the structure | The flags use the registered syndrome, so that they do not add to this path |

Area estimate: about 7 or 8 parity trees of half the data width each, and one compare for each corrected bit. Nothing has been synthesized for this estimate.

## 11. Reset, errors and corner cases

- Without an error the syndrome is 0 and both flags are 0.
- Three or more wrong bits can look like one wrong bit. The queue code then corrects to a wrong word; this residual fault is counted in the safety analysis.
- A wrong bit of the code itself gives `o_cor` = 1 and leaves the word unchanged.
- A wrong index is not corrected: more than one index bit differs in general, and a single one is treated as an error that cannot be corrected.

## 12. Verification notes

| Item | Method | Check |
|---|---|---|
| MFN-01 to MFN-03 | Exhaustive check of one and two wrong bits for the used widths (TEST-025) | Every single error is corrected, every double error is reported |
| Corner cases of section 11 | Simulation, assertions | Each statement holds |

The test IDs are in TOP section 15.2. None of them has been run for this module yet.

## 13. Open items

| ID | Item | Owner | Status |
|---|---|---|---|
| MOI-01 | Logic depth and area are estimates; confirm them by synthesis when a library is chosen | IP owner | Open |
