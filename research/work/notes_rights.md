# Rights notes — standards access, implementation licences, patent evidence (031_I3C_Controller)

Lookup date: 2026-12-23. Technical research only — **not legal advice, not a freedom-to-operate or clearance opinion**. Google Patents status values are Google's own assumption, not a legal conclusion. Feature IDs refer to `research/vlsit_feature_taxonomy.md`.

## 1. Standards access and IPR terms

| Document | Access (as stated by publisher, 2026-12-23) | IPR / licensing as stated | Source |
|---|---|---|---|
| MIPI I3C Basic v1.0 (2018), v1.1.1 (2021), v1.2 (Apr 2025 per spec page; press release dated 2025-08-06) | Public download for non-members after accepting terms; "copyright-only version" | RAND-Z (royalty-free, reasonable, non-discriminatory) commitment by the spec developers for essential claims, **conditioned on a reciprocal commitment** by the implementer (Annex E). MIPI page: "intended to facilitate a royalty-free licensing environment for all implementers". Press release: "licensed on royalty-free terms". | https://www.mipi.org/specifications/i3c-sensor-specification ; https://www.mipi.org/press-releases/mipi-releases-i3c-basic-v1-2-utility-and-control-bus-interface-for-mobile-iot-data-center-applications |
| I3C Basic download terms (non-members) | Limited, revocable **copyright** licence; copies only "within the downloader's organization"; product implementation purposes only | Implementing in a product signals assent to Annex E reciprocal obligation; parties not accepting Annex E may not implement. MIPI did not search for applicable IP and disclaims any duty to. No other IP licence is implied. | https://www.mipi.org/terms-conditions-i3c-basic |
| MIPI I3C (full) v1.0/1.1/1.1.1/v1.2 (Feb 2025) | Members only: "The full I3C specification is available only to MIPI Alliance members" | MIPI member RF terms under membership agreement/bylaws; non-members get no right to implement full I3C from MIPI ("MIPI no longer publishes the full I3C specification publicly"). | https://www.mipi.org/specifications/i3c-sensor-specification ; https://mipi.org/resources/I3C-frequently-asked-questions |
| MIPI I3C HCI v1.2 (Apr 2023) | "Publicly available to developers and the open source community" — v1.2 public download; v1.0/v1.1 member or public-on-request | No IPR statement on the page | https://www.mipi.org/specifications/i3c-hci |
| MIPI I3C TCRI v1.0 (2022) | Listed as related spec to HCI (transfer command/response moved out of HCI into TCRI). Public availability not confirmed on pages read; chipsalliance/i3c-core README notes a MIPI account login is needed for referenced documents. | Not stated | https://www.mipi.org/specifications/i3c-hci ; https://github.com/chipsalliance/i3c-core |
| TTI (Target Transaction Interface) | Not mentioned on the HCI page read; referenced by i3c-core as part of the HCI/TCRI family. **Unresolved** — check the HCI v1.2 / TCRI document itself. | — | — |
| JEDEC JESD403-1 (Module Sideband Bus, DDR5; current JESD403-1C.01, 2024) and JESD300-x (SPD hub/ TS) | A listing shows JESD403-1C.01 as free; JEDEC says its standards are downloadable from jedec.org (registration requirement not confirmed; resellers also sell copies) | JEDEC patent policy is expected to apply; JESD403 builds on MIPI I3C Basic. Neither access terms nor patent letters were verified on jedec.org in this pass → unresolved. | https://www.mipi.org/blog/mipi-i3c-basic-in-jedec-ddr5-a-sum-greater-than-its-parts ; https://standards.globalspec.com/std/14483931/jesd403-1a |

### HDR modes: Basic vs full I3C
- I3C Basic v1.0: no HDR modes (FAQ: HDR modes "only available in I3C v1.x"); targets must still recognise the HDR exit pattern (F19).
- I3C Basic v1.1.1 / v1.2: includes **HDR-DDR (F16)** and **HDR-BT (F18)** (MIPI spec page: "HDR Double Data Rate (HDR-DDR) and HDR Bulk Transport (HDR-BT)").
- **HDR-TSP / HDR-TSL (F17)**: not listed for I3C Basic on any MIPI page read → treated as full-I3C (member) feature. Also excluded from Basic per FAQ: Timing Control Async Mode 1 (part of F15), SDR-ML corrections. Optional multi-lane listed for Basic v1.1.1.
- NXP free target RTL (R04) omits HDR-DDR, HDR-Ternary, time control and controller role (paid versions via Silvaco).

