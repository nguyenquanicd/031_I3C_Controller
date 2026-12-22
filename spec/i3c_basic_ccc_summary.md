# I3C Basic - Common Command Code (CCC) Summary

Independent engineering notes by VLSI Technology. Not a copy or substitute of the MIPI specification; MIPI Alliance holds the copyright of the specification. Read the official specification for normative text.

- Official source: https://www.mipi.org/specifications/i3c-sensor-specification
- Terms of use of the public I3C Basic edition: https://www.mipi.org/terms-conditions-i3c-basic
- Versions consulted: I3C Basic v1.0 (2018), I3C Basic v1.1.1 (2021), I3C Basic v1.2 (2024)
- Date: 2026-12-23

## 0. Conventions

- Status letters (VLSIT shorthand of the CCC table status column):
  - `R` required, `C` conditional (required when a stated condition holds), `O` optional, `N` not part of I3C
    Basic or not required, `-` not defined (code reserved or command did not exist), `D` deprecated.
  - v1.0 only has Y/N. We map v1.0 `Y` to `R` and v1.0 `N` to `O` or `N` (N where the v1.0 table says the
    command is excluded from Basic).
  - A digit after a letter refers to the condition notes in section 3.
- The status column of the specification applies to devices in general; Controller duties follow from the
  feature they implement (for example a Controller that wants Secondary Controllers must send DEFTGTS). The
  "Controller" column below is VLSIT's reading of that duty, not a separate spec column.
- Locators: v1.0 Table 15 [PDF p83-86]; v1.1.1 Table 16 [PDF p135-142]; v1.2 Table 16 [PDF p104-110].
  Per-command sections are cited in the last column.
- "DB" means defining byte (a byte after the CCC code that selects a variant). "Sub" means sub-command byte.
- Bytes are MSB first unless a row says otherwise. Addresses inside data bytes are left-shifted by one
  (`{addr[6:0], 1'b0}`) unless stated.

## 1. Framing rules that apply to every CCC [v1.2 §4.3.7, PDF p96-102]

| Topic | Rule (VLSIT wording) |
|---|---|
| Code ranges | 0x00-0x7F broadcast; 0x80-0xFE direct; 0xFF reserved |
| Broadcast frame | START or Sr, 7'h7E/W, ACK, code+T, optional DB, data bytes, then STOP or Sr |
| Direct frame | 7'h7E/W, code (+DB); then for each Target: Sr, DA with RnW (W for SET, R for GET), data; end with STOP, or Sr + 7'h7E to close the CCC |
| End of a CCC | a STOP, or an Sr followed by 7'h7E; an Sr followed by another DA keeps the same direct CCC |
| Unsupported direct CCC | the addressed Target NACKs its DA |
| Optional DB value 0x00 | same as no defining byte |
| Extra data bytes | a Target ignores bytes beyond what it uses |
| Direct GET failure | Controller may retry once (single-retry model) [v1.2 PDF p102] |
| HDR CCC end | code 0x1F is a dummy to end a CCC sequence inside HDR |

## 2. CCC table

Columns: code, name, B/D (broadcast/direct), S/G (set/get, for direct), status in v1.0 / v1.1.1 / v1.2, data bytes,
purpose, and the v1.2 section page.

### 2.1 Broadcast CCCs

