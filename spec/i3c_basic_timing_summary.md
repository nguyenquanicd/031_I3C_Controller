# I3C Basic - Timing and Electrical Summary

Independent engineering notes by VLSI Technology. Not a copy or substitute of the MIPI specification; MIPI Alliance holds the copyright of the specification. Read the official specification for normative text.

- Official source: https://www.mipi.org/specifications/i3c-sensor-specification
- Terms of use of the public I3C Basic edition: https://www.mipi.org/terms-conditions-i3c-basic
- Versions consulted: I3C Basic v1.0 (2018), I3C Basic v1.1.1 (2021), I3C Basic v1.2 (2024)
- Date: 2026-12-23

## 0. Conventions

- Values are from v1.2 unless a column says otherwise. Locators: v1.2 Table 46 [PDF p186] electrical, Table 48
  [PDF p189] legacy I2C, Table 49 [PDF p190-191] open-drain, Table 50 [PDF p192-193] push-pull. Older tables:
  v1.0 Tables 57-59 [PDF p124-126]; v1.1.1 Tables 84-87 [PDF p381-386].
- The PDF tables did not extract cleanly. Cells marked "(verify in spec)" are VLSIT's best reading.
- tDIG_x values are times seen at the receiver (measured at VIL / VIH); plain tLOW / tHIGH are driver-side values.

## 1. Electrical (SDR) [v1.2 Table 46, PDF p186]

| Parameter | Value | Notes |
|---|---|---|
| Supply classes (min / typ / max) | 1.1 / 1.2 / 1.3 V; 1.65 / 1.8 / 1.95 V; 2.97 / 3.3 / 3.63 V | three VDD classes |
| VIL max | 0.3 x VDD | |
| VIH min | 0.7 x VDD | |
| Input hysteresis | 0.1 x VDD (min) | |
| VOL max | 0.18 V at 2 mA when VDD < 1.4 V; 0.27 V at 3 mA when VDD >= 1.4 V | verify current/voltage pairing in spec |
| VOH min | VDD - 0.18 V / VDD - 0.27 V (same split) | verify in spec |
| Bus capacitance Cb | 50 pF per line (max at full speed) | |
| Open-drain rise estimate | about 0.8473 x Rpullup x Cb (VIL to VIH) | used to size tLOW_OD |
| SCL drive | never open-drain in I3C mode | note 6 |
| High-keeper | needed for handoff and for HDR-BT line parking | note 7 |

Optional alternate electrical (F010): adds a 1.0 V class and up to 100 pF bus load with relaxed timing. [v1.2 §6.11,
PDF p435-437] (verify table values in spec)

## 2. Open-drain timing [v1.2 Table 49, PDF p190-191]

| Symbol | Min | Max | Unit | Meaning / VLSIT note |
|---|---|---|---|---|
| tLOW_OD | 200 | - | ns | SCL low in OD phases; long enough for the pull-up to raise SDA. A Controller may go shorter if it knows SDA is already high |
| tDIG_OD_L | tLOW_OD(min) + tfDA_OD(min) | - | ns | receiver-side low |
| tHIGH_INIT | 200 | - | ns | SCL high for the first broadcast header (spike-filter disable); new in v1.1.1 |
| tHIGH (mixed bus) | - | 41 | ns | keeps I2C devices with a 50 ns filter blind |
| tDIG_H (mixed) | - | tHIGH + tCF | ns | |
| tHIGH (pure bus) | 24 | - | ns | same as push-pull minimum |
| tDIG_H (pure) | 32 | - | ns | |
| tfDA_OD | - | 12 | ns | SDA fall time in OD |
| tSU_OD | 3 | - | ns | SDA setup to SCL rise in OD |
| tCAS | 38.4 | 1 us / 100 us / 2 ms / 50 ms | - | START to first SCL fall; max per activity state 0..3; Targets without ENTASx assume 50 ms |
| tCBP | tCAS(min) / 2 | - | - | last SCL rise to STOP |
| tCRHPOverlap | tDIG_OD_L(min) | - | ns | line overlap during handoff; may be ignored with external keepers on both lines |
| tAVAL | 1 | - | us | Bus Available |
| tIDLE | 200 | - | us | Bus Idle |
| tNEWCRLock | tAVAL(min) | - | - | new Controller must not pull SDA low (verify min/max column) |

- Mixed bus with Fm legacy parts: the Fm tBUF exceeds tAVAL by 300 ns, so the larger value governs. [v1.2 Table 49 note 7, PDF p191]
- On a legacy bus where I2C devices must see the START, tCAS min is longer (see bus conditions section).

## 3. Push-pull timing (SDR, ML, HDR-DDR, HDR-BT) [v1.2 Table 50, PDF p192-193]