### What an IP implementer must check
1. Which spec text the design is built from: building from Basic means accepting Annex E reciprocity (your own essential claims become RAND-Z to other Basic implementers).
2. Keep every feature inside the Basic feature set unless the company is a MIPI member (F17 ternary, async timing-control modes are full-I3C only).
3. RAND-Z covers only **essential** claims of committing parties — non-essential implementation patents (e.g. IBI arbitration optimisations, DAA chaining, hot-join deadlock solvers below) and non-participant patents are **not** covered.
4. Spec copies cannot be redistributed outside the organisation; do not commit the PDFs to a public repo.
5. HCI/TCRI register model (F20–F22): verify licence/IPR terms in the HCI/TCRI documents themselves (none stated on web page).
6. JEDEC sideband (JESD403/JESD300) features: check JEDEC patent policy and any disclosed patent letters for those standards.

## 2. Implementation licences of open RTL references

| Ref | Repo | Licence (SPDX) | Reuse conditions / notes |
|---|---|---|---|
| R01 | chipsalliance/i3c-core | Apache-2.0 | Keep LICENSE + NOTICE, mark modified files (§4). §3 grants a patent licence from each contributor for claims necessarily infringed by their contribution; terminates if you sue claiming the work infringes. Depends on Caliptra RTL / `third_party` submodules — check each submodule's licence. README claims compliance with I3C Basic 1.1.1, HCI 1.2, TCRI 1.0. |
| R02 | lowRISC OpenTitan (i3c IP) | Apache-2.0 | Same Apache-2.0 obligations as R01; individual files carry SPDX headers — keep them. |
| R03 | analogdevicesinc/hdl (i3c_controller) | GPL-2.0-only **OR** ADI-BSD (per-module choice) | Repo has no single licence; each module's header rules. ADI-BSD path: closed bitstreams allowed only if the design "attaches to an ADI device" (restrictive, not OSI-open). GPL-2 path: whole combined HDL must be released under GPL with the bitstream (copyleft) — unsuitable for proprietary ASIC reuse. Build system BSD-1-Clause. Check `library/i3c_controller/*.v` headers individually. Source: https://raw.githubusercontent.com/analogdevicesinc/hdl/main/LICENSE |
| R04 | NXP/i3c-slave-design | BSD-3-Clause-style (© NXP B.V. 2015-2019) | Retain copyright, conditions, disclaimer; binary/hardware notice may be on a web page; no endorsement. Explicit: "No license under any third-party patent is granted or implied." Free version omits HDR-DDR, HDR-Ternary, time control, controller role. README1ST.pdf not read (PDF not rendered). Source: https://raw.githubusercontent.com/NXP/i3c-slave-design/master/license |
| R05 | MIPI-Alliance/i3c_debug_target | BSD-3-Clause | Bundles NXP target RTL under "full BSD 3-line License" with same third-party patent disclaimer; Chipyard-generated RISC-V sources have no stated licence on page — check before reuse. |
| R06 | mirafra (I3C) | Apache-2.0 | Apache-2.0 obligations as R01. |

Key points: Apache-2.0 is the only licence here with an express contributor patent grant (§3) — limited to contributors' own claims, not third parties' or MIPI members'. BSD-3 grants no patent rights (NXP states it explicitly). GPL-2.0 is copyleft for the combined design.

## 3. Patent evidence

Queries (2026-12-23): Google Patents direct fetch of each number (`https://patents.google.com/patent/<US#>`); WebSearch: "patents.google.com I3C hot-join patent"; "patent I3C secondary master mastership handoff Qualcomm"; "patent ternary symbol encoding I3C HDR ternary Qualcomm US patent"; "patent I3C hub target controller ports". No patent found for I3C hub or controller handoff in this pass (only product docs / Linux patches) → **unresolved gap**.

Relevance labels: **identified evidence** = claim 1 or summary explicitly ties the invention to an I3C mechanism in the taxonomy; **possible relevance** = I3C-related but tied to an optional/derivative mechanism or to non-I3C-standard behaviour; **unresolved** = claims not read / status unclear. Several Google pages were truncated before the claims; there the topic comes from abstract/summary — "claims not read" noted.

