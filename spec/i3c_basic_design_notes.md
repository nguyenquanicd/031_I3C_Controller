# I3C Basic - Design Notes for a Controller and Target IP

Independent engineering notes by VLSI Technology. Not a copy or substitute of the MIPI specification; MIPI Alliance holds the copyright of the specification. Read the official specification for normative text.

- Official source: https://www.mipi.org/specifications/i3c-sensor-specification
- Terms of use of the public I3C Basic edition: https://www.mipi.org/terms-conditions-i3c-basic
- Versions consulted: I3C Basic v1.0 (2018), I3C Basic v1.1.1 (2021), I3C Basic v1.2 (2024)
- Date: 2026-12-23

## 0. How to read these notes

- The notes describe facts (values, codes, bit positions, required or optional status) and our own reading of the
  protocol behaviour. All prose and all tables are written by VLSIT. No figure or waveform of the specification is
  reproduced.
- Locator format: `[v1.2 §4.3.6, PDF p89]`. "PDF p" is the page index of the PDF file. Printed page numbers are
  lower: printed = PDF - 14 for v1.0, PDF - 18 for v1.1.1, PDF - 14 for v1.2.
- Unless a version is named, a statement refers to v1.2. Differences with older versions are listed in
  `i3c_basic_version_diff.md`.
- "verify in spec" marks a value that the text extraction did not show clearly. Check it against the PDF before
  using it in RTL.
- The v1.2 terms are used: Controller, Target, Active Controller, Secondary Controller. v1.0 uses the older
  Master/Slave words.
- Companion files: `i3c_basic_ccc_summary.md` (command codes), `i3c_basic_timing_summary.md` (timing and
  electrical numbers), `i3c_basic_version_diff.md` (changes between versions).

## 1. Device roles

| Role | Can drive SCL | Assigns addresses at bus start | Notes | Locator |
|---|---|---|---|---|
| Primary Controller | yes | yes (owns bus initialization) | first Active Controller after power-up; the only role allowed to use SETDASA and SETAASA | [v1.2 Table 4, PDF p49] |
| Secondary Controller | only after it receives the role | no at start | starts life as a Target; may run ENTDAA while it is Active Controller | [v1.2 Table 4, PDF p49], [v1.2 §6.5, PDF p359] |
| SDR-only Controller (Primary or Secondary) | yes | as above | no HDR mode support | [v1.2 Table 4, PDF p49] |
| Target | no (except HDR-BT read clocking) | no | must contain an HDR Exit Pattern detector | [v1.2 Table 4 note 2, PDF p49] |
| SDR-only Target | no | no | still needs the HDR exit detector | [v1.2 Table 4, PDF p49] |

Key points:

- A static address is optional for a Target. A Controller must keep memory for the addresses and characteristics
  of the Targets it manages. [v1.2 Table 4, PDF p49]
- Legacy I2C devices may share the bus. I2C features inside an I3C Target: Fm and Fm+ support is required; a static
  address is desirable; the 50 ns spike filter is not used by an I3C Target once it knows it is on an I3C bus;
  clock stretching, 20 mA drivers and 10-bit addressing are not used; I3C reserved addresses must not be used.
  [v1.2 Table 5, PDF p50]
- Legacy I2C devices are classified by the LVR index: index 0 has the 50 ns filter; index 1 has no filter but
  survives the maximum I3C SCL rate; index 2 has no filter and does not survive it. [v1.2 Table 6, PDF p51]

## 2. Characteristic registers

### 2.1 BCR (Bus Characteristics Register) [v1.2 Table 7, PDF p53]

| Bit | Meaning when set (or field value) |
|---|---|
| 7:6 | role: 2'b00 Target only, 2'b01 Controller-capable, 2'b10 and 2'b11 reserved |
| 5 | advanced capabilities: the device supports optional GETCAPS defining bytes (v1.0 meaning: HDR capable) |
| 4 | virtual Target support (v1.0 meaning: bridge device) |
| 3 | offline capable (may not answer at all times) |
| 2 | IBI carries a payload: the Mandatory Data Byte (MDB) follows the IBI ACK |
| 1 | the device can raise IBIs |
| 0 | data speed limit: the Controller must read GETMXDS before using full speed |

Rule: a Target whose tSCO exceeds 20 ns must set BCR[0] and support GETMXDS (12 ns in v1.0 and v1.1.1).
[v1.2 Table 50 note 7, PDF p193], [v1.2 GETMXDS text, PDF p136]

### 2.2 DCR and LVR

- DCR: 8-bit device type code allocated by MIPI; 0x00 means a generic device. [v1.2 Table 8, PDF p54]
- LVR (for legacy I2C devices, known by the Controller, sent to Secondary Controllers inside DEFTGTS):
  [v1.2 Table 9, PDF p54]

