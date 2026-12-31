| Test | File | Fault | Check expected to detect it | Baseline | Fault run | First message of the fault run |
|---|---|---|---|---|---|---|
| T01 | `m_i3c_ctrl_cmd.sv` | even parity in place of odd parity of write data | write frame, target message | PASS | DETECTED | `FAIL T01 DAA frame start @18652600 bus: S fc.0 07.1 S fd.1 P` |
| T02 | `m_i3c_tgt_ccc.sv` | SETMWL accepted but not stored | register t_max | PASS | DETECTED | `FAIL T02 target write limit @43692600 got 00000100 expected 00000080` |
| T03 | `m_i3c_tgt_sdr.sv` | interrupt without its mandatory byte | IBI frame or IBI queue | PASS | DETECTED | `FAIL T03 IBI status: accepted, address, 3 bytes @41482600 got 00006301 expected 00006303` |
| T04 | `m_i3c_tgt_ccc.sv` | device does not take part in ENTDAA | assignment after the Hot-Join | PASS | DETECTED | `FAIL T04 dynamic address @230652600 got 00000000 expected 000000b1` |
| T05 | `m_i3c_ctrl_bit.sv` | SCL high time counted while SCL is stretched | I2C high time or stretched transfer | PASS | DETECTED | `ASSERT tb_i3c_top.ci I2C20 SCL is released while a target stretches @298544478` |
| T06 | `m_i3c_ctrl_hdr.sv` | wrong start value of CRC-5 | HDR-DDR transfer result | PASS | DETECTED | `FAIL T06 DDR write message @45912600 got a4000008 expected 84000008` |
| T07 | `m_i3c_ctrl_hdr.sv` | last HDR-BT block one byte short | HDR-BT read data | PASS | DETECTED | `FAIL T07 BT read done event @269222600` |
| T08 | `m_i3c_tgt_sdr.sv` | group address never matches | group write | PASS | DETECTED | `FAIL T08 group write @74182600 resp 54000000 exp err 0 tid 4 len 1` |
| T09 | `m_i3c_ctrl_bit.sv` | new controller drops the role without bus_en | B is the active controller | PASS | DETECTED | `FAIL T09 B is the active controller @162982600` |
| T10 | `m_i3c_ctrl_cmd.sv` | software abort has no effect on the frame | abort 0x8 | PASS | DETECTED | `FAIL T10 abort response @691187600 resp 060000c8 exp err 8 tid 6 len -1` |
| T11 | `m_i3c_tgt_ccc.sv` | every RSTACT arms the peripheral reset | whole target reset only, no reset event | PASS | DETECTED | `FAIL T11 whole target reset event only @59247600 got 00000001 expected 00000002` |
| T12 | `m_i3c_host.sv` | threshold twice too high | DMA request | PASS | DETECTED | `FAIL T12 watchdog: an expected event did not come` |
| T13 | `m_i3c_pad.sv` | spike filter never switched off | filter off after the first header | PASS | DETECTED | `FAIL T13 SETUP target 0 address @18737600 got 00000000 expected 000000b1` |
| T14 | `m_i3c_ctrl_cmd.sv` | last, partly filled word of a read is not stored | read data of random length | PASS | DETECTED | `FAIL T14 read data @518614600 3 of 3 bytes wrong` |
| T15 | `m_i3c_tgt_core.sv` | full crossing FIFO looks empty | no lost byte with a stopped core clock | PASS | DETECTED | `FAIL T15 entry after the clock is back @94262600 got 00000000 expected 80000003` |
| T16 | `m_i3c_ctrl_bit.sv` | silent new controller is not reported | ho_ce3 | PASS | DETECTED | `FAIL T16 role returned event @1043107600` |
| T17 | `m_i3c_tgt_sdr.sv` | static address never answered in I2C use | static address acknowledged | PASS | DETECTED | `FAIL T17 static address acknowledged @272218500` |
| T18 | `m_i3c_ctrl_cmd.sv` | version 1.0 setting does not refuse new commands | HDR-DDR refused in version 1.0 | PASS | DETECTED | `FAIL T18 HDR-DDR refused in version 1.0 @767787600 resp 00000000 exp err a tid 7 len 0` |
| T19 | `m_i3c_ctrl_hdr.sv` | checksum error of a read is ignored | DDR read, wrong checksum bit | PASS | DETECTED | `FAIL T19 error raises o_int_hci @165392600` |
| T20 | `m_i3c_ctrl_bit.sv` | Standard-mode uses the SCL low time of Fast-mode | Sm low time and period | PASS | DETECTED | `FAIL T20 Sm low time at least 4.7 us @34271326 1551 ns` |
| T21 | `m_i3c_ctrl_cmd.sv` | length counter with 12 bits | 4096 byte write | PASS | DETECTED | `FAIL T21 4096 byte write @3290227600 resp 62001000 exp err 0 tid 2 len 4096` |
| T22 | `m_i3c_tgt_sdr.sv` | enable does not wait for a value that is still 1 | assertion I3C24 | PASS | DETECTED | `ASSERT tb_i3c_top.cb.ord[1] I3C24 SDA value changed 0.70 ns after the enable rose (REQ-IF-004) @41821126` |
| T23 | `m_i3c_tgt_hdr.sv` | second byte of the last good DDR word dropped | entry and data after a framing error | PASS | DETECTED | `FAIL T23 framing error after 4 bytes: entry @44287600 got 94000003 expected 94000004` |
| T24 | `m_i3c_ctrl_cmd.sv` | one status word for each data word | length of the segments | PASS | DETECTED | `FAIL T24 one segment is below the threshold of 2 @58587600 0000000d` |
| T25 | `m_i3c_ctrl_cmd.sv` | inverted address in ENTDAA | address seen by the target model | PASS | DETECTED | `FAIL T25 rt1 (lower identity) has the first address @56822600 1 4e` |
| T28 | `m_i3c_tgt_ccc.sv` | parity of the assigned address is not checked | wrong parity refused | PASS | DETECTED | `FAIL T28 wrong parity is refused, then both assigned @70327600 2 rounds, 2 addresses` |
| T29 | `m_i3c_tgt_hdr.sv` | CRC-32 selection of the header ignored | HDR-BT with CRC-32 against the controller model | PASS | DETECTED | `FAIL T29 BT write of 2 @815511600 status 3` |
| T30 | `m_i3c_tgt_sdr.sv` | lost arbitration is not noticed | two requests at once | PASS | DETECTED | `FAIL T30 first of two requests @294412600 61 1 bytes: 43` |
| T31 | `m_i3c_tgt_ccc.sv` | wrong parity in the GETACCCR answer | answer seen by the controller model | PASS | DETECTED | `FAIL T31 GETACCCR answer of A @79917600 0 11` |
| T26 | `m_i3c_ctrl_cmd.sv` | acknowledge of a request released only after the hold time (BUG-025) | no contention on SDA | PASS | DETECTED | `FAIL T26 PAD no contention (REQ-IF-003) @321207600 1` |
| T27 | `m_i3c_ctrl_bit.sv` | SCL pulse between the repeated START and the STOP of the reset pattern (BUG-026) | reset seen by both models | PASS | DETECTED | `FAIL T27 both models reset their peripheral @1384137600 0 -1 0 -1` |
| T32 | `m_i3c_tgt_sdr.sv` | filter bypassed one bit after the first acknowledge (BUG-027) | ENTDAA in the first frame | PASS | DETECTED | `FAIL T32 ENTDAA in the first frame @29487600 0` |
| T33 | `m_i3c_host.sv` | an HCI status bit does not reach the interrupt output | assertion H9 and the causes of register 1020 | PASS | DETECTED | `ASSERT tb_i3c_top.d[0].hm H9 o_int_hci is 1 while an enabled cause is 1 @212168766` |
| T33b | `m_i3c_tgt_ccc.sv` | every target address answers GETPID with the identity of address 0 | GETPID of address 1 | PASS | DETECTED | `FAIL T33 GETPID of address 1 @2178352600 6 bytes: 04 b2 12 34 56 78` |
| T33c | `m_i3c_host.sv` | a DMA request falls with the queue level, before its acknowledge | assertion H15 | PASS | DETECTED | `ASSERT tb_i3c_top.d[0].hm.unnamedblk11 H15 a request is held until its acknowledge @254382510` |
| T11b | `m_i3c_ctrl_bit.sv` | the same fault as T27 | SCL falls once | PASS | DETECTED | `FAIL T11 SCL falls once, before the pattern @50222600 got 00000002 expected 00000001` |
| T07b | `m_i3c_tgt_sdr.sv` | first-bit mark survives the release of SDA | assertion X8 | PASS | DETECTED | `ASSERT tb_i3c_top.d[1].cx X8 wait gate closed before the SCL falling edge @74582882` |
| T10b | `m_i3c_ctrl_bit.sv` | recovery pulse does not make a START | START in the high phase that reads the 1 | PASS | DETECTED | `FAIL T10 START in the high phase that reads the 1 @616677600 5 bits` |
| T24c | `m_i3c_ctrl_cmd.sv` | queue reset keeps the count of the open segment | length after a queue reset | PASS | DETECTED | `FAIL T24 queue reset: only the later bytes are counted @267607600 48` |
| T24d | `m_i3c_ctrl_cmd.sv` | lost byte judged when the bit ends | bytes after a time-out | PASS | DETECTED | `FAIL T24 time-out: no stored byte is lost or repeated @399327600 40 bytes, 4 wrong` |
| T24b | `m_i3c_ctrl_cmd.sv` | I2C transfer accepted without i2c_dev | refusal 0xA | PASS | DETECTED | `FAIL T24 I2C command without i2c_dev refused @477692600 resp 01000002 exp err a tid 1 len 0` |
| T34 | `m_i3c_host.sv` | queue overflow is not recorded | status after one word more | PASS | DETECTED | `FAIL T34 command queue: one word more @2467600 got 00000000 expected 00000100` |
| T35 | `m_i3c_sfty_mon.sv` | the code of the write data is not checked | write data or code, each bit | PASS | DETECTED | `FAIL T35 write data or code, bit 0 @19727604 alarm 01 status 00000000 data 05820903/05820903 alarm after the c` |
| T35b | `m_i3c_sfty_dcls.sv` | a difference of the register copy is ignored | difference of one bit in the register copy | PASS | DETECTED | `FAIL T35 difference of one bit in the register copy is found @107746996 2000 ns` |
| T36 | `m_i3c_fifo.sv` | bit 0 of the index is not part of the check | queue code of every word | PASS | DETECTED | `ASSERT tb_i3c_top.d[0].sf S4 no error event without its cause @75407778` |
| T37 | `m_i3c_sfty_mon.sv` | the pad monitor does not look at SDA | SDA stuck | PASS | DETECTED | `FAIL T37 SDA stuck at 0 is found @87261170 9000 ns` |
| T37b | `m_i3c_sfty_mon.sv` | the locked settings are not loaded back into the registers | enables after a write | PASS | DETECTED | `ASSERT tb_i3c_top.d[0].hm.rd_reg H2 a writable field reads its written value @417187500` |
| T38 | `m_i3c_sfty_mon.sv` | a request is accepted with any key | wrong key is refused | PASS | DETECTED | `ASSERT tb_i3c_top.d[0].sf S4 no error event without its cause @38047914` |
| T39 | `m_i3c_sfty_tgt.sv` | the bus checker uses the wrong parity | no error event without its cause | PASS | DETECTED | `ASSERT tb_i3c_top.d[1].sf S4 no error event without its cause @18702500` |
| T40 | `m_i3c_ctrl_cmd.sv` | even parity in place of odd parity of write data | data and status seen by the NXP target | PASS | DETECTED | `FAIL T40 NXP target has the address @19642600 00` |
| T41 | `m_i3c_tgt_sdr.sv` | interrupt without its mandatory byte | interrupt payload seen by the CHIPS Alliance controller | PASS | DETECTED | `FAIL T41 interrupt payload @602212500 got 00ffff7f expected 00bbaa5c` |
| T42 | `m_i3c_host.sv` | rows 8 to 15 of the result table are written to rows 0 to 7 | all rows of both tables | PASS | DETECTED | `FAIL T42 round 0: all rows of both tables @69922600 0 2 2 2 2 wrong, last DA 15 00000000/13` |
| T43 | `m_i3c_tgt_ccc.sv` | the top bit of a read limit from the bus is lost | limits by direct codes | PASS | DETECTED | `FAIL T43 round 0 limits by direct codes @202477600 got 3919c9b9 expected b919c9b9` |
| T44 | `m_i3c_ctrl_hdr.sv` | exit pattern in place of the restart pattern | one exit for each chain | PASS | DETECTED | `FAIL T44 chain 0 message 1 in model 1 @74877600 kind 11/2 code 0000000000000003/000000310000006c stat 0/0 len ` |
| T45 | `m_i3c_tgt_core.sv` | the clear of the SCL side does not wait for an SCL edge (BUG-036) | old state after a disable on a quiet bus | PASS | DETECTED | `FAIL T45 quiet bus: spike filter on before the first header @293172600` |
| T45b | `m_i3c_pad.sv` | an old filter bypass is still active after the switch-on (BUG-036) | spike filter on before the first header | PASS | DETECTED | `FAIL T45 quiet bus: spike filter on before the first header @293172600` |
