# Feature taxonomy — MIPI I3C controller and target (frozen 2026-12-23)

Each feature has one ID. Evidence is recorded per source as `present` (explicitly documented or implemented), `absent` (explicitly stated as not supported), `not-reported` (silent) or `ambiguous` (mentioned but cannot be mapped to the definition). Only `present` counts in a numerator; `absent` and `present` count in the denominator; `not-reported` and `ambiguous` are excluded from the denominator only when the source cannot show the feature (for example a target-only device for a controller-only feature: `n/a-role`).

Role applicability: C = controller-side feature, T = target-side feature, B = both. A source whose block lacks the role (for example a sensor that is only a target) is recorded `n/a-role` for a role-specific feature and left out of the denominator (R-011).

| ID | Role | Normalized feature | Definition used for counting |
|---|---|---|---|
| F01 | C | SDR controller transfers | Controller issues I3C SDR private write/read with 7'h7E broadcast header, T-bit, repeated START and STOP |
| F02 | T | SDR target transfers | Block responds as an I3C target to SDR private write/read at its dynamic address |
| F03 | C | Legacy I²C target support on a mixed bus | Controller addresses legacy I²C (Fm/Fm+) targets on the same bus with I²C timing |
| F04 | T | I²C-mode target (static address) | Target answers I²C transfers at a static address before it has a dynamic address |
| F05 | B | Open-drain / push-pull phase switching | SDA driver switches between open-drain (arbitration, ACK) and push-pull (data) phases; high-keeper / pull-up handling |
| F06 | C | Programmable SCL timing | Separate programmable open-drain and push-pull SCL high/low periods, bus-free / bus-available times |
| F07 | B | ENTDAA dynamic address assignment | ENTDAA procedure with 48-bit provisioned ID, BCR, DCR and address arbitration |
| F08 | B | SETDASA / SETAASA | Dynamic address from static address (direct SETDASA or broadcast SETAASA) |
| F09 | B | Common Command Codes (CCC) | Broadcast and direct CCC framing; the block issues (C) or decodes and answers (T) the required CCCs (ENEC/DISEC, RSTDAA, GETPID/BCR/DCR, GETSTATUS, SETMWL/SETMRL, GETMWL/GETMRL) |
| F10 | B | In-Band Interrupt (IBI) | Target-initiated interrupt by address arbitration, with optional mandatory data byte and payload; controller accepts / NACKs and stores it |
| F11 | B | Hot-Join | Late-joining target requests address with 7'h02; controller accepts and runs DAA |
| F12 | B | Controller role request / handoff | Secondary (standby) controller requests the bus (CRR / GETACCCR / DEFTGTS) and takes or hands over the Active Controller role |
| F13 | B | Target reset action | RSTACT CCC and the target reset pattern (peripheral or whole-chip reset) |
| F14 | B | Group addressing | SETGRPA / RSTGRPA group address for multicast writes |
| F15 | B | Timing control / max data speed | SETXTIME/GETXTIME timing control or GETMXDS max data speed / turnaround reporting |
| F16 | B | HDR-DDR mode | High Data Rate Double Data Rate transfers (ENTHDR0, command/data words, CRC5) |
| F17 | B | HDR-TSP / HDR-TSL | High Data Rate Ternary Symbol modes |
| F18 | B | HDR-BT mode | High Data Rate Bulk Transport (v1.1+) |
| F19 | B | HDR exit / restart pattern | Block generates (C) or detects (T) the HDR exit / restart pattern even without HDR data support |
| F20 | C | Command / response queue model | Software pushes transfer descriptors to a command queue and reads results from a response queue (not register-by-register bit banging) |
| F21 | C | MIPI HCI register interface | Register map follows the MIPI I3C Host Controller Interface (HCI) specification |
| F22 | T | Target Transaction Interface (TTI) | Target-side queue interface defined with HCI (TTI) or equivalent descriptor queues |
| F23 | C | Device address / characteristics tables | Hardware tables of attached devices (DAT/DCT or equivalent: address, IBI acceptance, PID/BCR/DCR) |
| F24 | B | TX/RX data FIFOs with thresholds | Data FIFOs with programmable thresholds and status |
| F25 | B | DMA request interface | Hardware DMA request/handshake for TX/RX/IBI data |
| F26 | B | Interrupt and error reporting | Interrupt sources with enables and detailed error types (parity, CRC, NACK, CE0-CE3, TE0-TE6, overflow, timeout) |
| F27 | B | Error recovery | Documented recovery: abort, HDR exit, CE recovery, GETSTATUS-based or target error TE handling |
| F28 | B | Input spike / glitch filter | Programmable or fixed 50 ns spike filter on SCL/SDA for I²C compatibility |
| F29 | B | Low-power / wake-up support | Wake-up from a low-power state on bus activity, IBI or address match; clock gating while idle |
| F30 | T | Multiple / virtual target addresses | One block presents more than one target address (virtual targets) |
| F31 | B | Standard bus host interface | Register access over a standard on-chip bus (APB, AHB, AXI, Avalon, TL-UL) |
| F32 | B | Device recovery / firmware recovery protocol | OCP / DMTF / MCTP or OCP Recovery over I3C target (security and platform management) |

Abbreviations and feature explanations are in section 14 of the report.