| LVR bits | Meaning |
|---|---|
| 7:5 | legacy index 0, 1 or 2 (see section 1); other values reserved |
| 4 | 0 = the device supports Fm+, 1 = Fm only |
| 3:0 | 0 is reserved; 1..15 are function or class codes |

### 2.3 Provisioned ID (PID, 48 bits) [v1.2 §4.3.4, PDF p77]

| Bits | Content |
|---|---|
| 47:33 | MIPI manufacturer ID (the 15 low bits of the assigned ID) |
| 32 | 1 = the rest is a random value; 0 = vendor-fixed value |
| 31:16 | part ID (fixed format) |
| 15:12 | instance ID (strap or fuse, lets several equal parts coexist) |
| 11:0 | vendor-defined (fixed format) |

The PID is sent MSB first during ENTDAA and in GETPID.

## 3. SDR bus phases

### 3.1 Drive modes

- Open-drain (OD) phases: the address header that follows a START (the arbitrable header), the ACK bit of every
  header, and the whole of ENTDAA except where noted below. [v1.2 §4.3.2.2, PDF p60]
- Push-pull (PP) phases: data bytes, T-bits, the header that follows a Repeated START (Sr) except its ACK bit.
  [v1.2 §4.3.2.2, PDF p60]
- The Controller supplies the open-drain pull-up on SDA. SCL is never open-drain in I3C mode.
  [v1.2 Table 46 note 6, PDF p186]
- High-keepers are required on both SDA and SCL so the lines keep their last value when nobody drives them. A
  keeper inside the Controller must be switchable off (needed for handoff). [v1.2 bus conditions, PDF p73-74]

### 3.2 START, STOP, Repeated START

- In SDR mode a Target must accept a STOP or an Sr at any point where SCL is high (it must not treat it as an
  error by itself). [v1.2 §4.3.2, PDF p55]
- A Target listens to: the broadcast address 7'h7E, its own dynamic address, and any group address it owns.
  [v1.2 §4.3.2, PDF p55]

### 3.3 Address header and arbitration [v1.2 §4.3.2.2, PDF p60-63]

- After a START the header is arbitrable. Each bit is sent open-drain; a device that sends 1 and reads 0 has lost
  and stops driving. Low wins, so a lower address has higher priority.
- Target-originated requests in the header:

| Request | Header sent by the Target | Condition |
|---|---|---|
| In-Band Interrupt (IBI) | own dynamic address, RnW = 1 | enabled by ENEC ENINT |
| Controller Role Request (CRR) | own dynamic address, RnW = 0 | only if BCR[7:6] = 2'b01 |
| Hot-Join | 7'h02, RnW = 0 | device has no dynamic address |

- A Target may start a request only (a) by pulling SDA low after a Bus Available condition, or (b) inside the
  header that follows a Controller START from Bus Free. After the Target pulls SDA low, the Controller must pull SCL
  low within tCAS and then clock the header. [v1.2 §4.3.2.2, PDF p60]
- Collision outcomes when the Controller sends the same address as a requesting Target [v1.2 PDF p63]:
  - Controller writes, Target raises IBI (RnW 1): the 0 of the write wins, the Controller keeps the bus.
  - Controller reads, Target sends CRR (RnW 0): the Target wins.
  - Same RnW value: neither side can tell; both treat it as NACK and the Controller retries after Sr.
- Arbitration speed-up (optional) [v1.2 §4.3.2.2.2, PDF p61-62]: not allowed on the first header after bus
  initialization. If every IBI-capable Target has an address in 7'h03..7'h3F (A6 = 0) and non-IBI Targets use
  7'h40..7'h7B, the Controller can switch to push-pull as soon as it has driven A6 = 1 unopposed. Keeping SCL high
  under 50 ns hides the transfer from I2C devices with spike filters.
- A Controller may begin a frame with START + 7'h7E simply to give Targets an arbitration slot before a private
  transfer. [v1.2 §4.3.6, PDF p95]

### 3.4 Address restrictions [v1.2 Table 10, PDF p64-65]

| Address | Rule |
|---|---|
| 7'h00, 7'h01, 7'h02, 7'h7E, 7'h7F | never assigned as dynamic address (7'h01 is used only by the point-to-point SETDASA form) |
| 7'h3E, 7'h5E, 7'h6E, 7'h76, 7'h7A, 7'h7C, 7'h7F | never used: one bit away from 7'h7E |
| 7'h03 | usable, with care (verify in spec) |
| 7'h04..7'h07 | conditional: avoid if I2C high-speed devices are present |
| 7'h78..7'h7B | conditional: avoid if 10-bit I2C devices are present |
| 7'h7C, 7'h7D | conditional: I2C device-ID use |

