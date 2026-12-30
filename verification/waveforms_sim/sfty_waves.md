# Waveforms of the safety tests

Written by `scripts/sftywaves.py` from the simulation dumps of T34 to T39, seed 1, `PARA_ASIL_TARGET` = 2, `PARA_MEM_TYPE` = 0. The script measures the times and the conditions in the dump; a condition that is not met makes it fail. Signal names are those of `tb/i3c_wave.sv`.

| Test | Figure | Window | Measured | Conditions | Result of the run |
|---|---|---|---|---|---|
| T34 | [Queue overflow with its alarm enable: status bit 8, alarm, no release](i3c_sw_t34_overflow.svg) | 13.788 to 14.069 us | APB access to alarm 15.9 ns | status bit 8 is set: yes; release stays 0: yes | PASS test=34 checks ok=82 bad=0 |
| T35 | [Wrong APB address code: status bit 0 and alarm, then clear](i3c_sw_t35_apb_code.svg) | 10.808 to 11.003 us | wrong code to alarm 20.2 ns | only status bit 0 is set: yes; no alarm before the wrong code: yes | PASS test=35 checks ok=348 bad=0 |
| T35 | [One bit of the register copy differs: status bit 1, alarm, release](i3c_sw_t35_reg_copy.svg) | 105.354 to 105.924 us | difference to alarm 59.6 ns | only status bit 1 is set: yes; release is 1 within 10 ns of the alarm (the bus is idle, so the pads were not driven before): yes | PASS test=35 checks ok=348 bad=0 |
| T36 | [One wrong stored bit in the command queue: corrected and counted, no alarm](i3c_sw_t36_corrected.svg) | 76.783 to 80.964 us | wrong stored bit to event 4116.2 ns | no alarm and no status bit 2: yes; one corrected word is counted: yes | PASS test=36 checks ok=276 bad=0 |
| T36 | [Two wrong stored bits: uncorrectable event, alarm, stop](i3c_sw_t36_uncorrected.svg) | 201.388 to 205.568 us | two wrong stored bits to alarm 4115.8 ns | status bit 2 is set: yes; the stop is 1 after the alarm: yes | PASS test=36 checks ok=276 bad=0 |
| T37 | [SDA held at 0 during a write: pad monitor, alarm, lines released](i3c_sw_t37_sda_stuck.svg) | 78.061 to 80.604 us | SDA held at 0 to alarm 2282.5 ns | status bit 6 is set: yes; both output enables are 0 within 10 ns of the release: yes | PASS test=37 checks ok=80 bad=0 |
| T37 | [SCL held at 0: timer 1 of the watchdog passes the limit 4](i3c_sw_t37_watchdog.svg) | 249.508 to 257.193 us | SCL held at 0 to alarm 7605.4 ns with the limit 4 | status bit 7 is set: yes; time between 3.9 and 6.1 time bases of 1024 cycles: yes | PASS test=37 checks ok=80 bad=0 |
| T38 | [Start-up test of the lockstep (sel 4): request, status bit 3, alarm, clear](i3c_sw_t38_injection.svg) | 90.058 to 90.573 us | request to status bit 3 8.3 ns | selected mechanism is 4: yes; status bit 3 and no other is set: yes; the two copies stay equal: the test acts behind the comparison: yes | PASS test=38 checks ok=684 bad=0 |
| T39 | [Traffic with the lowest target clock (200 MHz): no event and no alarm](i3c_sw_t39_no_alarm.svg) | 6.796 to 17.545 us | target core clock 200 MHz; whole test 1207 us | no alarm of both devices in the whole test: yes; no error event of the target in the whole test: yes | PASS test=39 checks ok=261 bad=0 |
