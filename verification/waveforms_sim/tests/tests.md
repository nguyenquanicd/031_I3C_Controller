# Waveform of each testcase

Written by `scripts/testwave.py`. The hashes are the first 16 digits of SHA-256, with LF line ends.

| Test | Source | Source hash | Waveform | Waveform hash | Window | Result of the run |
|---|---|---|---|---|---|---|
| T01 | `tests/t01_daa_sdr.svh` | 08a7f9d228819727 | [t01_bus.vcd](t01_bus.vcd) | b694eab6a3b99371 | 4.4 to 52.3 us | RESULT PASS test=1 checks ok=20 bad=0 |
| T02 | `tests/t02_ccc.svh` | 950081bbf00c812c | [t02_bus.vcd](t02_bus.vcd) | 7f6152c1d5dbde4d | 4.5 to 103.0 us | RESULT PASS test=2 checks ok=29 bad=0 |
| T03 | `tests/t03_ibi.svh` | 8e03435b3ef13bd5 | [t03_bus.vcd](t03_bus.vcd) | 80f0f9d62e9f31bc | 4.5 to 82.2 us | RESULT PASS test=3 checks ok=33 bad=0 |
| T04 | `tests/t04_hotjoin.svh` | 736ee562a574618c | [t04_bus.vcd](t04_bus.vcd) | 5690d71ea1a02c00 | 203.7 to 260.9 us | RESULT PASS test=4 checks ok=14 bad=0 |
| T05 | `tests/t05_i2c.svh` | 5d0cc3c72fdb2921 | [t05_bus.vcd](t05_bus.vcd) | cdefcf3a3d9ac220 | 9.8 to 539.3 us | RESULT PASS test=5 checks ok=30 bad=0 |
| T06 | `tests/t06_ddr.svh` | 50167a9477e0aecb | [t06_bus.vcd](t06_bus.vcd) | 61691318c8809027 | 4.5 to 66.9 us | RESULT PASS test=6 checks ok=21 bad=0 |
| T07 | `tests/t07_bt.svh` | 3d709263f15520e0 | [t07_bus.vcd](t07_bus.vcd) | 3af63d73c4253e2b | 4.5 to 108.2 us | RESULT PASS test=7 checks ok=21 bad=0 |
| T08 | `tests/t08_addr.svh` | 1b2d4015868d01f9 | [t08_bus.vcd](t08_bus.vcd) | 0b2776a2fbbaf48f | 4.6 to 88.6 us | RESULT PASS test=8 checks ok=28 bad=0 |
| T09 | `tests/t09_handoff.svh` | 62e96707734126e6 | [t09_bus.vcd](t09_bus.vcd) | ddded8e4300daa0e | 4.7 to 93.0 us | RESULT PASS test=9 checks ok=33 bad=0 |
| T10 | `tests/t10_errors.svh` | 3aa9851a5e2b8ece | [t10_bus.vcd](t10_bus.vcd) | 931359ec1aeba3d8 | 4.5 to 626.7 us | RESULT PASS test=10 checks ok=40 bad=0 |
| T11 | `tests/t11_patterns.svh` | 921a1c2ffb269a2a | [t11_bus.vcd](t11_bus.vcd) | f780002d03d5ea13 | 4.5 to 77.5 us | RESULT PASS test=11 checks ok=27 bad=0 |
| T12 | `tests/t12_dma_irq.svh` | d2d5ac95f57419ae | [t12_bus.vcd](t12_bus.vcd) | 2918b7d2fe6738a6 | 5.4 to 137.7 us | RESULT PASS test=12 checks ok=31 bad=0 |
| T13 | `tests/t13_mixed.svh` | 0f74f72c83913b8a | [t13_bus.vcd](t13_bus.vcd) | 3b9eb3565faac1f5 | 4.5 to 279.4 us | RESULT PASS test=13 checks ok=26 bad=0 |
| T14 | `tests/t14_random.svh` | c78e90c272a28dd8 | [t14_bus.vcd](t14_bus.vcd) | 7991c1784423980e | 7.2 to 1378.7 us (cut at the size limit) | RESULT PASS test=14 checks ok=80 bad=0 |
| T15 | `tests/t15_clocks.svh` | 8cb42783aaa8eeae | [t15_bus.vcd](t15_bus.vcd) | 01a03261fda07044 | 4.6 to 64.7 us | RESULT PASS test=15 checks ok=19 bad=0 |
| T16 | `tests/t16_silent.svh` | 9d73380a8c1c1f78 | [t16_bus.vcd](t16_bus.vcd) | b248e1e4cfc758ce | 4.5 to 286.8 us | RESULT PASS test=16 checks ok=10 bad=0 |
| T17 | `tests/t17_target_ext.svh` | 5c0b57d17aec95dc | [t17_bus.vcd](t17_bus.vcd) | b3e07f6d29c0ea5a | 250.7 to 715.9 us | RESULT PASS test=17 checks ok=24 bad=0 |
| T18 | `tests/t18_limits.svh` | e51f1fc1755d8390 | [t18_bus.vcd](t18_bus.vcd) | f2ea28ec70a13185 | 4.5 to 278.9 us | RESULT PASS test=18 checks ok=37 bad=0 |
| T19 | `tests/t19_hdr_errors.svh` | 4744dafbffcfa032 | [t19_bus.vcd](t19_bus.vcd) | c8facb2e7e5af28e | 4.5 to 210.3 us | RESULT PASS test=19 checks ok=61 bad=0 |
| T20 | `tests/t20_i2c_10bit.svh` | 08de6c02a162269d | [t20_bus.vcd](t20_bus.vcd) | 510f04b2b12126a0 | 13.4 to 1527.4 us | RESULT PASS test=20 checks ok=22 bad=0 |
| T21 | `tests/t21_long.svh` | 96a0ee5e6c84b664 | [t21_bus.vcd](t21_bus.vcd) | 67e1c2e95142f4f9 | 4.5 to 455.1 us (cut at the size limit) | RESULT PASS test=21 checks ok=25 bad=0 |
| T22 | `tests/t22_pad_order.svh` | 54c7ddcc9a17a831 | [t22_bus.vcd](t22_bus.vcd) | d820caa7f1668da0 | 4.5 to 103.1 us | RESULT PASS test=22 checks ok=27 bad=0 |
| T23 | `tests/t23_ddr_end.svh` | 1b7fb185fcf67282 | [t23_bus.vcd](t23_bus.vcd) | 831cc4bcdd3b8309 | 4.5 to 171.1 us | RESULT PASS test=23 checks ok=53 bad=0 |
| T24 | `tests/t24_ibi_segment.svh` | 41835e6d4f9873c9 | [t24_bus.vcd](t24_bus.vcd) | fe158b79da980a8f | 4.5 to 483.2 us | RESULT PASS test=24 checks ok=49 bad=0 |