### 3.5 Data words and the ninth bit [v1.2 §4.3.2.3, PDF p66-71]

- Write data (Controller to Target): 8 data bits MSB first, then a T-bit equal to odd parity,
  `T = ~^data` (XOR of the 8 bits, inverted). The Controller holds it stable through SCL high.
- Read data (Target to Controller): the ninth bit is an end-of-data flag.
  - T = 0: last byte. The Target drives SDA low while SCL is low, releases to High-Z when SCL rises; the
    Controller then takes SDA low and issues STOP or Sr.
  - T = 1: more data follows. The Target drives SDA high and then releases it (the keeper holds high). The
    Controller can abort by pulling SDA low while SCL is high, which forms an Sr.
- Handoff after header ACK on a private write: the Target releases SDA when it sees SCL rise. The Controller drives
  SDA low after that same rising edge, so both hold the line low for a short time. The Controller drives the first
  data bit push-pull from the next SCL falling edge. [v1.2 §4.3.2.3.1, PDF p66]
- Handoff after IBI ACK when BCR[2] = 1: the Controller holds SDA low; the Target also drives SDA low after SCL
  rises, and drives the first MDB bit push-pull from the next SCL falling edge. [v1.2 §4.3.2.3.2, PDF p67]
- A Target should give up a read if SCL has not toggled for 150 us or more. [v1.2 PDF p70] (verify in spec - unit
  symbol lost in extraction)

### 3.6 Mixed buses and SCL duty cycle [v1.2 Table 11, PDF p71-72]

- Bus types: pure I3C; mixed fast (I2C devices with 50 ns filter); mixed slow (I2C devices without the filter,
  so SCL must be limited to the I2C rate during I3C traffic).
- On a mixed fast bus the SCL high time must stay below the I2C filter width (tHIGH_MIXED <= 41 ns open-drain). The
  low time can be stretched to slow the effective rate. Two worked combinations in the spec: about 40 ns high
  with 280 ns low (3.125 MHz) and 40 ns high with 80 ns low (about 8.3 MHz).

### 3.7 Bus conditions [v1.2 PDF p73-75]

| Condition | Definition (both lines high for at least) | Use |
|---|---|---|
| Bus Free | tCAS (pure bus) or tBUF (mixed bus) after STOP | Controller may START |
| Bus Available | tAVAL (1 us) | Target may pull SDA low to request (IBI, CRR, Hot-Join) |
| Bus Idle | tIDLE (200 us) | Hot-Join standard method; Primary Controller start-up checks |

Activity states (set by ENTAS0..3) tell Targets how long the Controller may leave between START and first SCL
edge: AS0 1 us, AS1 100 us, AS2 2 ms, AS3 50 ms. A Target that does not support ENTASx must allow the 50 ms worst
case. [v1.2 Table 21, PDF p114], [v1.2 PDF p75]

### 3.8 Spike filter rule [v1.2 §4.3.2, PDF p57-58]

- A Target may include an I2C style 50 ns filter so it works on I2C buses.
- The Controller's first header after initialization is 7'h7E/W. In v1.2 it must be sent with Fm or Fm+ timing
  (v1.1.1: open-drain timing long enough for the filter). The Target disables its filter after the ACK of that
  header.

### 3.9 Controller clock stalling (optional feature F009) [v1.2 §6.10, PDF p429-430]

- Only in SDR, only while SCL is low, and only at four points: the ACK/NACK bit; the write parity bit; the read
  T-bit; the first bit of the assigned address during ENTDAA.
- Absolute limit 15 ms. Recommended limit 100 us at the parity, T-bit and DAA points; the ACK point may use up to
  the 15 ms limit (verify in spec, table cell partly lost). Same numbers in v1.0 Table 11 (PDF p55) and v1.1.1
  Table 10 (PDF p77).

## 4. Dynamic Address Assignment (DAA)

### 4.1 Methods

| Method | CCC | Who may use | Notes | Locator |
|---|---|---|---|---|
| ENTDAA | 0x07 broadcast | any Active Controller | arbitration on PID+BCR+DCR | [v1.2 §4.3.4.2, PDF p78-80] |
| SETDASA | 0x87 direct, addressed by static address | Primary Controller only | one Target at a time | [v1.2 PDF p122-123] |
| SETAASA | 0x29 broadcast | Primary Controller only | every Target with a static address takes it as dynamic | [v1.2 PDF p147] |
| SETNEWDA | 0x88 direct | Active Controller | changes an existing dynamic address | [v1.2 PDF p124] |
| RSTDAA | 0x06 broadcast | Active Controller | clears dynamic addresses and group addresses | [v1.2 PDF p115] |

### 4.2 ENTDAA sequence (VLSIT summary) [v1.2 §4.3.4.2, PDF p78-80]

