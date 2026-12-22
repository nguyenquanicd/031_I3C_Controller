# I3C Basic - Differences Between v1.0, v1.1.1 and v1.2

Independent engineering notes by VLSI Technology. Not a copy or substitute of the MIPI specification; MIPI Alliance holds the copyright of the specification. Read the official specification for normative text.

- Official source: https://www.mipi.org/specifications/i3c-sensor-specification
- Terms of use of the public I3C Basic edition: https://www.mipi.org/terms-conditions-i3c-basic
- Versions consulted: I3C Basic v1.0 (2018), I3C Basic v1.1.1 (2021), I3C Basic v1.2 (2024)
- Date: 2026-12-23

## 0. Scope and method

- VLSIT compared the three public editions item by item for the features a controller or target IP needs. The
  list is not a full change log; the v1.2 annex on changes [v1.2 Annex A, PDF p441-442] and the preface of each
  edition remain the reference.
- Locators use PDF page numbers (printed = PDF - 14 for v1.0 and v1.2, PDF - 18 for v1.1.1).
- Labels: ADDED, CHANGED, RENAMED, DEPRECATED, REMOVED (from Basic), MOVED (same content, new place).

## 1. Overall structure

| Edition | Body layout | Relation to full I3C | Locator |
|---|---|---|---|
| v1.0 | §5.1 SDR, §5.2 HDR; HDR-DDR and timing control left out | not a strict subset of full I3C v1.0 (it had a few Basic-only additions) | [v1.0 TOC, PDF p5-8] |
| v1.1.1 | same numbering as full I3C v1.1.1 (§5.1.x SDR, §5.2 HDR, §5.3 Multi-Lane); removed parts keep their headings | strict subset of full I3C v1.1.1 | [v1.1.1 preface §4.3, PDF p20] |
| v1.2 | core in §4.3; assigned values in §5; every optional feature moved to §6 as F001..F010 | subset of full I3C v1.2 | [v1.2 Annex A, PDF p441] |

## 2. v1.0 -> v1.1.1

### 2.1 Terminology

| Item | v1.0 | v1.1.1 | Label | Locator |
|---|---|---|---|---|
| Device roles | Master / Slave, Main Master, Secondary Master | Controller / Target, Primary Controller, Secondary Controller, Active Controller | RENAMED | [v1.1.1 §2.2, PDF p28-30] |
| DEFSLVS (0x08) | DEFSLVS | DEFTGTS | RENAMED | [v1.1.1 PDF p152] |
| GETACCMST (0x91) | GETACCMST | GETACCCR | RENAMED | [v1.1.1 PDF p168] |
| GETHDRCAP (0x95) | GETHDRCAP, excluded from Basic | GETCAPS, required for v1.1+ Targets | RENAMED + CHANGED | [v1.1.1 PDF p181] |
| Mastership request | "request to be current master" | Controller Role Request (CRR) | RENAMED | [v1.1.1 §5.1.6.3, PDF p106] |
| Error names | S0..S6 (slave), M0..M2 (master) | TE0..TE6, DBR (target), CE0..CE3 (controller) | RENAMED + ADDED | [v1.0 Tables 52-53, PDF p102-105], [v1.1.1 Table 59 p227, Table 60 p233] |
| BCR[5] | HDR capable | advanced capabilities (GETCAPS defining bytes) | CHANGED | [v1.1.1 Table 4, PDF p53] (verify table number) |
| BCR[4] | bridge device | virtual Target support | CHANGED | same |

### 2.2 Features added in Basic v1.1.1

| Feature | Notes | Locator (v1.1.1) |
|---|---|---|
| HDR-DDR (ENTHDR0) | was excluded in Basic v1.0 | [§5.2.2, PDF p273] |
| HDR-BT (ENTHDR3) | new bulk transport mode | [§5.2.4, PDF p319] |
| Multi-Lane (for HDR-BT only in Basic) | MLANE CCC 0x2D / 0x9D | [§5.3, PDF p353] |
| Timing control, Async Mode 0 only | SETXTIME / GETXTIME become conditional | [§5.1.8, PDF p119-121] |
| Group addressing | SETGRPA, RSTGRPA, DEFGRPA; GETCAP2[5:4] | [§5.1.4.4, PDF p92] |
| Target reset | RSTACT (0x2A / 0x9A) and Target Reset Pattern | [§5.1.9.3.26, PDF p207], [§5.1.11, PDF p238-242] |
| Virtual Targets and composite devices | BCR[4], VTCAPS | [§5.1.2.1.2, PDF p60] |
| Passive Hot-Join | alternative Hot-Join timing | [§5.1.5.3, PDF p99] |
| Pending Read Notification | MDB group 3'b101 | [§5.1.6.2.2, PDF p104] |
| MDB value table | defined MDB groups | [Table 13, PDF p103] |
| Spike-filter disable rule | first 7'h7E/W uses slow OD timing | [§5.1.2.1.1, PDF p59] |
| tHIGH_INIT | 200 ns min for the first broadcast header | [Table 86, PDF p384] (verify) |
| New CCCs | SETBUSCON 0x0C, ENDXFER 0x12 / 0x92, SETROUTE 0x96, RSTACT, group CCCs, MLANE | [Table 16, PDF p135-142] |
| GETSTATUS / GETMXDS / GETCAPS defining bytes | PRECR, CRHDLY, CRCAPS, VTCAPS, TESTPAT and others | [PDF p162-185] |
| Handoff preparation steps | pre-handoff flow, timed handoff | [§5.1.7.1-5.1.7.2, PDF p108-113] |
| Error type CE3 and DBR | failed handoff, dead bus recovery | [§5.1.10, PDF p227-234] |

