# Notes — MIPI I3C Basic specifications S01..S03 mapped to taxonomy F01..F32

Prepared 2026-12-23. Evidence rows: `evidence_standards.csv` (96 rows, 32 per spec).
Extracted text (working copies only, not redistributed): `C:\AIUsage\sessions\2026-12-22_i3c-feature-research\data\text\spec_S0*_*.txt` (`*_pg.txt` = same text with the physical PDF page prefixed to every line).

**Locator convention.** "PDF pN" = physical page in the PDF file (1-based). Printed page = PDF page − 14 (S01), − 18 (S02), − 14 (S03) for the body after the front matter. Section numbers are those of each version (v1.2 renumbered everything; see the version table).

**Status convention.** `required` = mandatory for every device of the role(s) the feature applies to; for B-role features the strongest obligation on any role is recorded and the role nuance is in `note` (e.g. Hot-Join: required for the Primary Controller, optional for targets). `not-in-basic` = present in full I3C but explicitly excluded from Basic. `not-defined` = not part of the standard (implementation matter, or the feature did not exist yet in that version). No specification text is copied beyond identifiers; everything else is paraphrased.

## 1. Document identity

| ID | Title page | Version / dates | Pages | Edition / marking | Provenance |
|---|---|---|---|---|---|
| S01 | Specification for I3C Basic, Improved Inter Integrated Circuit | v1.0, 19 Jul 2018; Board adopted 8 Oct 2018 | 172 | Every page footer marked "Confidential"; title page carries a note to implementers that non-members' rights are set by the download Terms and Conditions on MIPI's public page | XMP: created 2018-10-02 (Acrobat PDFMaker 18), **modified 2019-08-11 (+08:00)** — re-saved after MIPI issued it; source of the copy cannot be verified. File name matches MIPI's naming. |
| S02 | Specification for I3C Basic, Improved Inter Integrated Circuit | v1.1.1, 9 Jun 2021; Board adopted 23 Jul 2021 | 436 | "Public Release Edition" on every page | Info dict: Author MIPI Alliance, Acrobat PDFMaker 21, created/modified 2021-07-26. pdftotext reports a non-embedded CJK font object ("Sinsum", Adobe-GB1) — probably an added annotation or stamp; body text extracts cleanly. Release history: v1.1 number was skipped. |
| S03 | Specification for I3C Basic, Improved Inter Integrated Circuit | v1.2, 16 Dec 2024; Board adopted 17 Apr 2025 | 480 | "Public Release Edition" on every page; cover has a "Changed in this version" grid (not reliably extractable) | XMP title is the MIPI public edition; Word for Microsoft 365, created 2025-04-18 (−07:00), **modified 2025-04-30 (−05:00)**. The file name prefix `1065762342-` follows the pattern used by document-sharing mirrors (Scribd-style document number). **No Scribd or other watermark text was found** in the extracted text, but the copy is a third-party download of uncertain integrity; re-download from mipi.org before quoting it as the normative reference. |

Editorial oddities in S03 (worth recording, do not affect the mapping): the preface heading still says "4.1 I3C v1.1.1 Functions Not Included" (PDF p16); the Release History (PDF p14) lists v1.0 as 31-Dec-2016 and v1.1 as 11-Dec-2019, which are full-I3C dates, not I3C Basic dates; the Optional-Feature status tables for Timing Control and D2D Tunneling show IDs F002/F005 instead of F005/F008 (PDF p371, p427); the TOC numbers the scope section "2.2" but the body uses 2.1 (PDF p20).

### Legal / IPR notices (paraphrased)

- **Disclaimer page** (S01 PDF p4, S02 PDF p2, S03 PDF p2): material supplied "as is" with all warranties disclaimed; it grants no licence to any IPR; it is copyright MIPI Alliance and **may not be reproduced, republished or redistributed without MIPI's written permission**; MIPI names/marks are MIPI property; MIPI does not search for or require disclosure of IPR.
- **Preface §3 IPR Status** (S01 PDF p15, S02 PDF p19, S03 PDF p15): MIPI's normal IPR terms bind members only, so a supplemental patent licence was created for current and future I3C Basic versions. Contributing members commit to license necessary patent claims to members and non-members, for mobile and non-mobile use, on **RAND-Z** (royalty-free, otherwise reasonable and non-discriminatory) terms. An implementer that wants this benefit must offer the same RAND-Z terms in return (reciprocity). Participating companies are listed in a following annex. Implementers must still do their own risk assessment.
- **Licensing annex**: Annex E in S01 (PDF p165) and S02 (PDF p429); renamed **Annex G** in S03 (PDF p471), with the company list in Annex F (S01/S02) / Annex H (S03). Key paraphrased terms (S03 PDF p471–472): worldwide, non-exclusive, non-sublicensable, zero-royalty licence to compliant portions only; reciprocity and defensive suspension if the implementer sues over necessary claims; patent transfers stay bound by the terms. The annex states it covers I3C Basic only and is distinct from full I3C v1.0.
- Preface §2: the Board made I3C Basic freely available without membership. Features removed from Basic are offered to members only ("contact MIPI Alliance").