1. (Primary only, optional) assign known Targets first with SETDASA, or with SETAASA. On a mixed bus SETAASA comes
   before ENTDAA. A Target whose static address sits in a restricted range must not support SETAASA.
2. START, 7'h7E/W, ACK, ENTDAA code 0x07 (with T-bit parity).
3. Sr, 7'h7E/R. Every Target that has no dynamic address yet ACKs. No ACK means no Target is left: send STOP.
4. Each competing Target shifts out 64 bits open-drain: PID[47:0], BCR, DCR, MSB first. A Target that sends 1 and
   sees 0 drops out until the next round. The survivor is the device with the lowest 64-bit value.
5. The Controller may stall SCL after DCR (it needs time to pick an address).
6. The Controller sends 7 address bits plus PAR where `PAR = ~^DA[6:0]` (odd parity).
7. The winning Target checks PAR. Good parity: ACK and adopt the address. Bad parity: NACK and stay
   unassigned.
8. If NACK, the Controller may retry the same address once more; a second NACK means it leaves the procedure and
   runs its error handling.
9. Repeat from step 3 until 7'h7E/R gets NACK, then STOP.

- The Sr + 7'h7E/R header may be push-pull; all other ENTDAA bits are open-drain.
- PID collision check: if the number of assigned devices differs from the expected count, run RSTDAA and repeat
  DAA; up to three attempts is the suggestion. [v1.2 §4.3.4.3, PDF p81]
- A Target that is not yet addressed must still: act on ENTDAA, RSTDAA, ENEC, DISEC; recognize ENTHDR0..7 and wait
  for the HDR exit; accept SETDASA or SETAASA; ignore direct CCCs while tracking where they end; not flag address
  errors (TE0). [v1.2 §4.3.2, PDF p56-57]

### 4.3 Group addresses [v1.2 §4.3.4.4, PDF p82-83], [v1.2 PDF p59-60]

- A group address is assigned with SETGRPA (0x9B) and removed with RSTGRPA (0x2C or 0x9C). RSTDAA also removes all
  group addresses.
- Only writes go to a group: no private reads, no GET CCCs and no IBI from a group address.
- Count of supported groups is in GETCAP2[5:4].
- Secondary Controllers learn group membership from DEFGRPA (0x2B).
- Direct CCCs that may be sent to a group (multicast): ENEC, DISEC, ENTASx, SETMWL, SETMRL and similar set
  commands; SETDASA and SETNEWDA may not. [v1.2 Table 42, PDF p161-163]

### 4.4 Virtual Targets [v1.2 §4.3.2.1.2, PDF p59]

- One physical device can present several Targets, each with its own dynamic address. BCR[4] advertises this.
- GETCAPS with defining byte VTCAPS (0x93) describes the type (bridge, routing, hub, and so on). Required from
  v1.1.1 when BCR[4] = 1. [v1.2 §5.4, PDF p217-228]
- RSTACT defining byte 0x04 (direct) and 0x84 (GET) let the Controller find which virtual Targets share one reset.

## 5. Hot-Join [v1.2 §4.3.5, PDF p84-88]

- A device without a dynamic address joins by sending header 7'h02/W, with no payload.
- Controller response: ACK means "wait for ENTDAA" (the device stops requesting); NACK means "try later"; NACK
  followed by DISEC with DISHJ tells all devices to stop Hot-Join requests.
- Default: Hot-Join events are enabled; ENEC ENHJ / DISEC DISHJ toggle it. A device only counts as eligible for
  these CCCs after it has sent a Hot-Join.
- Standard method: the joining device waits for Bus Idle (tIDLE) before pulling SDA low.
- Passive method: the device watches for a frame that starts with 7'h7E/W and ends with STOP, and then joins in
  the header of the next START.
- Pads must be fail-safe so an unpowered device does not load the bus. [v1.2 §4.3.5.1, PDF p87]
- A Primary Controller that needs at least 1 ms to start must accept SDA held low by a joining device.
- Hot-Join only works with ENTDAA (SETDASA / SETAASA cannot serve a joining device).

## 6. In-Band Interrupt (IBI) [v1.2 §4.3.6, PDF p89-95]

### 6.1 Flow

1. Target pulls SDA low (Bus Available) or competes in a START header; sends own DA with RnW = 1.
2. Controller ACK: accepts. If BCR[2] = 1 the Target then sends the MDB and optional further payload bytes, each
   followed by a read T-bit; the last byte has T = 0. Payload length is limited by the IBI payload size set with
   SETMRL (third byte).
3. Controller NACK: refused; the Target retries later.
4. Controller NACK, then Sr, then DISEC DISINT (direct to that Target): refuse and disable.
- Priority is the address order of arbitration.
- Default: IBI enabled; ENEC/DISEC bit 0 controls it.

