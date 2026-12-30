# Waveform of each testcase

Written by `scripts/testwave.py`. The hashes are the first 16 digits of SHA-256, with LF line ends; the source hash leaves out lines that hold only a comment.

| Test | Source | Source hash | Waveform | Waveform hash | Window | Result of the run |
|---|---|---|---|---|---|---|
| T01 | `tests/t01_daa_sdr.svh` | b995f5a72e18dc5e | [t01_bus.vcd](t01_bus.vcd) | b5a3c5fbe2f01abb | 4.4 to 52.3 us | RESULT PASS test=1 checks ok=20 bad=0 |
| T02 | `tests/t02_ccc.svh` | c2241ef563d3adb5 | [t02_bus.vcd](t02_bus.vcd) | 2a9086c35f4abe35 | 4.5 to 103.2 us | RESULT PASS test=2 checks ok=29 bad=0 |
| T03 | `tests/t03_ibi.svh` | 4cdc42692f735b2f | [t03_bus.vcd](t03_bus.vcd) | 0404ce098680f83e | 4.5 to 82.2 us | RESULT PASS test=3 checks ok=33 bad=0 |
| T04 | `tests/t04_hotjoin.svh` | 825c30ef8b563968 | [t04_bus.vcd](t04_bus.vcd) | 099ecfa897f2d63d | 203.7 to 260.9 us | RESULT PASS test=4 checks ok=14 bad=0 |
| T05 | `tests/t05_i2c.svh` | 18dd6087cf296755 | [t05_bus.vcd](t05_bus.vcd) | cdefcf3a3d9ac220 | 9.8 to 539.3 us | RESULT PASS test=5 checks ok=30 bad=0 |
| T06 | `tests/t06_ddr.svh` | 117c9163da6fd32c | [t06_bus.vcd](t06_bus.vcd) | 39b71bf155a24368 | 4.5 to 66.9 us | RESULT PASS test=6 checks ok=21 bad=0 |
| T07 | `tests/t07_bt.svh` | 760c55580150d85c | [t07_bus.vcd](t07_bus.vcd) | c21f71d6b5df3b2f | 4.5 to 108.2 us | RESULT PASS test=7 checks ok=21 bad=0 |
| T08 | `tests/t08_addr.svh` | dc554c3340d97b23 | [t08_bus.vcd](t08_bus.vcd) | 7270d4fbfce17f35 | 4.6 to 88.7 us | RESULT PASS test=8 checks ok=28 bad=0 |
| T09 | `tests/t09_handoff.svh` | 83c7737c5614be0a | [t09_bus.vcd](t09_bus.vcd) | e82e1754c7455300 | 4.7 to 93.0 us | RESULT PASS test=9 checks ok=33 bad=0 |
| T10 | `tests/t10_errors.svh` | 6046dcf0fb8b8d64 | [t10_bus.vcd](t10_bus.vcd) | 27285f09ebe7c989 | 4.5 to 626.7 us | RESULT PASS test=10 checks ok=40 bad=0 |
| T11 | `tests/t11_patterns.svh` | 7739944f8b457236 | [t11_bus.vcd](t11_bus.vcd) | 27e3d3c936bed739 | 4.5 to 76.6 us | RESULT PASS test=11 checks ok=28 bad=0 |
| T12 | `tests/t12_dma_irq.svh` | a3cb3fa66263d807 | [t12_bus.vcd](t12_bus.vcd) | 4d6022a326e99b34 | 5.4 to 137.7 us | RESULT PASS test=12 checks ok=31 bad=0 |
| T13 | `tests/t13_mixed.svh` | 8847e1b20e6db294 | [t13_bus.vcd](t13_bus.vcd) | 69ed484d5048c876 | 4.5 to 279.4 us | RESULT PASS test=13 checks ok=26 bad=0 |
| T14 | `tests/t14_random.svh` | 685c3d21705f4f37 | [t14_bus.vcd](t14_bus.vcd) | f7f763c1b2a05331 | 7.2 to 1378.7 us (cut at the size limit) | RESULT PASS test=14 checks ok=80 bad=0 |
| T15 | `tests/t15_clocks.svh` | 385deac6144d2636 | [t15_bus.vcd](t15_bus.vcd) | 6d3ce2e5182bce02 | 4.6 to 64.7 us | RESULT PASS test=15 checks ok=19 bad=0 |
| T16 | `tests/t16_silent.svh` | 993c7867bb6f394f | [t16_bus.vcd](t16_bus.vcd) | f78e6a10f0a4a78b | 4.5 to 286.8 us | RESULT PASS test=16 checks ok=10 bad=0 |
| T17 | `tests/t17_target_ext.svh` | 5d9a5a376af882de | [t17_bus.vcd](t17_bus.vcd) | b3e07f6d29c0ea5a | 250.7 to 715.9 us | RESULT PASS test=17 checks ok=24 bad=0 |
| T18 | `tests/t18_limits.svh` | cd2e4c303f1fe94f | [t18_bus.vcd](t18_bus.vcd) | b007a2cc3ca6c78e | 4.5 to 278.9 us | RESULT PASS test=18 checks ok=37 bad=0 |
| T19 | `tests/t19_hdr_errors.svh` | da63e609a008ac0c | [t19_bus.vcd](t19_bus.vcd) | 96234ba5c17d2db8 | 4.5 to 210.3 us | RESULT PASS test=19 checks ok=61 bad=0 |
| T20 | `tests/t20_i2c_10bit.svh` | 6428ec11a3d4d2cc | [t20_bus.vcd](t20_bus.vcd) | 510f04b2b12126a0 | 13.4 to 1527.4 us | RESULT PASS test=20 checks ok=22 bad=0 |
| T21 | `tests/t21_long.svh` | e8af6b99484e4cbf | [t21_bus.vcd](t21_bus.vcd) | 74ad3d5d5947fb08 | 4.5 to 455.1 us (cut at the size limit) | RESULT PASS test=21 checks ok=25 bad=0 |
| T22 | `tests/t22_pad_order.svh` | 268b8f7a8e38cc03 | [t22_bus.vcd](t22_bus.vcd) | 1c4a105451674f04 | 4.5 to 103.3 us | RESULT PASS test=22 checks ok=27 bad=0 |
| T23 | `tests/t23_ddr_end.svh` | 908065f92b806121 | [t23_bus.vcd](t23_bus.vcd) | 5d6efe01d5ce0ab6 | 4.5 to 171.1 us | RESULT PASS test=23 checks ok=53 bad=0 |
| T24 | `tests/t24_ibi_segment.svh` | df27e729de26de13 | [t24_bus.vcd](t24_bus.vcd) | c938dd387e013ef4 | 4.5 to 483.2 us | RESULT PASS test=24 checks ok=49 bad=0 |
| T25 | `tests/t25_ref_sdr.svh` | 3163d1db5d0e69cc | [t25_bus.vcd](t25_bus.vcd) | 0005ca530e970f2f | 4.2 to 541.1 us (cut at the size limit) | RESULT PASS test=25 checks ok=136 bad=0 |
| T26 | `tests/t26_ref_req.svh` | 4349eb2ba06119a2 | [t26_bus.vcd](t26_bus.vcd) | 08e317b63535bf8d | 4.2 to 319.7 us | RESULT PASS test=26 checks ok=37 bad=0 |
| T27 | `tests/t27_ref_hdr.svh` | 9f8925db95a1386c | [t27_bus.vcd](t27_bus.vcd) | ecdd7fa54b16d679 | 4.2 to 527.5 us (cut at the size limit) | RESULT PASS test=27 checks ok=252 bad=0 |
| T28 | `tests/t28_ref_tgt_sdr.svh` | d3f7a2642076ffaf | [t28_bus.vcd](t28_bus.vcd) | d06c279c47ecc8f1 | 19.0 to 968.0 us | RESULT PASS test=28 checks ok=123 bad=0 |
| T29 | `tests/t29_ref_tgt_hdr.svh` | e1d56527f2d91b01 | [t29_bus.vcd](t29_bus.vcd) | 6dc14b7e13c9c5f0 | 18.8 to 912.7 us (cut at the size limit) | RESULT PASS test=29 checks ok=181 bad=0 |
| T30 | `tests/t30_ref_tgt_req.svh` | c055e76e609fa854 | [t30_bus.vcd](t30_bus.vcd) | 6805e46c340ae824 | 198.5 to 325.2 us | RESULT PASS test=30 checks ok=29 bad=0 |
| T31 | `tests/t31_ref_handoff.svh` | d454e3cd809194bc | [t31_bus.vcd](t31_bus.vcd) | b58aee882628c7b5 | 4.4 to 112.7 us | RESULT PASS test=31 checks ok=22 bad=0 |
| T32 | `tests/t32_ref_filter.svh` | e0be78f935c0927c | [t32_bus.vcd](t32_bus.vcd) | ac6d196fe6afb2c2 | 18.8 to 105.5 us | RESULT PASS test=32 checks ok=15 bad=0 |
| T33 | `tests/t33_ref_host.svh` | 7ad23993620135c9 | [t33_bus.vcd](t33_bus.vcd) | 7b340cc914fa9536 | 363.1 to 865.7 us (cut at the size limit) | RESULT PASS test=33 checks ok=163 bad=0 |
| T34 | `tests/t34_sfty_events.svh` | 6457ae20ecea348b | [t34_bus.vcd](t34_bus.vcd) | 030964af21fec3cb | 18.9 to 137.5 us | RESULT PASS test=34 checks ok=82 bad=0 |
| T35 | `tests/t35_apb_code.svh` | 613492b95916592b | [t35_bus.vcd](t35_bus.vcd) | 7d54bbee48957279 | 0.0 to 105.9 us | RESULT PASS test=35 checks ok=348 bad=0 |
| T36 | `tests/t36_queue_code.svh` | 445db4b0acc6ead8 | [t36_bus.vcd](t36_bus.vcd) | 8d13eb280d26a6f0 | 4.6 to 1350.5 us (cut at the size limit) | RESULT PASS test=36 checks ok=276 bad=0 |
| T37 | `tests/t37_pad_wdg.svh` | d1800a5871007d8a | [t37_bus.vcd](t37_bus.vcd) | eeba7593aa020b34 | 4.9 to 417.5 us | RESULT PASS test=37 checks ok=80 bad=0 |
| T38 | `tests/t38_inject.svh` | 08ac1c08614f6f96 | [t38_bus.vcd](t38_bus.vcd) | 99861b3136c3c27a | 4.6 to 1608.5 us | RESULT PASS test=38 checks ok=684 bad=0 |
| T39 | `tests/t39_tgt_clocks.svh` | f43e3a248ec7d694 | [t39_bus.vcd](t39_bus.vcd) | 28b112e74e8c45a2 | 4.9 to 666.3 us (cut at the size limit) | RESULT PASS test=39 checks ok=261 bad=0 |
| T42 | `tests/t42_ref_tables.svh` | c6ebeca92bf35724 | [t42_bus.vcd](t42_bus.vcd) | e93c606b855c85b1 | 8.6 to 878.6 us (cut at the size limit) | RESULT PASS test=42 checks ok=646 bad=0 |
| T43 | `tests/t43_ref_identity.svh` | 312e3d5754136727 | [t43_bus.vcd](t43_bus.vcd) | 360ffd75e6ec6549 | 19.0 to 1425.6 us (cut at the size limit) | RESULT PASS test=43 checks ok=753 bad=0 |
| T44 | `tests/t44_hdr_chain.svh` | 36798cb09794b65d | [t44_bus.vcd](t44_bus.vcd) | b4e9068913cd993a | 4.2 to 635.2 us (cut at the size limit) | RESULT PASS test=44 checks ok=759 bad=0 |
| T45 | `tests/t45_tgt_off_on.svh` | 9c2a71e57fd6d980 | [t45_bus.vcd](t45_bus.vcd) | bceb7c52e7dd73e7 | 19.0 to 365.4 us | RESULT PASS test=45 checks ok=49 bad=0 |
