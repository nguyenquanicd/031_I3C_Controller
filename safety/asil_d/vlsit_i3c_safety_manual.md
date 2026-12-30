# VLSIT_I3C Safety Manual

For the integrator of this element. The analysis behind it is in the safety specification and the FMEDA workbook.

| Item | Value |
|---|---|
| Version / date | 0.3 / 2026-12-29 |
| Capability | ASIL D |
| Development | Safety Element out of Context |
| Configuration | CFG-D ASIL D set |
| Result | PASS (estimate, not for sign-off) |
| PMHF of the weakest goal | 0.0916 FIT |
| Share of the item target used as budget | 10.00 % |
| Operating hours | 10000 |
| Multiple-point fault detection interval | NOT STATED |

## 1. Safety goals and safe states

| Goal | Text | ASIL | Status | Safe state | FTTI (ms) |
|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong data to software or send wrong data on the bus without an indication. | D | assumed | alarm active, data marked invalid | 10 |
| SG-02 | The IP shall not make an unintended transfer or use a wrong address, command, direction or length without an indication. | D | assumed | alarm active, no new command, bus released | 10 |
| SG-03 | The IP shall not block the bus or drive SCL or SDA when it is not allowed to, also during a handoff, without an indication. | D | assumed | SCL and SDA released, alarm active | 50 |
| SG-04 | The IP shall not lose or delay a transfer, in-band interrupt or interrupt without an indication. | D | assumed | alarm active | 10 |

## 2. What the integrator must do

The capability above is valid only when every row is confirmed for the target system.

| ID | Topic | Assumption of Use | How to confirm it | Status |
|---|---|---|---|---|
| AOU-01 | Goals | The integrator confirms SG-01 to SG-04, their ASIL, safe states and FTTI against the hazard analysis of the item. The IP detects and reports within the first half of the FTTI; the SoC reacts in the second half. | NOT STATED | confirmed |
| AOU-02 | Failure budget | The IP may use 10 % of the item target: 10 FIT for ASIL B and 1 FIT for ASIL D. All base failure rates are placeholders until the foundry supplies data. | NOT STATED | confirmed |
| AOU-03 | End-to-end protection | Software or the sensor protects SDR read data and I2C data on the bus by a CRC and a counter, because the bus standards define no check code for them. No credit is taken for it in the FMEDA. | NOT STATED | confirmed |
| AOU-04 | APB code | The SoC generates the code of APB address, control and write data, checks the code of the read data, and supervises PREADY with a time-out. | NOT STATED | confirmed |
| AOU-05 | Environment | The SoC monitors supply and temperature, and locks scan mode during operation. | NOT STATED | confirmed |
| AOU-06 | Clock monitor | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. | NOT STATED | confirmed |
| AOU-07 | Reset monitor | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. | NOT STATED | confirmed |
| AOU-08 | Self-test | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. | NOT STATED | confirmed |
| AOU-09 | Start-up test | Software runs the error injection of every mechanism at every power-up, sets the lock, and keeps the stretch limit between 1 and 4000 us. | NOT STATED | confirmed |
| AOU-10 | Alarm | The SoC evaluates both rails of the alarm output and reaches the safe state of the item within the second half of the FTTI. | NOT STATED | confirmed |

These mechanisms are outside the element, but the result counts them. Without them the element has the result FAIL.

| ID | Mechanism to provide | Coverage needed | Detection and reaction (ms) | Assumption of Use |
|---|---|---|---|---|
| SM-12 | SoC clock monitor | 99.00 % | 0.11 | AOU-06 |
| SM-13 | SoC reset monitor | 99.00 % | 0.11 | AOU-07 |
| SM-14 | SoC LBIST and MBIST | 0.00 % | 0 | AOU-08 |

## 3. Alarms and reaction

Collector: u_sfty_mon. Output: o_sfty_alarm[1:0]. Reaction: latches the alarm, stops new commands, releases SCL and SDA