### 6.2 Mandatory Data Byte (MDB) [v1.1.1 Table 13, PDF p103], [v1.2 §5.1, verify page]

| MDB[7:5] group | Meaning | Notable values of MDB[4:0] |
|---|---|---|
| 3'b000 | user or vendor defined | any |
| 3'b001 | I3C WG | 0x0D error with extra data; 0x0E generic error, no data; 0x12 monitoring interrupt enable; 0x17 D2DT; others reserved |
| 3'b010 | other MIPI WGs | 0x00-0x01 Camera WG; 0x1C-0x1D Debug WG; rest reserved |
| 3'b011 | non-MIPI organisations | as assigned |
| 3'b100 | timing information | vendor value (verify in spec) |
| 3'b101 | Pending Read Notification | 0x0D Debug WG; 0x0E MCTP packet; 0x10-0x1F vendor; rest reserved |
| 3'b110, 3'b111 | reserved | - |

### 6.3 Pending Read Notification [v1.2 PDF p93-94]

- An IBI whose MDB group is 3'b101 announces data waiting to be read with a private read. Supported when GETCAP3[6]
  is 1. Only one notification may be outstanding at a time per Target.

### 6.4 Timing Control, Async Mode 0 (optional feature F005) [v1.2 §6.6, PDF p371-380]

- Only Async Mode 0 is part of I3C Basic (v1.1.1 and v1.2). Controllers that do timing control must support it;
  for a Target it is optional. Entered with SETXTIME sub-command 0xDF. [v1.2 Table 97, PDF p378]
- Target: at the event it starts a local counter and raises an IBI. On IBI ACK it latches count T_C1; at the T-bit
  of the MDB it latches T_C2; it then sends T_C1 and T_C2 as payload. If the IBI is refused, the counter keeps
  running until a later IBI is accepted. [v1.2 §6.6.3.2.1, PDF p379-380]
- Controller: latches its own counter at the ACK (C_REF) and at the MDB T-bit (C_C2), then computes
  `C_TS = C_REF - C_C2 * T_C1 / T_C2`. T_C1 = 0 means no time information. If T_C2 = 0 it scales with the
  Target clock rate read by GETXTIME.
- The calibration window is the nine bit times of the MDB; the Controller may stretch it with clock stalling.
- Sync mode and Async Modes 1-3 are not part of I3C Basic.

## 7. Controller role request and handoff

### 7.1 Request [v1.2 §4.3.6.3, PDF p94]

- A Controller-capable Target sends its own DA with RnW = 0. The Active Controller ACKs to accept (or NACKs).
  Controlled by ENEC ENCR / DISEC DISCR (bit 1). Default is enabled in Secondary Controllers.

### 7.2 Preparing the handoff (Active Controller, recommended) [v1.2 §6.5.3.1, PDF p361-363]

1. If the chosen Secondary did not request: check it with GETSTATUS. Activity field 2'b11 means it cannot take
   part; stop.
2. Disable events that could disturb the handoff (DISEC). The new Controller should re-enable them later.
3. If Multi-Lane is in use, bring Targets back to a frame format the Secondary supports (maybe 1-lane).
4. Change Activity State if the Secondary needs it (ENTASx; see GETMXDS CRHDLY).
5. If the Secondary may be out of date (deep sleep), send DEFTGTS (and DEFGRPA) and poll GETSTATUS PRECR until it
   reports ready.
- Steps 2-4 may run in any order; step 5 comes last. Capabilities may be cached from earlier GETCAPS / GETMXDS.

### 7.3 Handoff on the wire (VLSIT reading of the steps) [v1.2 §6.5.3.2, PDF p364-365]

| Step | Current Controller (CCR) | New Controller (NCR) |
|---|---|---|
| 1 | GETACCCR completes: NCR returns its DA<<1 with odd parity in bit 0 | High-Z on both lines |
| 2 | raises SCL, keeps SDA low | - |
| 3 | after tSU_STO drives SDA high (active or pull-up), then keeps only the OD pull-up | - |
| 4 | - | after seeing SDA high plus tSCO and flight time: drives SCL high in parallel, enables its own pull-up |
| 5 | after tCRHPOverlap (>= tDIG_OD_L min): releases SCL, disables pull-up, SDA High-Z | - |
| 6 | - | waits tNEWCRLock (must not pull SDA low during it), then may START |
| 7 | - | after tCAS pulls SCL low and sends an arbitrable header open-drain |

- The NCR should issue a START within 100 us, or within its activity-state delay if longer. If a Target pulls SDA
  low first, the NCR must answer by pulling SCL low (a START).
- If the NCR fails to take the bus, the former Controller recovers it (error CE3, section 10).
- A wrong address or NACK in GETACCCR cancels the handoff.