| Code | Name | v1.0 | v1.1.1 | v1.2 | Data bytes | Purpose | v1.2 page |
|---|---|---|---|---|---|---|---|
| 0x00 | ENEC | R | R | R | 1 (event mask) | turn on Target events (IBI, CRR, HJ) | PDF p111 |
| 0x01 | DISEC | R | R | R | 1 (event mask) | turn off Target events | PDF p111 |
| 0x02 | ENTAS0 | R (1) | C1 | C1 | 0 | activity state 0 (normal); required if any other ENTASx is supported | PDF p114 |
| 0x03 | ENTAS1 | O (1) | O1 | O1 | 0 | activity state 1 (100 us) | PDF p114 |
| 0x04 | ENTAS2 | O (1) | O1 | O1 | 0 | activity state 2 (2 ms) | PDF p114 |
| 0x05 | ENTAS3 | O (1) | O1 | O1 | 0 | activity state 3 (50 ms) | PDF p114 |
| 0x06 | RSTDAA | R | R | R | 0 | all Targets drop dynamic address (and group addresses) | PDF p115 |
| 0x07 | ENTDAA | R | R9 | C9 | DAA flow | start dynamic address assignment | PDF p115 |
| 0x08 | DEFTGTS (v1.0 DEFSLVS) | O | C | C | 1 + 4n | list of devices for Secondary Controllers; needed if a Secondary exists | PDF p118-119 |
| 0x09 | SETMWL | R6 | R6 | R6 | 2 | max write length for all Targets | PDF p116 |
| 0x0A | SETMRL | R7 | R7 | R7 | 2 or 3 | max read length (+ IBI payload size) | PDF p117 |
| 0x0B | ENTTM | O | O | O | 1 | test mode on/off | PDF p120 |
| 0x0C | SETBUSCON | - | O | O | 1 + optional | tell the bus which spec / protocol context applies | PDF p159-160 |
| 0x12 | ENDXFER | - | C | C | DB + data | HDR transfer-ending settings; needed if HDR flow control is supported | PDF p148-149 |
| 0x1F | (HDR CCC end) | - | C | C | - | dummy code that closes a CCC in HDR | PDF p104 |
| 0x20 | ENTHDR0 | N (3) | C3 | C3 | 0 | enter HDR-DDR; all Targets must recognise entry | PDF p121 |
| 0x21-0x22 | ENTHDR1-2 | N3 | N3 | N3 | 0 | ternary modes, not in Basic (still recognised as HDR entry) | PDF p121 |
| 0x23 | ENTHDR3 | N3 | C3 | C3 | 0 | enter HDR-BT | PDF p121 |
| 0x24-0x27 | ENTHDR4-7 | N3 | N3 | N3 | 0 | future HDR modes (still recognised as HDR entry) | PDF p121 |
| 0x28 | SETXTIME | N | C | C | Sub + data | timing control; needed if a timing mode is supported | Table 97 PDF p378 |
| 0x29 | SETAASA | - (listed, unmarked) | O | O | 0 | Targets use static address as dynamic address | PDF p147 |
| 0x2A | RSTACT | - | R | R | DB | choose the action for the next Target Reset Pattern | PDF p150-154 |
| 0x2B | DEFGRPA | - | C | C | list | group list for Secondary Controllers with group support | PDF p158 |
| 0x2C | RSTGRPA | - | C | C | 0 | all Targets leave their groups | PDF p156 |
| 0x2D | MLANE | - | C | C | DB + data | Multi-Lane setup, needed if Multi-Lane is supported | §6.7 PDF p387+ |

Reserved broadcast ranges (v1.2): 0x0D-0x11 and 0x13-0x1E MIPI; 0x2E-0x48 I3C WG; 0x49-0x4C Camera WG; 0x4D-0x57
other MIPI WGs; 0x58-0x5B Debug WG; 0x5C-0x60 RIO WG; 0x61-0x7F vendor or other standards. (verify exact range
splits in spec; v1.0 used slightly different splits.)

### 2.2 Direct CCCs