### 2.3 Status changes in the CCC table (v1.0 -> v1.1.1)

| CCC | v1.0 | v1.1.1 | Label |
|---|---|---|---|
| ENTAS0 (0x02 / 0x82) | required | conditional (if other ENTASx supported) | CHANGED |
| ENTDAA 0x07 | required | required with note 9 (static-address-only devices may skip) | CHANGED |
| RSTDAA direct 0x86 | required | deprecated: v1.1 Controllers must not use it | DEPRECATED |
| SETDASA 0x87 | N (not required) | optional | CHANGED |
| SETNEWDA 0x88 | required | conditional (if ENTDAA supported) | CHANGED |
| GETPID / GETBCR / GETDCR | required | conditional (if ENTDAA supported) | CHANGED |
| DEFTGTS 0x08 | N | conditional (if Secondary Controllers exist) | CHANGED |
| GETACCCR 0x91 | N | conditional (Secondary Controllers) | CHANGED |
| GETCAPS 0x95 | excluded | conditional: all v1.1+ Targets | CHANGED |
| SETXTIME / GETXTIME | excluded | conditional (if a timing mode supported) | CHANGED |
| ENTHDR0 / ENTHDR3 | not supported (detect only) | conditional on mode support | CHANGED |
| SETAASA 0x29 | listed, status unmarked | optional | CHANGED |

Locators: [v1.0 Table 15, PDF p83-86], [v1.1.1 Table 16, PDF p135-142].

### 2.4 Removed from Basic in v1.1.1 (kept only in full I3C)

[v1.1.1 preface §4.1, PDF p20]

- Synchronous timing control and Async Modes 1-3.
- Monitoring-device early termination.
- Device-to-device tunnelling (D2DXFER).
- HDR ternary modes (TSP, TSL).
- Multi-Lane for SDR, HDR-DDR and HDR-TSP (Multi-Lane stays only for HDR-BT).

### 2.5 Values unchanged v1.0 -> v1.1.1 (checked)

- tSCO max 12 ns and the 8..12 ns maxRd encoding. [v1.0 PDF p98-100], [v1.1.1 PDF p172-176]
- Clock-stall limits (100 us, 15 ms). [v1.0 Table 11, PDF p55], [v1.1.1 Table 10, PDF p77]
- 60 us TE0/S0 optional exit time. [v1.0 PDF p102-104]

## 3. v1.1.1 -> v1.2

### 3.1 Reorganisation (MOVED)

| Content | v1.1.1 place | v1.2 place |
|---|---|---|
| SDR protocol | §5.1 | §4.3 |
| Assigned values (MDB, GETCAPS bytes and others) | inside §5.1 | §5 (GETCAPS at §5.4, PDF p217) |
| HDR common, HDR Restart pattern | §5.2.1 | §6.1 (Restart at §6.1.2, PDF p236) |
| HDR-DDR | §5.2.2 | §6.2 F001, PDF p257 |
| HDR-BT | §5.2.4 | §6.4 F003, PDF p313 |
| Secondary Controller | §5.1.7 | §6.5 F004, PDF p359 |
| Timing control | §5.1.8 | §6.6 F005, PDF p371 |
| Multi-Lane | §5.3 | §6.7 F006, PDF p387 |
| Clock stalling | §5.1.2.5 | F009, PDF p429 |
| Alternate electrical | (not present) | F010, PDF p435 (ADDED) |
| tSCO details | in GETMXDS / timing notes | §4.3.11.2 |

### 3.2 Technical changes [v1.2 Annex A, PDF p441-442 unless noted]