### 7.4 Secondary Controller minimum duties [v1.2 §6.5.3.3, PDF p366-367]

- Report BCR[7:6] = 2'b01. Respond to all required Target CCCs while acting as Target.
- Track the latest DEFTGTS (and DEFGRPA) to know all devices; it may also snoop ENTDAA.
- Keep memory for: device capabilities, dynamic addresses, supported protocols, group membership, Multi-Lane setup.
- Service IBIs it accepts; handle CRRs from other devices; hand the role on with GETACCCR.
- It may skip bus configuration duties and may defer requests it cannot serve (DISEC, then pass the role on).
- Before handing the role on, restore any bus state it changed.
- Optional CCC defining bytes that describe handoff needs: GETSTATUS PRECR (0x91), GETMXDS CRHDLY (0x91),
  GETCAPS CRCAPS (0x91).

### 7.5 DEFTGTS [v1.2 PDF p118-119]

- Broadcast 0x08, sent only when a Secondary Controller exists, and again after any Hot-Join or address change.
- Payload: count byte, then 4 bytes per device: DA<<1, DCR (or LVR for I2C), BCR, static address<<1.
- The first entry describes the Active Controller itself, with static field 7'h7E. Group entries use DCR = 0xFF.

## 8. HDR entry, exit and restart

- ENTHDRx is a broadcast CCC 0x20+x. I3C Basic defines mode 0 (HDR-DDR) and mode 3 (HDR-BT); codes for modes
  1, 2, 4-7 are not used in Basic. [v1.2 PDF p121]
- Every Target, even an SDR-only one, must notice ENTHDRx and then ignore the bus until the HDR Exit Pattern.
  [v1.2 Table 4 note 2, PDF p49], [v1.2 Table 16 note 3, PDF p110]
- HDR Exit Pattern (VLSIT description): with SCL held low and SDA starting high, SDA falls four times (each SDA
  level held at least tDIG_H), then a STOP is generated. [v1.2 §4.3.10, PDF p181-184]
- HDR Restart Pattern: with SCL low, SDA goes low, high, low, high, then SCL rises; the next HDR command follows.
  Only Targets that implement an HDR mode need to detect it. [v1.2 §6.1.2, PDF p236-237]
- Suggested detector (the spec gives a small example): a 4-stage shift register clocked by the inverted SDA (one
  stage per SDA falling edge), cleared asynchronously whenever SCL is high or when the device is not in HDR or
  error state. A full chain while SCL is still low means "exit seen". Enable it on ENTHDRx and in the TE0/TE1 error
  state. [v1.2 §4.3.10, PDF p182-183]

## 9. Target reset [v1.2 §4.3.9, PDF p174-180], RSTACT [v1.2 PDF p150-154]

### 9.1 Target Reset Pattern

- SCL held low; SDA makes 14 transitions (ends high), then Sr, then STOP. Edges are spaced by at least tDIG_H.
- A RSTACT CCC (if used) and the pattern must be in the same frame: no STOP between them (new rule in v1.2).
- If a Target pulled SDA low first (IBI), the Controller must serve that request before trying the pattern.

### 9.2 Default escalation (no RSTACT configured)

1. First pattern: reset the peripheral (function) part.
2. Second pattern with no RSTACT or GETSTATUS between: reset the whole chip.

### 9.3 RSTACT actions

| Defining byte | Action (SET) | Notes |
|---|---|---|
| 0x00 | no reset | must be supported |
| 0x01 | reset peripheral only (default) | must be supported |
| 0x02 | reset whole Target | optional |
| 0x03 | reset debug network adapter | optional |
| 0x04 | virtual Target detect (direct only) | flag only |
| 0x05-0x3F | MIPI reserved | |
| 0x40-0x7F | vendor | |
| 0x81 / 0x82 / 0x83 | GET: time to recover after peripheral / whole / debug reset | defaults 1 ms / 1 s / 100 ms |
| 0x84 | GET: virtual Target indication | |

- A GET with byte 0x00..0x7F returns the configured action; 0x80 if none is pending (0x00 in v1.1.1).
- A configured action is dropped at the next START (on the SCL falling edge after the START).
- Reset scope [v1.2 Table 45, PDF p178]: peripheral reset may optionally reset the dynamic address and
  configuration; whole-Target reset must reset the dynamic address and the configuration.
- Recovery time byte (v1.2) [v1.2 Table 39, PDF p154]: bit 7 picks the unit (0 = 10 ms, 1 = 1 s), bits 6:0 are the
  count; 0x00 and 0x80 mean 1 ms; 0xFF means unknown or too long. Older devices used fixed units per action.
- Primary Controller after a whole-chip reset: watch SCL for tIDLE; pull SDA low; wait 50 ms; then act as
  Controller and send RSTDAA. [v1.2 PDF p179]