| # | Number | Title | Assignee (current, per Google) | Juris. | Status as shown (2026-12-23) | Features touched | Relevance label | URL |
|---|---|---|---|---|---|---|---|---|
| 1 | US11144486B2 | System and method for overcoming in-band interrupt starvation with dynamic address remapping | Dell Products LP | US | Active; anticipated exp. 2040-02-27 | F10, F07, F23 | Identified evidence (claim 1: controller re-assigns dynamic addresses when higher-address target's IBIs are starved) | https://patents.google.com/patent/US11144486B2/en |
| 2 | US11144490B2 | Optimal I3C in-band interrupt handling through reduced slave arbitration cycles | Qualcomm Inc | US | Expired – fee related (page also shows adj. exp. 2040-02-14) | F10 | Possible relevance (expired per Google; claims not read) | https://patents.google.com/patent/US11144490B2/en |
| 3 | US11321269B2 | Dynamic address allocation in improved inter-integrated circuit communication | NXP B.V. | US | Active; anticipated exp. 2040-12-09 | F07, F30 | Possible relevance (chained status-signal DAA for multi-instance targets; claims not read) | https://patents.google.com/patent/US11321269 |
| 4 | US11847079B2 | Dynamic addressing system and method in a digital communication interface | STMicroelectronics SRL | US | Active; adj. exp. 2042-04-06 | F07, F08 | Possible relevance (claim 1: daisy-chain position-based address with slave counters — non-standard DAA variant) | https://patents.google.com/patent/US11847079 |
| 5 | US11544132B2 | Communication apparatus, communication method, program, and communication system | Sony Semiconductor Solutions | US | Active; adj. exp. 2039-04-15 | F02, F26, F27 (CCI over I3C) | Possible relevance (target error on undefined index → NACK until restart/stop; claims not read) | https://patents.google.com/patent/US11544132 |
| 6 | US11030133B2 | Aggregated in-band interrupt based on responses from slave devices on a serial data bus line | Qualcomm Inc | US | Active; anticipated exp. 2039-08-26 | F10 | Identified evidence (claim 1: host trigger, sequential target responses, IBI identified by position) | https://patents.google.com/patent/US11030133 |
| 7 | US10678723B2 | Urgent in-band interrupts on an I3C bus | Qualcomm Inc | US | Active; adj. exp. 2038-12-02 | F10, F05 | Identified evidence (I3C IBI signalling; claims not read) | https://patents.google.com/patent/US10678723 |
| 8 | US11023408B2 | I3C single data rate write flow control | Qualcomm Inc | US | Active; adj. exp. 2039-08-09 | F01, F02 (T-bit write termination) | Identified evidence (topic overlaps SDR write T-bit behaviour; claims not read) | https://patents.google.com/patent/US11023408 |
| 9 | US11531608B2 | Error signaling windows for phase-differential protocols | Qualcomm Inc | US | Active; adj. exp. 2040-11-10 | F17, F26 | Possible relevance (HDR-TSP/TSL error window; F17 is full-I3C only; claims not read) | https://patents.google.com/patent/US11531608 |
| 10 | US10579581B2 | Multilane heterogeneous serial bus | Qualcomm Inc | US | Expired – fee related (anticipated exp. 2038-11-29) | F16, F17 (multi-lane) | Possible relevance (expired per Google) | https://patents.google.com/patent/US10579581 |
| 11 | US20180062887A1 | Using full ternary transcoding in I3C high data rate mode | Qualcomm Inc | US | Abandoned application (not granted) | F17, F19 | Possible relevance (abandoned — prior-art value only) | https://patents.google.com/patent/US20180062887A1/en |
| 12 | US12613753B2 | Architecture to prevent controller-to-controller deadlock | Microsoft Technology Licensing LLC | US | Active; adj. exp. 2044-07-04 (granted 2026-04-28) | F11, F12, F13 | Possible relevance (hot-join deadlock solver; claims not read) | https://patents.google.com/patent/US12613753 |
| 13 | US12353349B2 | Hot transition of I2C to I3C | Mellanox Technologies Ltd | US | Active; adj. exp. 2043-04-27 | F03, F04, F08 | Possible relevance (target switches I²C/I3C and message vs register mode by address; claims not read) | https://patents.google.com/patent/US12353349 |

Unresolved: controller-role handoff (F12) and I3C hub patents — none located; Intel/Synopsys/Cadence assignee searches not completed in this pass; non-US family members (EP/CN/WO) not checked; claim 1 text not read for 9 of 13 records. Possible next query: Google Patents `"I3C" ("secondary controller" OR "controller role") assignee:(Intel OR Synopsys OR Cadence)`.

No item above is a clearance or infringement finding. Essential-claim RAND-Z under I3C Basic Annex E may cover some of these if held by committing contributors and essential to a compliant Basic implementation — that determination is out of scope.

## 4. Document copyright
All retained datasheets and specifications are vendor/MIPI copyright, kept locally for internal research only and not redistributed (MIPI I3C Basic terms restrict copies to the downloader's organisation).