| Item | v1.1.1 | v1.2 | Label | Locator |
|---|---|---|---|---|
| tSCO max | 12 ns | 20 ns | CHANGED | [v1.2 Table 50, PDF p192] |
| BCR[0] / GETMXDS threshold | tSCO > 12 ns | tSCO > 20 ns | CHANGED | [v1.2 PDF p136, p194] |
| maxRd[5:3] codes | 8, 9, 10, 11, 12 ns | 8, 12, 15, 20 ns | CHANGED | [v1.1.1 PDF p176], [v1.2 PDF p138] |
| First header for spike filter | OD timing long enough for the filter | Fm / Fm+ timing | CHANGED | [v1.1.1 PDF p59], [v1.2 PDF p58] |
| ENTDAA status | R9 | C9 | CHANGED | [v1.2 Table 16, PDF p104] |
| SETMWL / GETMWL limits | value restrictions | restrictions removed | CHANGED | Annex A |
| Unsupported MWL / MRL value | not stated | Target keeps old value | ADDED | [v1.2 PDF p116-117] |
| IBI payload | | follows the MRL IBI size and ends with T = 0 | CLARIFIED | [v1.2 PDF p89-92] |
| RSTDAA | clears dynamic address | also clears group addresses | CLARIFIED | [v1.2 PDF p115] |
| Passive Hot-Join | | wording clarified | CLARIFIED | [v1.2 PDF p86-87] |
| SETDASA / SETAASA | | usage clarified (Primary only, ordering) | CLARIFIED | [v1.2 PDF p122, p147] |
| GETSTATUS pending interrupt | | readable even when IBIs disabled | CLARIFIED | [v1.2 PDF p128] |
| RSTACT GET with no configured action | returns 0x00 | returns 0x80 | CHANGED | [v1.2 PDF p151] |
| RSTACT recovery time format | fixed unit per action | unit bit (10 ms or 1 s) + 7-bit count | CHANGED | [v1.2 Table 39, PDF p154] |
| RSTACT + reset pattern | | must be in the same frame (no STOP between) | ADDED | [v1.2 §4.3.9, PDF p175] |
| Whole-Target reset (0x02) | | explicitly optional; reset scope table | CHANGED | [v1.2 Table 45, PDF p178] |
| Reset vs IBI conflict | | Controller yields to a Target that pulled SDA first | ADDED | [v1.2 PDF p176] |
| HDR Exit Pattern figure timing | | clarified | CLARIFIED | [v1.2 §4.3.10, PDF p181] |
| GETCAP2[3:0] | 1 = v1.1.1 | 2 = v1.2 | CHANGED | [v1.2 §5.4, PDF p220] (verify page) |
| GETCAP3[7] | reserved | Async Mode 0 timing control support | ADDED | [v1.2 §5.4] |
| tCR / tCF max | 150e6 / fSCL, cap 60 ns | 100e6 / fSCL, cap 60 ns (verify) | CHANGED? | [v1.1.1 PDF p386], [v1.2 PDF p192] |
| HDR-BT delay limit | tBT_STALL | tBT_DBD | RENAMED | [v1.2 Table 50 note 10, PDF p193] |
| Optional features | inline | F001..F010 with status tables | ADDED | [v1.2 §6] |

## 4. Long view: availability of key features per edition

| Feature | v1.0 | v1.1.1 | v1.2 |
|---|---|---|---|
| SDR, ENTDAA, IBI, Hot-Join | yes | yes | yes |
| Secondary Controller / handoff | yes (basic) | yes (with preparation flow) | yes (F004) |
| HDR-DDR | no (detect exit only) | yes | yes (F001) |
| HDR-BT | no | yes | yes (F003) |
| Multi-Lane | no | HDR-BT only | HDR-BT only (F006, partial) |
| HDR ternary | no | no | no (F002 not in Basic) |
| Timing control | no | Async Mode 0 | Async Mode 0 (F005, partial) |
| Group addressing | no | yes | yes |
| Target reset (RSTACT, pattern) | no | yes | yes (rules tightened) |
| Virtual Targets | bridge bit only | yes | yes |
| Clock stalling | yes | yes | yes (F009) |
| Alternate electrical 1.0 V / 100 pF | no | no | yes (F010) |
| Monitoring device, D2D tunnelling | no | no | no |

## 5. Editorial issues found while reading (report to MIPI if useful)

| Edition | Location | Issue |
|---|---|---|
| v1.1.1, v1.2 | GETCAPS text [v1.1.1 PDF p185], [v1.2 PDF p144] | says GETCAPS format 2 support is GETCAP3 bit 4; bit table puts it at bit 3 (bit 4 is GETSTATUS) |
| v1.2 | GETMXDS format 3 text [PDF p139-140] | cites Table 31 for maxWr bit 3; maxWr is Table 30 |
| v1.2 | ENTDAA paragraph [PDF p115] vs Table 16 note 9 [PDF p110] | different wording of the condition |
| v1.2 | SETDASA / SETAASA notes [PDF p122, p147] | refer to "Section 5.1.4" (v1.1.1 numbering) |
| v1.2 | CE3 description [PDF p170] | step list numbered 5, 6 instead of 1, 2 |
| v1.2 | TE1 note [PDF p166] | mentions TE0 twice where TE1 is meant |
| v1.2 | PID collision text [PDF p81] | step references garbled |
| v1.2 | list of figures | numbering does not match body captions |
| v1.2 | Table 85 [PDF p311] | F002 status table carries a different feature number in its title |
| v1.2 | §6.5.1 [PDF p359] | scope text names Section 6.1 instead of 6.5 |
| v1.2 | Annex A [PDF p442] | calls the HDR Restart pattern "HDR Reset Pattern" |
| v1.2 | spike filter text [PDF p61] | stray "I3C Basic" text inside a word |