## 10. Error detection and recovery [v1.2 §4.3.8, PDF p164-173]

### 10.1 Target errors

| Type | Detected when | Target action |
|---|---|---|
| TE0 | header after START/Sr is a near-miss of 7'h7E (7'h3E, 5E, 6E, 76, 7A, 7C, 7F with W, or 7E with R); not checked during ENTDAA | assume HDR may be active: wait for HDR Exit Pattern; optional alternative: both lines high > 60 us, then wait for STOP or START |
| TE1 | CCC code byte fails parity | same recovery as TE0 |
| TE2 | write data byte fails parity | ignore data until STOP or Sr |
| TE3 | assigned address fails PAR in ENTDAA | NACK; wait for Sr + 7'h7E/R |
| TE4 | in ENTDAA, header after Sr is not 7'h7E/R | NACK; wait for STOP |
| TE5 | CCC framing illegal (for example unsupported format) | NACK the direct address; wait for STOP or Sr |
| TE6 (optional) | own read data read back differs from what was driven | stop driving; wait for STOP or Sr |
| DBR (optional, Secondary) | Controller does not pull SCL low within 50 ms after SDA low (dead bus) | Secondary may take the bus |

- The 60 us value comes from the slowest HDR clock (10 kHz, 100 us period); 60 us is longer than any HDR high
  phase. [v1.2 PDF p168]

### 10.2 Controller errors

| Type | Detected when | Controller action |
|---|---|---|
| CE0 | illegal or unexpected response during a CCC | STOP, retry |
| CE1 (should) | read-back of own SDA differs | STOP, retry |
| CE2 | no ACK to 7'h7E | send HDR Exit Pattern then STOP (recovers Targets stuck in TE0/TE1/TE2/TE5/TE6) |
| CE3 | after handoff, new Controller does not take the bus | wait >= 100 us (or activity-state delay); pull SDA low; wait again; if still nothing, drive SCL and resume as Controller |

### 10.3 Escalation when a Target stops answering [v1.2 PDF p171]

1. Retry after a short delay if the device is known to need time.
2. Send GETSTATUS (cheap check).
3. Send START, 7'h7E/W, ignore ACK/NACK, HDR Exit Pattern, STOP.
4. If BCR[3] = 0: try slower SCL or longer low phase. If BCR[3] = 1: wait for its wake time or mark it offline
   (it will rejoin by Hot-Join).
5. (v1.1.1+) Target Reset Pattern: peripheral reset, then whole-chip reset.

### 10.4 Stuck lines [v1.2 PDF p172-173]

- SDA held low by an I2C device: give up to nine SCL clocks.
- SDA held low by an I3C Target during a read: clock up to 8 more bits and use the T-bit to end; holding SCL for
  about 150 us also makes the Target abandon the read.
- Full recovery: 19 or more SCL clocks, HDR Exit Pattern, then RSTDAA.

## 11. Optional features in I3C Basic v1.2

| ID | Feature | In Basic v1.2 | Locator |
|---|---|---|---|
| F001 | HDR-DDR | yes | [v1.2 §6.2, PDF p257] |
| F002 | HDR ternary (TSP/TSL) | no | [v1.2 §6.3, PDF p311] |
| F003 | HDR-BT (bulk transport) | yes | [v1.2 §6.4, PDF p313] |
| F004 | Secondary Controller | yes | [v1.2 §6.5, PDF p359] |
| F005 | Timing Control | partly (Async Mode 0 only) | [v1.2 §6.6, PDF p371-380] |
| F006 | Multi-Lane | partly (for HDR-BT) | [v1.2 §6.7, PDF p387] |
| F007 | Monitoring device | no | [v1.2 PDF p425] |
| F008 | Device to device tunneling | no | [v1.2 PDF p427] |
| F009 | Controller clock stalling | yes | [v1.2 PDF p429] |
| F010 | Alternate electrical (1.0 V, 100 pF) | yes (optional) | [v1.2 PDF p435] |

### 11.1 HDR-DDR summary [v1.2 §6.2, PDF p257-263, p310]

- Data on both SCL edges, in 20-bit words: 2 preamble bits, 16 payload bits, 2 parity bits.
- Preamble 2'b01: command or CRC word follows; 2'b10 / 2'b11: data word (used for continue / end handshakes).
- Command word payload (16 bits, VLSIT reading): RnW flag in bit 15, then the 7 command-code bits, then the 7
  address bits, then one spare bit (verify bit order in spec).
- Parity: PA1 = XOR of the odd-numbered payload bits; PA0 = XOR of the even-numbered bits, inverted.
- CRC word: 4'hC token, 5-bit CRC, then one setup bit. CRC-5 polynomial x^5 + x^2 + 1, seed 5'h1F.
- Throughput at 12.5 MHz SCL: 25 Mb/s raw, about 20 Mb/s payload.