| Symbol | Min | Typ | Max | Unit | VLSIT note |
|---|---|---|---|---|---|
| fSCL | 10 kHz | 12.5 MHz | 12.9 MHz | - | 12.5 sustained; short bursts up to 12.9 from jitter |
| tLOW | 24 | - | - | ns | driver side |
| tDIG_L | 32 | - | - | ns | receiver side |
| tHIGH_MIXED | 24 | - | - | ns | mixed bus |
| tDIG_H_MIXED | 32 | - | 45 | ns | max keeps I2C devices blind (verify max column) |
| tHIGH (pure) | 24 | - | - | ns | |
| tDIG_H (pure) | 32 | - | - | ns | |
| tSCO | - | - | 20 | ns | Target clock-to-data out; 12 ns in v1.0 and v1.1.1 |
| tCR, tCF | - | - | 100e6 / fSCL, capped at 60 | ns | v1.2 text; v1.0 / v1.1.1 show 150e6 / fSCL (verify) |
| tHD_PP Controller | tCR + 3 (rise-edge data), tCF + 3 (fall-edge data) | - | - | ns | both edges matter in DDR |
| tHD_PP Target | 0 | - | - | ns | |
| tSU_PP | 3 | - | - | ns | |
| tCASr | tCAS(min) / 2 | - | - | - | Sr to first SCL fall |
| tCBSr | tCAS(min) / 2 | - | - | - | SCL rise before Sr |
| Cb | - | - | 50 | pF | |
| HDR-BT fSCL | 0.1 (verify) | 12.5 | 12.9 | MHz | |
| tBT_HO | - | - | verify | - | HDR-BT Controller-to-Target handoff delay (extraction unclear) |
| tBT_DBD | - | - | 1024 | bytes | max delay bytes per HDR-BT data block; renamed from tBT_STALL |

Notes in VLSIT words:

- fSCL = 1 / (tDIG_L + tDIG_H). 32 ns + 48 ns = 80 ns gives 12.5 MHz at a 40/60 duty cycle; that corner is why
  the 32 ns minimum exists.
- If SCL high is 50 ns or more, I2C devices may see the traffic; a Controller must then account for them.
- tSCO above 20 ns: the Target must set BCR[0], support GETMXDS and report tSCO class 7 in maxRd[5:3].
- The tSCO budget assumes a 4 mA class driver into 50 pF (verify in spec).

## 4. Legacy I2C timing used on mixed buses [v1.2 Table 48, PDF p189]

These are the usual Fm / Fm+ numbers (the v1.2 table was hard to read; values match the I2C standard).

| Symbol | Fm | Fm+ | Unit |
|---|---|---|---|
| fSCL max | 0.4 | 1 | MHz |
| tSU_STA min | 600 | 260 | ns |
| tHD_STA min | 600 | 260 | ns |
| tLOW min | 1300 | 500 | ns |
| tHIGH min | 600 | 260 | ns |
| tSU_DAT min | 100 | 50 | ns |
| tHD_DAT min | 0 | 0 | ns |
| tr | 20 .. 300 | .. 120 | ns |
| tf | 20 x (VDD / 5.5) .. 300 | .. 120 | ns |
| tSU_STO min | 600 | 260 | ns |
| tBUF min | 1.3 | 0.5 | us |
| tSPIKE | 0 .. 50 | 0 .. 50 | ns |

## 5. Bus conditions and long timers

| Item | Value | Locator |
|---|---|---|
| Bus Free (pure bus) | tCAS | [v1.2 PDF p74] |
| Bus Free (mixed bus) | tBUF (Fm 1.3 us, Fm+ 0.5 us) | [v1.2 PDF p74] |
| Bus Available | tAVAL = 1 us | [v1.2 Table 49, PDF p190] |
| Bus Idle | tIDLE = 200 us | [v1.2 Table 49, PDF p190] |
| Activity state limits | 1 us / 100 us / 2 ms / 50 ms | [v1.2 Table 21, PDF p114] |
| Target read abandon | SCL unchanged >= 150 us (verify unit) | [v1.2 PDF p70] |
| TE0/TE1 optional exit | both lines high > 60 us | [v1.2 PDF p168] |
| Dead bus (DBR) | SCL not low within 50 ms after SDA low | [v1.2 §4.3.8, PDF p166-167] |
| CE3 handoff wait | >= 100 us or the activity-state delay, whichever is larger | [v1.2 PDF p170], [v1.2 PDF p365] |
| Primary restart after whole-chip reset | watch tIDLE, pull SDA low, wait 50 ms | [v1.2 PDF p179] |
| RSTACT default recovery | 1 ms peripheral, 1 s whole, 100 ms debug | [v1.2 PDF p152-154] |

## 6. Clock stalling (F009) [v1.2 PDF p429-430], [v1.0 Table 11, PDF p55], [v1.1.1 Table 10, PDF p77]

| Stall point (SCL low) | Recommended max | Absolute max |
|---|---|---|
| ACK / NACK bit | 15 ms (verify) | 15 ms |
| Write parity bit | 100 us | 15 ms |
| Read T-bit | 100 us | 15 ms |
| First bit of assigned address in ENTDAA | 100 us | 15 ms |