| Code | Name | S/G | v1.0 | v1.1.1 | v1.2 | Data bytes | Purpose | v1.2 page |
|---|---|---|---|---|---|---|---|---|
| 0x80 | ENEC | S | R | R | R | 1 | enable events of one Target | PDF p111 |
| 0x81 | DISEC | S | R | R | R | 1 | disable events of one Target | PDF p111 |
| 0x82 | ENTAS0 | S | R (1) | C1 | C1 | 0 | activity state 0, one Target | PDF p114 |
| 0x83-0x85 | ENTAS1-3 | S | O (1) | O1 | O1 | 0 | activity states 1-3, one Target | PDF p114 |
| 0x86 | RSTDAA | S | R | D | D | 0 | deprecated: v1.1+ Controllers must not send it; Targets NACK it | PDF p115 |
| 0x87 | SETDASA | S | O | O | O | 1 | give a dynamic address to the Target at a static address | PDF p122-123 |
| 0x88 | SETNEWDA | S | R | C9 | C9 | 1 | change a dynamic address; needed if ENTDAA is supported | PDF p124 |
| 0x89 | SETMWL | S | R2 | R2 | R2 | 2 | max write length, one Target | PDF p116 |
| 0x8A | SETMRL | S | R2 | R2 | R2 | 2 or 3 | max read length (+ IBI size), one Target | PDF p117 |
| 0x8B | GETMWL | G | R2 | R2 | R2 | 2 | read max write length | PDF p116 |
| 0x8C | GETMRL | G | R2 | R2 | R2 | 2 or 3 | read max read length (+ IBI size) | PDF p117 |
| 0x8D | GETPID | G | R | C | C | 6 | read the 48-bit PID; needed if ENTDAA is supported | PDF p125 |
| 0x8E | GETBCR | G | R | C | C | 1 | read BCR; needed if ENTDAA is supported | PDF p125 |
| 0x8F | GETDCR | G | R | C | C | 1 | read DCR; needed if ENTDAA is supported | PDF p126 |
| 0x90 | GETSTATUS | G | R | R | R | 2 (format 1) | status word; DB optional (format 2) | PDF p127-132 |
| 0x91 | GETACCCR (v1.0 GETACCMST) | G | O | C | C | 1 | pass the Controller role; needed for Secondary Controllers | PDF p133-134 |
| 0x92 | ENDXFER | S/G | - | C | C | DB + data | per-Target transfer-ending settings | PDF p148-149 |
| 0x93 | SETBRGTGT | S | O | O | O | 1 + 3n | tell a bridge which endpoints it serves | PDF p135 |
| 0x94 | GETMXDS | G | C4 | C4 | C4 | 2 or 5 (DB optional) | max SDR speeds and turnaround | PDF p136-143 |
| 0x95 | GETCAPS (v1.0 GETHDRCAP) | G | N (5) | C5, 8 | C5, 8 | 1-4 (DB optional) | optional-feature capabilities | PDF p144 |
| 0x96 | SETROUTE | S | - | O | O | list | tell a routing device which routes to enable | PDF p145-146 |
| 0x97 | D2DXFER | S/G | - | N | N | - | device-to-device tunnelling, not in Basic | - |
| 0x98 | SETXTIME | S | N | C | C | Sub + data | timing control, one Target | Table 97 PDF p378 |
| 0x99 | GETXTIME | G | N | C | C | 4 (verify) | timing control support and Target clock data | §6.6 |
| 0x9A | RSTACT | S/G | - | R | R | DB (+1 on GET) | reset action / recovery time of one Target | PDF p150-154 |
| 0x9B | SETGRPA | S | - | C | C | 1 | add one Target to a group | PDF p155 |
| 0x9C | RSTGRPA | S | - | C | C | 0 | remove one Target from its groups | PDF p156 |
| 0x9D | MLANE | S/G | - | C | C | DB + data | Multi-Lane setup, one Target | §6.7 |

Reserved direct ranges (v1.2): 0x9E-0xBF I3C WG; 0xC0-0xC3 Camera WG; 0xC4-0xD6 other MIPI WGs; 0xD7-0xDA Debug WG;
0xDB-0xDF RIO WG; 0xE0-0xFE vendor or other standards; 0xFF reserved. [v1.1.1 PDF p142], [v1.2 PDF p109]

## 3. Condition notes (VLSIT paraphrase) [v1.2 PDF p110], [v1.1.1 PDF p142], [v1.0 PDF p86]

| Note | Meaning |
|---|---|
| 1 | the Target may use the activity state for its own power management |
| 2 | applies when the Target has a variable length limit that can exceed 16 bytes |
| 3 | every Target must detect HDR entry and the HDR Exit Pattern, even if it supports no HDR mode |
| 4 | required when BCR[0] = 1 |
| 5 | required when the Target supports an HDR mode (v1.1.1+: also see note 8) |
| 6, 7 | see the SETMWL / SETMRL rules in section 4.3 |
| 8 | required for Targets that claim I3C Basic v1.1 or later |
| 9 | (v1.2) needed when the Target has no static address or can Hot-Join; a bus built only from static addresses may skip ENTDAA and SETNEWDA |
| 10 | vendor or other-standard codes are interpreted using the bus context (SETBUSCON) |