## 2. Answers to questions 1–8

### Q1 — HDR modes per version; HDR exit requirement

| Mode | S01 v1.0 | S02 v1.1.1 | S03 v1.2 |
|---|---|---|---|
| HDR-DDR | **excluded** (Preface 4.1 PDF p16; §5.2.2 PDF p115; ENTHDR0 "not supported", Table 15 PDF p83) | **optional** (§5.2.2 PDF p273; ENTHDR0 = C3, Table 16 PDF p137) | **optional**, Optional Feature F001 "included in Basic: Yes" (§6.2 PDF p257) |
| HDR-TSP / HDR-TSL | excluded (Preface 4.1; §5.2.3 PDF p116) | excluded (Preface 4.1 PDF p20; §5.2.3 PDF p318; ENTHDR1/2 = N) | excluded, F002 "included: No" (§6.3 PDF p311) |
| HDR-BT | did not exist (ENTHDR3 is a generic placeholder, PDF p84) | **optional** (§5.2.4 PDF p319; ENTHDR3 = C3) | **optional**, F003 "included: Yes" (§6.4 PDF p313) |

HDR exit pattern: in **every** version all targets must detect the HDR Exit Pattern even if they support no HDR mode, and controllers must be able to generate it for error recovery.
- S01: Table 15 note 3 (PDF p86): although Basic v1.0 has no HDR mode, devices must detect the HDR Enter, Restart and Exit patterns. Also §5.2.1 (PDF p109) and Table 3 (PDF p37): every Slave needs an HDR Exit Pattern Detector; all Master roles must generate it.
- S02: Table 16 note 3 (PDF p142): all targets must recognise HDR entry and detect the Exit Pattern. Table 2 note 2 (PDF p50); §5.2.1.1 (PDF p247–251).
- S03: §4.3.10 HDR Pattern Tolerance (PDF p181–183, Required Element); Table 4 note 2 (PDF p49); Table 16 note 3 (PDF p110).

### Q2 — CCC classification (target / controller)

v1.0 uses a Y/N "Required" column (Table 15, PDF p83–86): Y = all Masters and Slaves. v1.1.1 and v1.2 use R / C (conditional, "Required If") / O / N (not in Basic; must not be used) (Table 16; S02 PDF p135–142, S03 PDF p103–110).

| CCC | v1.0 | v1.1.1 | v1.2 | Condition / remark |
|---|---|---|---|---|
| ENEC / DISEC (B+D) | Y | R | R | v1.0 bits ENINT/ENMR/ENHJ; later ENCR replaces ENMR |
| ENTAS0 / ENTAS1–3 | Y1 / N1 | C1 / O1 | C1 / O1 | ENTAS0 needed if any other ENTASx supported |
| RSTDAA broadcast | Y | R | R | |
| RSTDAA direct | Y | deprecated (targets NACK) | deprecated | |
| ENTDAA | Y | R9 | **C9** | v1.2: required if no static address or Hot-Join capable; note 9 allows static-only special buses to omit |
| SETDASA | N (optional) | O | O | Primary Controller only |
| SETAASA | "–" (unmarked) | O | O | new in Basic v1.0 vs full I3C v1.0 |
| SETNEWDA | Y | C9 | C9 | if ENTDAA supported |
| SETMWL / SETMRL | Y | R | R | |
| GETMWL / GETMRL | Y2 | R2 | R2 | targets with a variable limit above 16 bytes |
| GETPID / GETBCR / GETDCR | Y | C | C | if ENTDAA supported |
| GETSTATUS | Y | R | R | v1.1.1 adds Format 2 with defining byte (e.g. PRECR) |
| GETMXDS | N4 | C4 | C4 | required if BCR[0]=1 |
| GETHDRCAP → GETCAPS | **excluded** | C5,8 | C5,8 | required for every v1.1+ target / any HDR target |
| DEFSLVS → DEFTGTS | N | C | C | if Secondary Controllers present |
| GETACCMST → GETACCCR | N | C | C | if Secondary Controllers present |
| SETXTIME / GETXTIME | **excluded** | C | C | if target supports a Timing Control mode (Async Mode 0 only) |
| RSTACT (B+D) | absent | **R** | **R** | v1.2: direct read default 0x80 = no action configured |
| SETGRPA / RSTGRPA | absent | C | C | if Group Addressing supported |
| DEFGRPA | absent | C | C | Secondary Controller with Group Addressing |
| ENDXFER (B+D) | absent | C | C | v1.1.1: HDR flow control; v1.2: if HDR-DDR supported |
| SETBUSCON | absent | O | O | |
| MLANE (B+D) | absent | C | C | if Multi-Lane supported |
| SETROUTE | absent | O | O | |
| D2DXFER | absent | N | N | |
| ENTHDR0 / ENTHDR3 | N3 | C3 / C3 | C3 / C3 | |
| ENTHDR1, 2, 4–7 | N3 | N3 | N | |
| ENTTM, SETBRGTGT | N | O | O | |
| CRR | — | — | — | Not a CCC: the Controller Role Request is an address-arbitrated request with the requester's own address (v1.0 §5.1.6.3 PDF p71; v1.1.1 §5.1.6.3 PDF p106; v1.2 §4.3.6.3 PDF p94) |