### 11.2 HDR-BT summary [v1.2 §6.4, PDF p313-316]

- 1, 2 or 4 data lanes (2x, 4x, 8x the SDR bit rate per clock); about 97 Mb/s payload with 4 lanes at 12.5 MHz.
- Header block, then data blocks of 32 bytes; the last block may be short (2..32 bytes, even count).
- CRC-16 (x^16 + x^15 + x^2 + 1) required; CRC-32 optional (GETCAP3[5]).
- On reads the Target may drive SCL (source-synchronous). Not compatible with F008.
- Multi-Lane (F006) in Basic only serves HDR-BT lane setup via MLANE CCC (0x2D / 0x9D).

### 11.3 Features outside I3C Basic

- HDR-TSP, HDR-TSL (ternary), HDR modes 1, 2, 4-7.
- Timing Control sync mode and Async Modes 1-3.
- Monitoring devices, device-to-device tunneling (D2DXFER 0x97 is "N" in Basic).
- ENDXFER defining bytes for ternary (0x7F, 0x55) and monitoring (0xFC).

## 12. RTL implications (VLSIT's own interpretation, not normative)

### 12.1 Shared by both roles

- [ ] Separate OD and PP output enables per bit phase; SCL never OD in I3C mode; pad control for high-keeper and
      pull-up enable.
- [ ] Input synchronizers or an oversampling front end fast enough for 32 ns tDIG_H / tDIG_L (see the timing
      file for clock sizing).
- [ ] Odd-parity generator/checker `~^byte` for write T-bits and ENTDAA PAR.
- [ ] START / Sr / STOP detectors that run on the raw lines (asynchronous or oversampled) in every state.
- [ ] HDR Exit detector (4 SDA falls with SCL low) and, if HDR is implemented, HDR Restart detector.
- [ ] Bus condition timers: tCAS, tAVAL (1 us), tIDLE (200 us), tBUF for mixed buses; programmable by register.

### 12.2 Controller

- [ ] Header engine with arbitration loss detection, IBI / CRR / Hot-Join decode and per-source ACK/NACK policy.
- [ ] First 7'h7E/W after init with Fm/Fm+ timing (v1.2 spike-filter rule); configurable open-drain low/high times.
- [ ] Separate PP SCL high/low counters for mixed-fast duty-cycle control (high <= 41 ns option).
- [ ] ENTDAA engine: collect 64 bits, optional SCL stall after DCR, address + PAR, retry once on NACK, count check.
- [ ] Device table: DA, static address, PID, BCR, DCR/LVR, MWL/MRL, IBI payload size, group bits, MXDS limits.
- [ ] CCC engine with defining byte support, direct GET retry, NACK handling; DEFTGTS/DEFGRPA generator if a
      Secondary may exist.
- [ ] IBI receive FIFO with MDB, payload length limit from SETMRL, T-bit end detection, timestamp latch (Async
      Mode 0 C_REF / C_C2).
- [ ] Error engine: CE0..CE3, HDR Exit + STOP generator, Target Reset Pattern generator (14 SDA edges + Sr + P),
      9-clock and 19-clock bus clear.
- [ ] Optional clock stall control limited to the four allowed points and the 100 us / 15 ms limits.
- [ ] Handoff state machine (both directions) with tCRHPOverlap, tNEWCRLock, and CE3 watchdog.

### 12.3 Target

- [ ] Address match for 7'h7E, own DA, group addresses; pre-DA behaviour of section 4.2.
- [ ] Optional 50 ns spike filter with automatic disable after first 7'h7E/W ACK.
- [ ] ENTDAA participant: 64-bit shift with arbitration loss, PAR check, NACK on error.
- [ ] tSCO budget: read data must reach the pad within 12 ns (v1.0/v1.1.1) or 20 ns (v1.2) of SCL falling, else
      set BCR[0] and report via GETMXDS.
- [ ] IBI requester: Bus Available detection, arbitration, MDB + payload with T=0 end, retry on NACK, ENEC/DISEC
      state.
- [ ] Hot-Join requester (standard tIDLE wait and/or passive method) with DISHJ honoured.
- [ ] Error engine TE0..TE5 (TE6 optional) with 60 us both-high timeout option and 150 us read abandon timer.
- [ ] Target Reset Pattern detector (count 14 SDA edges with SCL low, then Sr, then STOP) plus RSTACT state,
      cleared at next START.
- [ ] Required CCC set: ENEC, DISEC, RSTDAA, SETMWL/SETMRL (if limits apply), GETSTATUS, GETCAPS (v1.1+), RSTACT,
      plus ENTDAA, SETNEWDA, GETPID, GETBCR, GETDCR when ENTDAA is supported.