Version note (to verify in spec): the v1.2 ENTDAA paragraph says support is required unless the device has an I2C
static address [v1.2 PDF p115], while Table 16 note 9 words the condition around "no static address or
Hot-Join capable". The v1.1.1 paragraph uses the same "unless static address" wording [v1.1.1 PDF p147] while its
table marks ENTDAA R9. Treat a device with only a static address and no Hot-Join as allowed to omit ENTDAA.

## 4. Defining bytes, sub-codes and data formats

### 4.1 ENEC / DISEC event mask [v1.2 Tables 17-19, PDF p111]

| Bit | Event | Default after reset |
|---|---|---|
| 0 | Target interrupt requests (ENINT / DISINT) | enabled |
| 1 | Controller role requests (ENCR / DISCR) | enabled in Secondary Controllers |
| 3 | Hot-Join (ENHJ / DISHJ) | enabled |
| 2, 4-7 | reserved, write 0 | - |

Writing 1 in ENEC enables the event; writing 1 in DISEC disables it; 0 leaves the event unchanged.

### 4.2 Activity states [v1.2 Table 21, PDF p114]

| CCC | State | Max START-to-first-SCL gap the Target must accept (tCAS max) |
|---|---|---|
| ENTAS0 | 0 | 1 us |
| ENTAS1 | 1 | 100 us |
| ENTAS2 | 2 | 2 ms |
| ENTAS3 | 3 | 50 ms |

### 4.3 SETMWL / GETMWL / SETMRL / GETMRL [v1.2 PDF p116-117]

- MWL and MRL are 16-bit byte counts, high byte first.
- SETMRL / GETMRL add a third byte, the IBI payload size, for Targets with BCR[2] = 1. 0 means no limit. Minimum
  is 1 (4 or 5 when timing-control timestamps are carried, verify in spec).
- If a Target cannot accept the written value it keeps its old value (v1.2 rule).
- Support is required when the read limit can exceed 16 bytes or the IBI payload can exceed 1 byte.

### 4.4 DEFTGTS payload [v1.2 PDF p118-119]