The table assigns the same R/C/O to controllers and targets; role nuance comes from the role tables (S01 Table 3 PDF p37; S02 Table 2 PDF p50; S03 Table 4 PDF p49) — e.g. only the Primary Controller may use SETDASA/SETAASA; Primary Controller must do DAA and Hot-Join DAA.

### Q3 — Timing Control

- v1.0: whole Timing Control removed (Preface 4.1 PDF p16; every §5.1.8 subsection says "not included", PDF p76–78); SETXTIME/GETXTIME excluded (Table 15 PDF p84, p86).
- v1.1.1: Synchronous mode and **Async Modes 1–3 excluded**; **only Async Mode 0** (IBI timestamp) is in Basic (Preface 4.1 PDF p20; §5.1.8.3 PDF p121; Table 14 "Asynchronous Timing Control Mode Supported in I3C Basic" PDF p121; §5.1.8.3.1 PDF p124). Other modes must not be supported or enabled by Basic devices (PDF p124).
- v1.2: identical scope, now Optional Feature F005 "included: Yes (partial)" (§6.6 PDF p371; Table 97 PDF p378; Async Mode 0 §6.6.3.2.1 PDF p379; restriction PDF p377).

### Q4 — Group addressing, Target Reset, Hot-Join, Secondary Controller, terminology

| Item | Introduced in Basic | Locators |
|---|---|---|
| Hot-Join | v1.0 | S01 §5.1.5 PDF p68; S02 §5.1.5 PDF p94 (+Passive Hot-Join §5.1.5.3 PDF p99); S03 §4.3.5 PDF p84 |
| Secondary Master / Controller role handoff | v1.0 (as Secondary Master, GETACCMST, DEFSLVS) | S01 §5.1.6.3 PDF p71, §5.1.7 PDF p74; S02 §5.1.7 PDF p107, handoff §5.1.7.2 PDF p111; S03 Optional Feature F004 §6.5 PDF p359 |
| Group addressing (SETGRPA/RSTGRPA/DEFGRPA) | **v1.1.1** | S02 §5.1.4.4 PDF p92, §5.1.9.3.27–29 PDF p211–214; S03 §4.3.4.4 PDF p82 |
| Target Reset (RSTACT + Target Reset Pattern) | **v1.1.1** (Required) | S02 §5.1.11 PDF p238, pattern §5.1.11.3 PDF p240, RSTACT §5.1.9.3.26 PDF p207; S03 §4.3.9 PDF p174, pattern PDF p176, Table 45 PDF p178 |
| Terminology Master/Slave → Controller/Target | **v1.1.1** | S02 §2.2 definitions PDF p28–30 (Master and Slave marked as deprecated terms; note PDF p30); same in S03 PDF p26–28. v1.0 uses Main Master / Secondary Master / Slave. |

### Q5 — Electrical / timing key numbers (unchanged unless noted)

