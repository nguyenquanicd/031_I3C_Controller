# Research protocol and search log — MIPI I3C controller and target

Frozen: 2026-12-22. Profile: `full` (R-027). Source mode: `search` (R-026, user choice "Search for everything").

## 1. Question

What functions, features, architecture and microarchitecture does a MIPI I3C (Improved Inter-Integrated Circuit, MIPI Alliance) bus IP need in both the Controller role (Active and Secondary Controller) and the Target role, so that it interoperates with standard I3C and legacy I²C (Inter-Integrated Circuit) devices and with standard software stacks, and how common is each feature in commercial products, peer-reviewed papers and open RTL (register-transfer level) designs?

## 2. Scope (user-confirmed)

User choice 2026-12-22: Controller + Target.

1. Bus protocol: Single Data Rate (SDR) transfers, push-pull / open-drain phases, timing control, legacy I²C devices on a mixed bus.
2. Addressing and management: Dynamic Address Assignment (DAA: ENTDAA, SETDASA, SETAASA), Common Command Codes (CCC: broadcast and direct), group addressing, target reset.
3. Events: In-Band Interrupt (IBI) with mandatory data byte and payload, Hot-Join, Controller Role Request / handoff (Secondary Controller).
4. High Data Rate (HDR) modes: HDR-DDR (Double Data Rate), HDR-TSP / HDR-TSL (Ternary Symbol), HDR-BT (Bulk Transport), HDR exit pattern.
5. SoC integration: host register interface (APB, AHB, AXI, TL-UL), MIPI I3C Host Controller Interface (HCI) and Target Transaction Interface (TTI), FIFOs, Direct Memory Access (DMA), interrupts, clock/reset, pads (open-drain + push-pull, high-keeper).

Application context: general-purpose microcontroller and application SoCs of the VLSIT_OPEN_IP_CORE collection (026_I2C_Controller is a sibling IP), sensor hubs, DDR5 sideband management.

## 3. Inclusion and exclusion criteria

| Class | Included | Excluded |
|---|---|---|
| Product documents | Manufacturer or design-house datasheet, reference manual, product guide or databook of a product family that documents an I3C controller or target block; freely accessible without login | Product briefs, marketing pages, application notes (context only), duplicate revisions or derivative parts of one family |
| Papers | Peer-reviewed journal or conference paper, full text openly accessible, substantively about I3C (design, implementation, verification, HDR, IBI, DAA, application) | Abstract-only records, theses, slides, patents, white papers, preprints without peer-review proof, venues with doubtful peer review (context only) |
| RTL repositories | Public repository with HDL sources of an I3C controller or target, explicit licence, pinned commit | No licence (context only), software-only drivers (Linux, Zephyr: context only), forks counted once with their origin |
| Standards | MIPI I3C Basic v1.1.1 (public), MIPI I3C v1.1.1 (member), MIPI I3C HCI, JEDEC DDR5 SPD/sideband use of I3C | Kept as a separate evidence class; not counted toward thresholds |

Date range: 2016 (I3C v1.0 adoption) to 2026-12-22. Language: English.

## 4. Catalogs and queries

| Date | Catalog | Query | Batch |
|---|---|---|---|
| 2026-12-22 | Web search + vendor sites | Per family: `<vendor> <product> reference manual I3C` (NXP, ST, Renesas, Microchip, AMD, Lattice, Intel/Altera, sensor and hub vendors) | 1 |
| 2026-12-22 | Web search, scholarly indexes (IEEE Xplore, MDPI, Springer, Elsevier, Google Scholar) | `MIPI I3C controller design FPGA`, `I3C master controller Verilog implementation`, `I3C UVM verification`, `I3C HDR DDR mode`, `I3C in-band interrupt`, `I3C dynamic address assignment` | 1 |
| 2026-12-22 | GitHub (skill script `vlsit_rtl_repo_search.py`, GitHub API) | `i3c`, `i3c controller`, `i3c master verilog`, `i3c target`, `mipi i3c` | 1 |

Deduplication: product family key per vendor family; papers by DOI then title/authors; repositories by normalized URL, forks and vendored copies counted once with their origin.

## 5. Batch decisions

| Batch | Proposed | Approved by user | Result |
|---|---|---|---|
| 1 | 14 product docs, 6 papers, 15 RTL repos (see `vlsit_batch1_candidates.md`) | Yes, 2026-12-22: "as recommended" — D01, D03, D04, D05, D07, D08, D09, D10, D11, D12, D13, P01, R01-R06; D02 (same ST I3C IP as D01), D06 (2-page IP brief), D14 (content not verified), P02-P05 (peer review doubtful), P06 (I3C only background) not taken | Retained: 10 datasheet families, 1 paper, 6 RTL repositories (R05 target engine derived from R04; counted once for target-core features). D13 blocked by the publisher's bot filter (HTTP 404 to scripted clients; not bypassed). Shortfall: 9 papers. |
| 1b | User downloads closed peer-reviewed papers through their own access (option "I download the IEEE papers") | Yes, 2026-12-22 | No paper supplied; IEEE Xplore returned HTTP 420 to the in-app browser (not bypassed). User chose on 2026-12-23 to write the report now as INCOMPLETE (papers 1/10). |
| 1c | User supplied three MIPI I3C Basic specifications (v1.0, v1.1.1, v1.2) as context sources on 2026-12-23 | Yes, 2026-12-23 | Mapped to F01-F32 in work/evidence_standards.csv; not counted toward thresholds; PDFs not copied into the repository (MIPI redistribution restriction). Report revised as v2. |