| Byte | Content |
|---|---|
| 0 | number of entries n |
| 4k+1 | dynamic address << 1 (0 for I2C devices) |
| 4k+2 | DCR (I3C) or LVR (I2C); 0xFF marks a group entry |
| 4k+3 | BCR |
| 4k+4 | static address << 1 (0 if none; 7'h7E for the Active Controller entry) |

The first entry is the Active Controller itself.

### 4.5 ENTTM [v1.2 PDF p120]

| Byte | Meaning |
|---|---|
| 0x00 | leave test mode |
| 0x01 | vendor test mode (a device may use a random PID in this mode) |
| others | reserved |

### 4.6 SETDASA, SETNEWDA, GETPID, GETBCR, GETDCR [v1.2 PDF p122-126]

- SETDASA: the Controller addresses the Target by its static address and sends new DA << 1. A Target that already
  has a dynamic address NACKs. Point-to-point form: static address 7'h01 assigns DA 7'h01 (single Target link).
- SETNEWDA: sent to the current DA; data is new DA << 1.
- GETPID returns 6 bytes MSB first; GETBCR and GETDCR return 1 byte each.

### 4.7 GETSTATUS [v1.2 PDF p127-132]

Format 1 (no DB or DB 0x00 TGTSTAT), 2 bytes:

| Bits | Meaning |
|---|---|
| 15:8 | vendor defined |
| 7:6 | activity mode; a Secondary Controller returns 2'b11 if it cannot prepare for a handoff |
| 5 | protocol error seen since last read (cleared by the read) |
| 4 | reserved |
| 3:0 | number of pending interrupts (valid even when IBIs are disabled) |

Format 2 defining bytes:

| DB | Name | Content |
|---|---|---|
| 0x00 | TGTSTAT | same as format 1 |
| 0x91 | PRECR | handoff readiness: bit 1 = will NACK handoff for a delay, bit 0 = was in deep sleep |
| 0xD7 | NASTAT | Debug WG use |
| 0xD8 | SCMSTAT | Debug WG use (verify in spec) |
| 0xE0-0xFE | vendor | - |

Support for format 2 is advertised in GETCAP3 bit 4.

### 4.8 GETACCCR [v1.2 PDF p133-134]

- The Secondary answers with one byte: its DA in bits 7:1 and odd parity in bit 0. A NACK or a wrong address
  cancels the handoff. A correct answer is followed by STOP and the handoff steps (design notes section 7.3).

### 4.9 SETBRGTGT [v1.2 PDF p135]

- Byte 0 = count; then 3 bytes per bridged endpoint: DA << 1, then a 16-bit endpoint ID (type and instance).

### 4.10 GETMXDS [v1.2 PDF p136-143]

Format 1 = 2 bytes (maxWr, maxRd). Format 2 = 5 bytes (maxWr, maxRd, then 24-bit max read turnaround in us, low
byte first, so up to about 16.7 s).

maxWr:

| Bits | Meaning |
|---|---|
| 7:4 | max SCL in MHz (0 = below 1 MHz, 1..12 = that many MHz, 13-15 reserved) (verify in spec - v1.2 addition) |
| 3 | Target supports GETMXDS defining bytes |
| 2:0 | sustained write rate code; codes 0 to 4 select fSCL max, 8, 6, 4 or 2 MHz in that order; codes 5 to 7 reserved |

maxRd:

| Bits | Meaning |
|---|---|
| 7 | reserved |
| 6 | Controller may put a STOP between the write and the read that it triggers |
| 5:3 | tSCO class. v1.2: codes 0 to 3 stand for 8, 12, 15 and 20 ns; codes 4 to 6 reserved; code 7 = slower than 20 ns (value by private agreement). v1.0 and v1.1.1: codes 0 to 4 stand for 8 to 12 ns in 1 ns steps; 5 and 6 reserved; 7 = slower than 12 ns |
| 2:0 | sustained read rate, same code as maxWr[2:0] (v1.2 also uses 7 to point to maxWr[7:4], verify in spec) |

Format 3 defining bytes:

| DB | Name | Content |
|---|---|---|
| 0x00 | WRRDTURN | same as format 2 |
| 0x91 | CRHDLY | handoff delay info; CRHDLY1 bit 2 = Controller must set bus activity state, bits 1:0 = activity state needed for handoff |
| 0xE0-0xFE | vendor | - |

### 4.11 GETCAPS (formerly GETHDRCAP) [v1.2 PDF p144], [v1.2 §5.4, PDF p217-228]

Format 1: 1 to 4 bytes (v1.1+ Targets return at least 2).

| Byte | Bit(s) | Meaning |
|---|---|---|
| GETCAP1 | 0 | HDR-DDR |
| GETCAP1 | 1, 2 | HDR-TSP, HDR-TSL (not in Basic) |
| GETCAP1 | 3 | HDR-BT |
| GETCAP1 | 7:4 | reserved |
| GETCAP2 | 7 | HDR-DDR abort with CRC |
| GETCAP2 | 6 | HDR-DDR write abort |
| GETCAP2 | 5:4 | group address count: 0 none, 1, 2, 3 = three or more |
| GETCAP2 | 3:0 | I3C Basic minor version: 1 = v1.1.1, 2 = v1.2; 0 not allowed |
| GETCAP3 | 7 | Async Mode 0 timing control (v1.2; reserved in v1.1.1) |
| GETCAP3 | 6 | Pending Read Notification |
| GETCAP3 | 5 | HDR-BT CRC-32 |
| GETCAP3 | 4 | GETSTATUS defining bytes |
| GETCAP3 | 3 | GETCAPS defining bytes |
| GETCAP3 | 2, 1 | D2DXFER with IBI / D2DXFER (not in Basic) |
| GETCAP3 | 0 | Multi-Lane |
| GETCAP4 | per bit | the HDR mode with the same number also carries CCCs (bit 0 DDR, bit 3 BT) |

Editorial issue: the GETCAPS text in v1.1.1 [PDF p185] and v1.2 [PDF p144] says format 2 support is in GETCAP3
bit 4, but the bit table puts GETCAPS DB support in bit 3 and GETSTATUS DB support in bit 4. VLSIT follows the
bit table.

Format 2 defining bytes:

| DB | Name | Content |
|---|---|---|
| 0x00 | TGTCAPS | same as format 1 |
| 0x5A | TESTPAT | fixed test pattern 0xA55AA55A (4 bytes) |
| 0x91 | CRCAPS | CRCAP1: bit 2 Multi-Lane, bit 1 group management, bit 0 Hot-Join handling; CRCAP2: bit 3 delayed handoff, bit 2 deep sleep, bit 1 can pass role back, bit 0 IBI handling |
| 0x93 | VTCAPS | VTCAP1: bit 5 shared peripheral detect, bit 4 side effects, bits 2:0 type (0 none, 1 bridge set by SETBRGTGT, 2 self-configured bridge, 3 routing, 4 mixed debug, 5 several VTs on a shared peripheral, 6 hub, 7 reserved); VTCAP2: bits 4:3 context handling, bit 2 address remap, bits 1:0 interrupt handling |
| 0xD7 | DBGCAPS | Debug WG use |
| 0xE0-0xFE | vendor | - |

VTCAPS is required from v1.1.1 when BCR[4] = 1.

### 4.12 SETROUTE [v1.2 PDF p145-146]

- Count, then per route: DA, 8-bit route ID, starting transaction count (verify exact byte order in spec).

### 4.13 ENDXFER [v1.2 PDF p148-149]

| DB | Use | In Basic |
|---|---|---|
| 0xF7 | HDR-DDR early-termination settings (SET writes, GET reads one byte) | yes |
| 0xAA | HDR-DDR confirm / initiate | yes |
| 0x7F, 0x55 | ternary modes | no |
| 0xFC | monitoring device | no |

The defining byte is always present for ENDXFER.

### 4.14 RSTACT [v1.2 PDF p150-154]

See design notes section 9 for the action table. Summary of codes:

| DB | SET meaning | GET returns |
|---|---|---|
| 0x00 | no reset on next pattern | configured action (0x80 if none; v1.1.1: 0x00) |
| 0x01 | peripheral reset (default) | configured action |
| 0x02 | whole Target reset | configured action |
| 0x03 | debug network adapter reset | configured action |
| 0x04 | virtual Target detect (direct only) | - |
| 0x05-0x3F | MIPI reserved | - |
| 0x40-0x7F | vendor | - |
| 0x80 | reserved | - |
| 0x81 | - | recovery time of peripheral reset (default 1 ms) |
| 0x82 | - | recovery time of whole reset (default 1 s) |
| 0x83 | - | recovery time of debug reset (default 100 ms) |
| 0x84 | - | virtual Target indication |
| 0x85-0xBF | - | MIPI reserved timing codes |
| 0xC0-0xFF | - | vendor timing codes |

Recovery time byte (v1.2 Table 39, PDF p154): bit 7 = unit (0 = 10 ms, 1 = 1 s), bits 6:0 = count; 0x00 / 0x80 =
1 ms; 0xFF = unknown or very long. v1.1.1 used a fixed unit per action (ms for 0x81 and 0x83, s for 0x82).

### 4.15 Group CCCs [v1.2 PDF p155-158]

- SETGRPA: data = group address << 1.
- RSTGRPA broadcast: everyone leaves; direct: one Target leaves.
- DEFGRPA: for each group, the group address, a descriptor byte in DCR format, a member count, and the member DAs
  (verify exact layout in spec).

### 4.16 SETBUSCON [v1.2 PDF p159-160]

| Context byte | Meaning |
|---|---|
| 0 | reserved |
| 1-63 | MIPI I3C version: bit 5 editorial revision flag, bit 4 = 1 for I3C Basic, bits 3:0 minor version (verify) |
| 64-127 | other MIPI WG protocols |
| 128-191 | other standards bodies |
| 192-255 | vendor |

Further bytes may follow with context-specific data (verify in spec).