| Item | S01 | S02 | S03 |
|---|---|---|---|
| Max SDR fSCL | 12.5 MHz typ max, 12.9 MHz burst (Table 59 PDF p126) | same (Table 87 PDF p386) | same (Table 50 PDF p192); HDR-BT SCL also 12.5 MHz |
| tLOW_OD min | 200 ns (Table 58 PDF p125) | 200 ns (Table 86 PDF p384) | 200 ns (Table 49 PDF p190) |
| tHIGH in open-drain phase (max) | 41 ns | 41 ns | 41 ns |
| tHIGH_INIT | — | 200 ns min (new) | 200 ns min |
| Push-pull tLOW / tHIGH / tHIGH_MIXED min | 24 ns | 24 ns | 24 ns (tDIG_L/tDIG_H 32 ns) |
| tCAS min / tAVAL / tIDLE | 38.4 ns / 1 µs / 200 µs | same | same |
| Target tSCO max | 12 ns (PDF p126) | 12 ns (PDF p387) | **20 ns** (PDF p193–194) |
| Legacy I²C timing | Fm 0.4 MHz / Fm+ 1 MHz, tBUF 1.3/0.5 µs, tSPIKE 0–50 ns (Table 57 PDF p124) | Table 85 PDF p383 | Table 48 PDF p189 |
| High-keeper | Bus shall have High-Keepers on SDA and SCL; controller may supply them (§5.1.3.1 PDF p61) | §5.1.3.1 PDF p82 | §4.3.3.1 PDF p73 |
| Spike filter on I3C targets | 50 ns filter must not be enabled on an I3C bus at full speed (Table 4 PDF p38) | Target may keep an I²C filter while acting as I²C target but shall disable it after the first 7'h7E header (sent with open-drain timing) (§5.1.2.1.1 PDF p59) | Same, but controller must send that first header with **Fm/Fm+ timing** (§4.3.2.1.1 PDF p58); Annex A lists it as a v1.2 change |
| Legacy I²C devices | Must have a 50 ns spike filter or tolerate full fSCL (Table 56 PDF p122) | Table 84 PDF p381 | Table 6 categories PDF p51; Table 47 PDF p188 |
| 20 mA Fm+ driver | "Not used" on I3C targets (Table 4 PDF p38) | Table 3 PDF p51 | Table 5 PDF p50 |
| Low-voltage / high-capacitance IO | Table 55 PDF p120 (a v1.1 item pulled into Basic v1.0) | Table 83 PDF p380 | Optional Feature F010 Alternative Electrical (§6.11 PDF p435; Table 114 PDF p437) |

### Q6 — Multi-Lane, virtual targets, tunnelling, recovery

- **Multi-Lane**: absent from v1.0. v1.1.1 §5.3 (PDF p353): ML based on SDR, HDR-DDR and HDR-TSP is excluded; **HDR-BT dual/quad lane ML is included** (MLANE = C). v1.2 F006 "included: Yes (partial)" (§6.7 PDF p387–388).
- **Virtual targets**: absent from v1.0; optional from v1.1.1 (§5.1.2.1.2 PDF p60; VTCAPS via GETCAPS, Table 44 PDF p195); v1.2 §4.3.2.1.2 PDF p59, §5.4.5 VTCAPS PDF p226.
- **Device-to-Device Tunnelling**: excluded in v1.1.1 (§5.1.13 PDF p244; D2DXFER = N) and v1.2 (F008 "included: No", §6.9 PDF p427). Monitoring Device early termination also excluded (S02 §5.1.12 PDF p243; S03 F007 PDF p425).
- **Recovery**: only bus-error recovery — v1.0 §5.1.10 (PDF p102–108); v1.1.1 adds stuck-SDA handling and controller recovery after crash/unexpected reset (§5.1.10.2.6–7 PDF p236–237) plus Target Reset escalation; v1.2 §4.3.8.2.6–7 (PDF p172–173). **No device or firmware recovery protocol** (OCP/DMTF): only a reserved IBI MDB value for an MCTP packet (S02 PDF p103; S03 §5.5 PDF p230) and an MCTP SETBUSCON context value (S03 PDF p213).

### Q7 — IPR / licensing (see §1 above).

### Q8 — Error type definitions

| Version | Target errors | Controller errors | Origins annex |
|---|---|---|---|
| S01 v1.0 | **S0–S6** (S6 optional), Table 52 PDF p102 | **M0–M2** (M1 optional), Table 53 PDF p105 | Annex B PDF p149 |
| S02 v1.1.1 | **TE0–TE6** (TE6 optional) + DBR (optional), Table 59 PDF p227, §5.1.10.1 | **CE0–CE3** (CE1 optional), Table 60 PDF p233, §5.1.10.2 | Annex B PDF p411 |
| S03 v1.2 | TE0–TE6 + DBR, Table 43 PDF p164, §4.3.8.1 | CE0–CE3, Table 44 PDF p169 | Annex D PDF p453 |