No other point may be stretched. Targets never stretch SCL (no I2C clock stretching).

## 7. HDR pattern timing [v1.2 §4.3.10, PDF p181-184], [v1.2 §4.3.9, PDF p174-177]

| Pattern | Shape | Edge spacing |
|---|---|---|
| HDR Exit | SCL low; SDA: 4 falling edges; then STOP | each SDA level >= tDIG_H |
| HDR Restart | SCL low; SDA: fall, rise, fall, rise; then SCL rise | >= tDIG_H |
| Target Reset | SCL low; 14 SDA transitions ending high; then Sr; then STOP | >= tDIG_H |

## 8. Version changes in timing

| Item | v1.0 | v1.1.1 | v1.2 |
|---|---|---|---|
| tSCO max | 12 ns | 12 ns | 20 ns |
| BCR[0] threshold | tSCO > 12 ns | tSCO > 12 ns | tSCO > 20 ns |
| maxRd[5:3] tSCO codes | 8, 9, 10, 11, 12 ns | 8, 9, 10, 11, 12 ns | 8, 12, 15, 20 ns |
| tHIGH_INIT | not defined | 200 ns min | 200 ns min |
| First header for spike filter | not specified | OD timing long enough for the filter | Fm / Fm+ timing |
| tCR / tCF formula | 150e6 / fSCL, cap 60 ns | 150e6 / fSCL, cap 60 ns | 100e6 / fSCL, cap 60 ns (verify) |
| HDR-BT delay limit | - | tBT_STALL | tBT_DBD (renamed) |
| Table locators | Tables 57-59, PDF p124-126 | Tables 84-87, PDF p381-386 | Tables 46-50, PDF p186-193 |

## 9. Implementation notes (VLSIT arithmetic, not from the specification)

### 9.1 Controller SCL generation

- At 12.5 MHz the period is 80 ns. With a 100 MHz core clock (10 ns step) the only split that keeps both phases
  above 32 ns is 40 ns low / 40 ns high (4 + 4 cycles). A 30 / 50 split would break the 32 ns low minimum. The
  40/40 split leaves 8 ns per phase for edge rates and skew.
- With a 50 MHz core clock (20 ns step) 12.5 MHz needs 2 + 2 cycles = 40 / 40 ns: legal, but no fine duty
  control. The next slower point is 3 + 2 cycles (100 ns, 10 MHz).
- Mixed fast bus: SCL high must stay <= 41 ns. At 100 MHz use 3 or 4 cycles high (30-40 ns); low time can be any
  count, for example 28 cycles low + 4 high = 320 ns (3.125 MHz).
- Open-drain phases: tLOW_OD >= 200 ns needs 20 cycles at 100 MHz; tHIGH_INIT >= 200 ns also 20 cycles. For the
  first header in v1.2 use Fm+ (tLOW >= 500 ns, tHIGH >= 260 ns) or Fm numbers: 50 / 26 cycles or 130 / 60 cycles.
- tCAS min 38.4 ns -> 4 cycles at 100 MHz; tCBP and tCASr min 19.2 ns -> 2 cycles.
- Make every count a register field so one RTL meets all bus types.

### 9.2 Long timers

| Timer | 100 MHz cycles | Counter bits |
|---|---|---|
| tAVAL 1 us | 100 | 7 |
| tIDLE 200 us | 20 000 | 15 |
| 60 us (TE0 exit) | 6 000 | 13 |
| 100 us (stall, CE3) | 10 000 | 14 |
| 150 us (read abandon) | 15 000 | 14 |
| 15 ms (stall limit) | 1 500 000 | 21 |
| 50 ms (tCAS AS3, DBR) | 5 000 000 | 23 |
| 1 s (RSTACT whole) | 100 000 000 | 27 |

A cheaper option is a 1 us prescaler (7 bits at 100 MHz) feeding millisecond-range counters of 16 bits.

### 9.3 Target sampling and tSCO

- A Target that samples SCL/SDA with a system clock must see a 32 ns phase at least twice to be safe with a
  two-flop synchronizer: that needs about 16 ns or less per sample (>= 62.5 MHz), and more realistically
  >= 125 MHz (8 ns) to also detect START/STOP order. Clocking the shift register directly from SCL avoids that.
- tSCO 20 ns (v1.2) leaves very little room for a synchronizer path: driving SDA from an SCL-clocked flop (falling
  edge) is the usual way to meet it. If the design reads data through a 2-flop synchronizer at 100 MHz the delay
  is 20-30 ns plus pad, so it would exceed 20 ns and must set BCR[0] and report tSCO class 7.

### 9.4 HDR-DDR and HDR-BT throughput check

- HDR-DDR: 2 bits per SCL cycle, 12.5 MHz -> 25 Mb/s on the wire; 16 of 20 bits are payload -> 20 Mb/s before
  command and CRC overhead.
- HDR-BT quad lane: 8 bits per SCL cycle -> 100 Mb/s on the wire; about 97 Mb/s after framing (spec figure).