| ID | Mechanism | Alarm | Detection (ms) | Reaction (ms) | Corrected error visible through |
|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | i3c_t_irq_raw parity and CRC bits, response error code | 0.1 | 0.01 | - |
| SM-02 | Bus time-outs | i3c_irq_raw.str_to, response error 0x6 or 0x8 | 25 | 0.01 | - |
| SM-03 | APB code | i3c_sfty_sts.apb, o_sfty_alarm | 0.001 | 0.01 | - |
| SM-04B | Register copy | i3c_sfty_sts.csr, o_sfty_alarm | 0.001 | 0.01 | - |
| SM-05 | Queue ECC with word index | i3c_sfty_sts.ecc, i3c_sfty_cnt.cor | 0.001 | 0.01 | - |
| SM-06 | Lockstep of the controller logic | i3c_sfty_sts.lck, o_sfty_alarm | 0.001 | 0.01 | - |
| SM-07 | Lockstep of the target core | i3c_sfty_sts.tlk, o_sfty_alarm | 0.001 | 0.01 | - |
| SM-08B | Target bus checker, full | i3c_sfty_sts.chk, o_sfty_alarm | 0.5 | 0.01 | - |
| SM-09 | Pad monitor | i3c_sfty_sts.pad, o_sfty_alarm | 0.01 | 0.01 | - |
| SM-10 | Progress watchdog | i3c_sfty_sts.wdg, o_sfty_alarm | 4 | 0.01 | - |
| SM-11 | Alarm collector and safe state | o_sfty_alarm[1:0] | 0.001 | 0.01 | - |
| SM-12 | SoC clock monitor | SoC clock alarm | 0.1 | 0.01 | - |
| SM-13 | SoC reset monitor | SoC reset alarm | 0.1 | 0.01 | - |
| SM-14 | SoC LBIST and MBIST | SoC self-test result | 0 | 0 | - |

## 4. Tests that software runs

| ID | Mechanism | Runs | Longest interval (h) | Error injection | Expected reaction | Return to normal | Guard |
|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | - | - | i3c_sfty_inj.sel = 9, 0xA, 0xB | parity or CRC event in i3c_t_irq_raw, or response error 1 or 2 | the control clears itself after the frame; software clears the event | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-02 | Bus time-outs | - | - | i3c_tm_stall.limit | response error 0x6 and the transfer error interrupt | software writes the normal limit and resets the data queue | needs a software command on a bus that is reserved for the test; a wrong limit ends a transfer with an error, so it is always indicated |
| SM-03 | APB code | - | - | i3c_sfty_inj.sel = 1 | i3c_sfty_sts.apb status and the alarm output | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-04B | Register copy | - | - | i3c_sfty_inj.sel = 2 | i3c_sfty_sts.csr, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-05 | Queue ECC with word index | - | - | i3c_sfty_inj.sel = 3, two, grp | one bit: corrected and counted; two bits: i3c_sfty_sts.ecc | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-06 | Lockstep of the controller logic | - | - | i3c_sfty_inj.sel = 4, grp | i3c_sfty_sts.lck, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-07 | Lockstep of the target core | - | - | i3c_sfty_inj.sel = 5, grp | i3c_sfty_sts.tlk, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-08B | Target bus checker, full | - | - | i3c_sfty_inj.sel = 6, grp | i3c_sfty_sts.chk at the next target message | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-09 | Pad monitor | - | - | i3c_sfty_inj.sel = 7 | i3c_sfty_sts.pad and release of both lines | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-10 | Progress watchdog | - | - | i3c_sfty_inj.sel = 8 | i3c_sfty_sts.wdg within the limit | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |
| SM-11 | Alarm collector and safe state | - | - | each value of i3c_sfty_inj.sel in turn | one status bit and one alarm for each | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) |

For each row with an error injection: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction, return to normal and check that no alarm is left. Treat a missing reaction as a failure of the mechanism.

## 5. Configurations

| Config | Mechanisms | Result | Area | PMHF (FIT) | Note |
|---|---|---|---|---|---|
| CFG-NONE | none | FAIL | 0.00 % | 9.1019 | reference point |
| CFG-RTL | SM-01, SM-02, SM-12, SM-13, SM-14 | FAIL | 0.00 % | 9.0029 | behavior of PARA_ASIL_TARGET = 0 with the SoC monitors, on the size of this build |
| CFG-BL | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | FAIL | 45.79 % | 1.0771 | shows what the lockstep buys |
| CFG-B | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | FAIL | 108.76 % | 0.3525 | PARA_ASIL_TARGET = 1 |
| CFG-D (this manual) | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | PASS | 116.44 % | 0.0916 | PARA_ASIL_TARGET = 2 |

## 6. Failure modes at the boundary

NOT STATED.

## 7. Failure rate assumptions

| Item | Value and source |
|---|---|
| Method | NOT STATED |
| Technology | NOT STATED |
| Mission profile | NOT STATED |
| Junction temperature (C) | NOT STATED |
| Confidence level | NOT STATED |
| Soft error conditions | NOT STATED |
| Package | NOT STATED |
| Scaling to the target conditions | NOT STATED |
| logic_permanent_per_mgate = 2 FIT | placeholder; replace with foundry reliability data (assumed) |
| memory_permanent_per_mbit = 1 FIT | placeholder; replace with memory supplier data (assumed) |
| flop_transient_per_mflop = 500 FIT | placeholder; replace with foundry soft error data (assumed) |
| memory_transient_per_mbit = 700 FIT | placeholder; replace with memory soft error data (assumed) |

The integrator scales the rates when the mission profile, the package or the technology differs.

## 8. Responsibilities

NOT STATED.

Not part of this configuration: SM-08A Target bus checker, SDR.