The TE/CE names start in v1.1.1; v1.0 uses S/M names.

## 3. Version differences (v1.0 → v1.1.1 → v1.2)

| Area | v1.0 (2018) | v1.1.1 (2021) | v1.2 (2024/25) |
|---|---|---|---|
| Relationship to full I3C | Subset of I3C v1.0 plus some I3C v1.1 items (GETMXDS refinement, SETAASA, direct R/W CCC, LV/HC IO) — not a strict subset | Strict subset of I3C v1.1.1 (PDF p20) | Strict subset of I3C v1.2; **no new features** compared with v1.1.1 (PDF p16) |
| Terminology | Master/Slave | Controller/Target | Controller/Target |
| Structure | §5 protocol, §6 electrical | same layout as full I3C v1.1.1 | Required Elements (§4), Assigned Values (§5), Optional Features F001–F010 (§6) |
| HDR | none (detect patterns only) | HDR-DDR, HDR-BT optional | same, as F001/F003 |
| Timing Control | excluded | Async Mode 0 only | same (F005 partial) |
| Group addressing, Target Reset/RSTACT, GETCAPS, ENDXFER, SETBUSCON, virtual targets, ML (HDR-BT), Pending Read Notification, passive Hot-Join | absent | added | kept |
| Error names | S0–S6 / M0–M2 | TE0–TE6, DBR / CE0–CE3 | same |
| RSTDAA direct | Required | deprecated | deprecated |
| ENTDAA | Required | Required (note 9 exception) | Conditional |
| tSCO max | 12 ns | 12 ns | 20 ns |
| Spike-filter handover | — | target disables filter after first header in OD timing | first header must use Fm/Fm+ timing |
| Other v1.2 changes (Annex A PDF p441) | | | MWL value restrictions removed; IBI payload must obey MRL and end with T=0; resetting DA also clears group addresses; RSTACT read default 0x80; Controller Clock Stalling becomes Optional Feature F009 |
| Licence annex | Annex E / F | Annex E / F | Annex G / H |

## 4. Check against earlier report assumptions

| Assumption | Verdict | Evidence |
|---|---|---|
| (a) HDR-DDR and HDR-BT are in I3C Basic v1.1.1/v1.2 | **Confirmed**, as optional features (not required) | S02 Preface 4.1 PDF p20 excludes only Ternary; ENTHDR0/ENTHDR3 = C3 (PDF p137); S03 F001/F003 "included: Yes" (PDF p257, p313) |
| (b) HDR-TSP/TSL are not in I3C Basic | **Confirmed** for all three versions | S01 PDF p16; S02 PDF p20; S03 PDF p16 and F002 "included: No" PDF p311 |
| (c) Timing Control Async Mode 1 is excluded from Basic | **Confirmed, but incomplete**: Async Modes 1–3 and Synchronous mode are all excluded; Async Mode 0 is included from v1.1.1; in v1.0 *all* Timing Control (incl. Mode 0) is excluded | S02 Table 14 PDF p121; S03 Table 97 PDF p378; S01 PDF p16, p76 |
| (d) I3C Basic v1.0 has no HDR modes but targets must detect the HDR exit pattern | **Confirmed** (and v1.0 also requires detecting HDR Enter and Restart patterns) | S01 Table 15 note 3 PDF p86; §5.2.1 PDF p109; Table 3 note 2 PDF p37 |

No contradictions found. Two refinements to carry into the report: HDR-DDR/HDR-BT are *optional*, not baseline; and v1.0 lacks Group Addressing, Target Reset, GETCAPS, virtual targets and Multi-Lane — these were all added in v1.1.1.

## 5. Mapping caveats

- F06, F23: the specification mandates the behaviour (distinct OD/PP/legacy timings; controller storage of target addresses and characteristics) but not a register or table format; counted `required` with that note.
- F20–F22, F24, F25, F31: implementation matters outside the bus specification (HCI/TTI are separate MIPI specifications, not cited as requirements) → `not-defined`.
- F13, F14, F18, F30 in S01 are `not-defined` (the feature did not yet exist), not `not-in-basic`.
- F28 recorded `optional`: Basic never requires a spike filter in an I3C device; it requires one to be disabled in I3C operation.
