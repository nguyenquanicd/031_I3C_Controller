# VLSIT_I3C Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.3 / 2026-12-29 |
| Target | ASIL D |
| Source specification | VLSIT_I3C_CONTROLLER_HDS v0.6 and the RTL of 031_I3C_Controller |
| Development | Safety Element out of Context |
| Selected configuration | CFG-D ASIL D set |
| Result | PASS (estimate), score 98.6 |
| Credited mechanisms at integration | SM-12, SM-13, SM-14 |
| Evidence level | ESTIMATE |
| Diagrams | vlsit_i3c_safety.drawio |
| FMEDA workbook | vlsit_i3c_fmeda.xlsx |
| Safety manual | vlsit_i3c_safety_manual.md |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả là ước tính (ESTIMATE), không phải chứng nhận.** FIT là giá trị giữ chỗ, kích thước ước tính từ RTL, độ phủ lấy theo mức điển hình. Chiến dịch tiêm lỗi đã chạy, nhưng số đo chưa được đưa vào FMEDA.

- Các cơ chế SM-03 đến SM-11 đã có trong RTL (`PARA_ASIL_TARGET` = 2).
- Bộ ASIL D (`CFG-D`) đạt ở 6/6 cấu hình hàng đợi (flop hoặc RAM; độ sâu nhỏ nhất, mặc định, lớn nhất). SPFM thấp nhất 99.14 %.
- Khi tắt các cơ chế (`CFG-RTL`), IP không đạt ASIL B và không đạt ASIL D.
- Kết quả có tính ba cơ chế do SoC thực hiện: giám sát clock (SM-12), giám sát reset (SM-13), LBIST/MBIST (SM-14). Xem AOU-06, AOU-07, AOU-08.
- Rủi ro còn lại: dữ liệu SDR đọc về và I2C cần phần mềm bảo vệ đầu cuối; ở bộ B, vai trò target gần như chưa có cơ chế cho địa chỉ, cài đặt, trả lời lệnh CCC, và cho từ, độ dài, trạng thái của bản tin (OI-08): `u_tgt_ccc` chỉ được kiểm soát 9 %, `u_tgt_core` 19,8 %. Sản phẩm dùng vai trò target cần `PARA_ASIL_TARGET` = 2; vai trò target cần clock lõi chạy đủ nhanh để SM-08 và SM-09 lấy mẫu bus.

## 1. Scope and element description

The element is `m_i3c_top` with both roles, all HDR modes, handoff and Hot-Join built in. It is analysed as a Safety Element out of Context. The size of each block comes from a scan of the RTL text with the synthesis branch selected and `PARA_ASIL_TARGET` = 2.

The queues can be built from flops or RAM, with a depth parameter. This model uses the default build (flops, depth 16 and 64). Section FMEDA lists the result for the other builds. The storage of the target messages and the crossing FIFOs are always flops.

This analysis describes the RTL below `m_i3c_top` (97 files, inventory `m_i3c_top_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-D is the design as built.

| Top parameter | Value |
|---|---|
| PARA_MAX_VER | 2 |
| PARA_EN_CTRL | 1 |
| PARA_EN_TGT | 1 |
| PARA_EN_HANDOFF | 1 |
| PARA_EN_HOT_JOIN | 1 |
| PARA_EN_HDR_DDR | 1 |
| PARA_EN_HDR_BT | 1 |
| PARA_GRP_NUM | 2 |
| PARA_VTGT_NUM | 2 |
| PARA_DEV_NUM | 16 |
| PARA_CMD_DEPTH | 16 |
| PARA_RESP_DEPTH | 16 |
| PARA_IBI_DEPTH | 16 |
| PARA_TX_DEPTH | 64 |
| PARA_RX_DEPTH | 64 |
| PARA_TGT_TX_DEPTH | 64 |
| PARA_TGT_RX_DEPTH | 64 |
| PARA_MEM_TYPE | 0 |
| PARA_ASIL_TARGET | 2 |
| LPARA_VERSION | 65537 |
| LPARA_ECC | 1 |
| LPARA_CHK | 1 |
| LPARA_FULL | 1 |
| LPARA_VER_W | 32 |
| LPARA_CDC_ON | 1 |
| LPARA_GRP_ALL | 4 |
| LPARA_GRP_CNT | 4 |
| LPARA_CAP_VTGT | 2 |
| LPARA_CAP_GRP | 2 |
| LPARA_CAP_HJ | 1 |
| LPARA_CAP_CDDR | 1 |
| LPARA_CAP_MODE | 3 |
| LPARA_HCI_VER | 288 |
| LPARA_TBL_SIZE | 16 |
| LPARA_OFS_DAT | 1024 |
| LPARA_OFS_DCT | 1280 |
| LPARA_OFS_PIO | 256 |
| LPARA_OFS_EXT | 2048 |
| LPARA_CTL_CMDS | 88 |
| LPARA_SIZE_TX | 5 |
| LPARA_SIZE_RX | 5 |
| LPARA_SIZE_IBI | 16 |
| LPARA_SIZE_CMD | 16 |
| LPARA_ALT_EN | 0 |
| LPARA_ALT_SIZE | 0 |
| LPARA_SIZE_MSG | 8 |
| LPARA_SIZE_TTX | 5 |
| LPARA_SIZE_TRX | 5 |
| LPARA_LEN_T_EXT | 64 |
| LPARA_ID_T_EXT | 192 |
| LPARA_LEN_ID | 4 |
| LPARA_ID_ID | 1 |
| LPARA_LEN_MODE | 2 |
| LPARA_ID_MODE | 2 |
| LPARA_LEN_DBG | 5 |
| LPARA_ID_DBG | 12 |
| LPARA_LEN_SC | 14 |
| LPARA_ID_SC | 18 |
| LPARA_LEN_END | 1 |
| LPARA_IP_TYPE | 31 |
| LPARA_BCR_FIX | 3 |

| Block | Name | Parent | Function | Gates | Flops | Memory bits | Safety related |
|---|---|---|---|---|---|---|---|
| SOC | SoC (APB, DMA, fault manager) | - | software access, DMA, interrupts, fault reaction | - | - | - | external |
| BUS | I3C / I2C bus | - | SCL and SDA with the other devices | - | - | - | external |
| TOP | m_i3c_top | - | structural top, instances only | - | - | - | yes |
| HOSTP | u_host | TOP | queues, register events, interrupts, DMA, device tables | - | - | - | yes |
| CSR | u_csr | TOP | APB slave, APB to core crossing, all registers and the read multiplexer | 55237 | 1684 | 0 | yes |
| CCMD | u_ctrl_cmd | TOP | controller command engine, IBI server, responses | 12149 | 617 | 0 | yes |
| CBIT | u_ctrl_bit | TOP | controller bit engine, bus timing, role state machine | 4531 | 178 | 0 | yes |
| CHDR | u_ctrl_hdr | TOP | controller HDR-DDR and HDR-BT engine with checksum | 6262 | 235 | 0 | yes |
| TSDR | u_tgt_sdr | TOP | target frame engine in the SCL domain, address match, SDA drive | 3088 | 122 | 0 | yes |
| TCCC | u_tgt_ccc | TOP | target command codes and dynamic addresses in the SCL domain | 4864 | 209 | 0 | yes |
| TCORE | u_tgt_core | TOP | target messages, requests, timers in the core domain | 9603 | 703 | 0 | yes |
| TCDC | u_tgt_cdc | TOP | crossing between the SCL domain and the core clock: byte FIFOs, events, levels | 1648 | 138 | 0 | yes |
| THDR | u_tgt_hdr | TOP | target HDR-DDR and HDR-BT engine in the SCL domain | 5387 | 233 | 0 | yes |
| PAD | u_pad | TOP | pin synchronizers, SCL and SDA clock select, output stage | 516 | 37 | 0 | yes |
| HOST | u_host own logic | HOSTP | port decoder, thresholds, DMA, interrupts, device tables, HDR-BT start | 24061 | 1490 | 0 | yes |
| P_CMD | u_i3c_fifo_cmd | HOSTP | queue of command words | - | - | - | yes |
| Q_CMD | fifo_cmd control | P_CMD | pointers, level, flags and two-word prefetch: command words | 2758 | 160 | 0 | yes |
| M_CMD | u_i3c_mem (cmd) | P_CMD | storage: command words | 7384 | 1224 | 0 | yes |
| P_RESP | u_i3c_fifo_resp | HOSTP | queue of response words | - | - | - | yes |
| Q_RESP | fifo_resp control | P_RESP | pointers, level, flags and two-word prefetch: response words | 1753 | 95 | 0 | yes |
| M_RESP | u_i3c_mem (resp) | P_RESP | storage: response words | 4018 | 663 | 0 | yes |
| P_IBI | u_i3c_fifo_ibi | HOSTP | queue of in-band interrupt status and data | - | - | - | yes |
| Q_IBI | fifo_ibi control | P_IBI | pointers, level, flags and two-word prefetch: in-band interrupt status and data | 2028 | 113 | 0 | yes |
| M_IBI | u_i3c_mem (ibi) | P_IBI | storage: in-band interrupt status and data | 4120 | 680 | 0 | yes |
| P_TX | u_i3c_fifo_tx | HOSTP | queue of controller transmit data | - | - | - | yes |
| Q_TX | fifo_tx control | P_TX | pointers, level, flags and two-word prefetch: controller transmit data | 1930 | 103 | 0 | yes |
| M_TX | u_i3c_mem (tx) | P_TX | storage: controller transmit data | 15410 | 2535 | 0 | yes |
| P_RX | u_i3c_fifo_rx | HOSTP | queue of controller receive data | - | - | - | yes |
| Q_RX | fifo_rx control | P_RX | pointers, level, flags and two-word prefetch: controller receive data | 1930 | 103 | 0 | yes |
| M_RX | u_i3c_mem (rx) | P_RX | storage: controller receive data | 15410 | 2535 | 0 | yes |
| P_TTX | u_i3c_fifo_tgt_tx | HOSTP | queue of target transmit data | - | - | - | yes |
| Q_TTX | fifo_tgt_tx control | P_TTX | pointers, level, flags and two-word prefetch: target transmit data | 1930 | 103 | 0 | yes |
| M_TTX | u_i3c_mem (tgt_tx) | P_TTX | storage: target transmit data | 15410 | 2535 | 0 | yes |
| P_TRX | u_i3c_fifo_tgt_rx | HOSTP | queue of target receive data | - | - | - | yes |
| Q_TRX | fifo_tgt_rx control | P_TRX | pointers, level, flags and two-word prefetch: target receive data | 1930 | 103 | 0 | yes |
| M_TRX | u_i3c_mem (tgt_rx) | P_TRX | storage: target receive data | 15410 | 2535 | 0 | yes |
| P_MSG | u_i3c_fifo_tgt_msg | HOSTP | queue of target message entries | - | - | - | yes |
| Q_MSG | fifo_tgt_msg control | P_MSG | pointers, level, flags and two-word prefetch: target message entries | 2670 | 156 | 0 | yes |
| M_MSG | u_i3c_mem (tgt_msg) | P_MSG | storage: target message entries | 3928 | 648 | 0 | yes |
| S_APB | u_sfty_mon code units | TOP | make and check the code of the APB channel | 4457 | 0 | 0 | yes |
| S_ECC | queue encoders, decoders | HOSTP | encode, check and correct the queue words | 31366 | 0 | 0 | yes |
| S_CSR | u_csr_copy | TOP | second register block on the core clock | 54824 | 1640 | 0 | yes |
| S_LCK | u_sfty_dcls | TOP | second copy of the core-clock controller logic, delays, comparators | 141925 | 7794 | 0 | yes |
| S_MON | u_sfty_mon | TOP | access replay, pad monitor, watchdog, alarm collector, injection control | 5959 | 433 | 0 | yes |
| S_TLK | u_tgt_core_copy | TOP | second copy of u_tgt_core | 9603 | 703 | 0 | yes |
| S_CKB | u_sfty_tgt | TOP | core-clock decoder of frames, command codes, HDR and requests | 14299 | 927 | 0 | yes |
| S_CKA | u_sfty_tgt (value 1) | TOP | core-clock decoder of SDR and I2C frames | 6597 | 522 | 0 | yes |

## 2. Assumptions and Assumptions of Use

| ID | Topic | Status | Assumption |
|---|---|---|---|
| AOU-01 | Goals | confirmed | The integrator confirms SG-01 to SG-04, their ASIL, safe states and FTTI against the hazard analysis of the item. The IP detects and reports within the first half of the FTTI; the SoC reacts in the second half. |
| AOU-02 | Failure budget | confirmed | The IP may use 10 % of the item target: 10 FIT for ASIL B and 1 FIT for ASIL D. All base failure rates are placeholders until the foundry supplies data. |
| AOU-03 | End-to-end protection | confirmed | Software or the sensor protects SDR read data and I2C data on the bus by a CRC and a counter, because the bus standards define no check code for them. No credit is taken for it in the FMEDA. |
| AOU-04 | APB code | confirmed | The SoC generates the code of APB address, control and write data, checks the code of the read data, and supervises PREADY with a time-out. |
| AOU-05 | Environment | confirmed | The SoC monitors supply and temperature, and locks scan mode during operation. |
| AOU-06 | Clock monitor | confirmed | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-07 | Reset monitor | confirmed | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-08 | Self-test | confirmed | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |
| AOU-09 | Start-up test | confirmed | Software runs the error injection of every mechanism at every power-up, sets the lock, and keeps the stretch limit between 1 and 4000 us. |
| AOU-10 | Alarm | confirmed | The SoC evaluates both rails of the alarm output and reaches the safe state of the item within the second half of the FTTI. |

## 3. Malfunctions

| ID | Function | Guide word | Malfunction | Effect at the element boundary |
|---|---|---|---|---|
| MF-01 | Move data | incorrect | A bit changes in a queue, shift register, crossing or register. | software or a device uses wrong data |
| MF-02 | Move data | repeated or stale | A word is repeated, skipped or old. | software or a device uses wrong data |
| MF-03 | Move data | too much or too little | The number of bytes or the reported length is wrong. | part of the data is lost or invented |
| MF-04 | Control the bus | unintended | A START, command code, target reset or handoff is sent that nobody requested. | a device changes its state |
| MF-05 | Address a device | incorrect | The controller uses a wrong address, or the target accepts a foreign one. | the wrong device is written or read |
| MF-06 | Drive the bus | stuck | SCL or SDA stays low. | no device can use the bus |
| MF-07 | Drive the bus | unintended | Two devices drive SDA, or both or none drive SCL at the handoff. | wrong levels, bus conflict |
| MF-08 | Report | omitted or late | A state machine stops, or a response, IBI, interrupt or DMA request is lost. | software reacts too late |

## 4. Safety goals

| ID | Safety goal | ASIL | Status | Safe state | FTTI (ms) | Malfunctions |
|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong data to software or send wrong data on the bus without an indication. | D | assumed | alarm active, data marked invalid | 10 | MF-01, MF-02, MF-03 |
| SG-02 | The IP shall not make an unintended transfer or use a wrong address, command, direction or length without an indication. | D | assumed | alarm active, no new command, bus released | 10 | MF-03, MF-04, MF-05 |
| SG-03 | The IP shall not block the bus or drive SCL or SDA when it is not allowed to, also during a handoff, without an indication. | D | assumed | SCL and SDA released, alarm active | 50 | MF-06, MF-07 |
| SG-04 | The IP shall not lose or delay a transfer, in-band interrupt or interrupt without an indication. | D | assumed | alarm active | 10 | MF-08 |

## 5. Safety requirements

### Functional safety requirements (FSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| FSR-01 | Wrong data shall be detected and indicated within half of the FTTI. | D | SG-01 | - | - |
| FSR-02 | A wrong or unintended transfer shall be detected and indicated within half of the FTTI. | D | SG-02 | - | - |
| FSR-03 | A blocked bus or a wrong drive shall be detected, and both lines shall be released. | D | SG-03 | - | - |
| FSR-04 | A lost or late transfer or event shall be detected and indicated within half of the FTTI. | D | SG-04 | - | - |

### Technical safety requirements (TSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| TSR-01 | Each data and command word shall carry a check code from the APB interface to its user. | D | FSR-01, FSR-02 | - | - |
| TSR-02 | Software settings shall be checked after they were written. | D | FSR-02, FSR-03 | - | - |
| TSR-03 | The controller logic of the core clock shall be compared with a second copy. | D | FSR-01, FSR-02, FSR-04 | - | - |
| TSR-04 | The target path shall be compared with an independent decoding of the bus. | D | FSR-01, FSR-02 | - | - |
| TSR-05 | The driven bus levels shall be monitored and released on an alarm. | D | FSR-03 | - | - |
| TSR-06 | Progress of each transfer, request and handoff shall be supervised by a timer. | D | FSR-03, FSR-04 | - | - |
| TSR-07 | Every alarm shall reach the SoC and start the safe state. | D | FSR-01, FSR-02, FSR-03, FSR-04 | - | - |
| TSR-08 | Software shall be able to test every mechanism of the IP at start-up. | D | FSR-01, FSR-02, FSR-03, FSR-04 | - | - |

### Hardware safety requirements (HSR)

| ID | Requirement | ASIL | Parents | Allocated to | Verification |
|---|---|---|---|---|---|
| HSR-01 | The engines shall check parity and CRC of the bus as the protocol defines. | D | TSR-04 | SM-01 | simulation with fault injection, review |
| HSR-02 | The stall and stretch timers shall end a blocked transfer. | D | TSR-06 | SM-02 | simulation with fault injection, review |
| HSR-03 | APB address, control and data shall be covered by an error detecting code in both directions. | D | TSR-01 | SM-03 | simulation with fault injection, review |
| HSR-05 | A second register block shall be compared with the first one. | D | TSR-02 | SM-04B | simulation with fault injection, review |
| HSR-06 | Each queue word and its index shall be covered by a SECDED code, for flop and RAM storage. | D | TSR-01 | SM-05 | simulation with fault injection, review |
| HSR-07 | u_host, the queue control and the three controller engines shall run in lockstep on the core clock. | D | TSR-03 | SM-06 | simulation with fault injection, review |
| HSR-08 | ASIL D: the core-clock part of the target core shall run in lockstep. | D | TSR-03 | SM-07 | simulation with fault injection, review |
| HSR-09 | ASIL B: a core-clock checker shall decode SDR and I2C frames and compare them with the target messages. | D | TSR-04 | SM-08A | simulation with fault injection, review |
| HSR-10 | ASIL D: the checker shall also cover command codes, HDR modes, requests and acknowledge bits. | D | TSR-04 | SM-08B | simulation with fault injection, review |
| HSR-11 | The pad monitor shall compare driven and seen levels with own synchronizers and release the lines. | D | TSR-05 | SM-09 | simulation with fault injection, review |
| HSR-12 | The watchdog shall not be switched off after the lock, and its limit shall not exceed 4 ms. | D | TSR-06 | SM-10 | simulation with fault injection, review |
| HSR-13 | The alarm output shall use two rails of opposite value. | D | TSR-07 | SM-11 | simulation with fault injection, review |
| HSR-14 | Each listed mechanism shall have an error injection in front of its detector, with key, one-shot control and armed status; SM-02 uses its limit register. | D | TSR-08 | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08A, SM-08B, SM-09, SM-10, SM-11 | simulation of the start-up test for each mechanism, review |

## 6. Safety mechanisms

Both sets use the register copy SM-04B. The signature SM-04A of the first proposal is not built, because the lockstep copy needs the settings in any case. The set for ASIL B uses SM-08A. The set for ASIL D replaces it by SM-08B and adds SM-07.

The lockstep covers only logic of the core clock, with the synchronizers outside. The SCL and SDA domain is covered by a second, independent decoder that samples the bus with the core clock.

All mechanisms of the selected set exist in the RTL. SM-02 is partial, because software can switch it off. The mechanisms were exercised by the tests T34 to T39 and by a fault injection campaign; the results are in `verification/dv_spec.md`. The coverages of this model are still those of the literature classes.

In the ASIL B set the target role is weakly covered. SM-08A sees the entries at the crossing, not what u_tgt_core makes from them, and it takes the own address from u_tgt_ccc. The verdict of the set hides this, because the target blocks are a small part of the IP: u_tgt_ccc is controlled only to 9 % and u_tgt_core to 19.8 %.

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | information redundancy | Odd parity of target write bytes, parity and CRC-5, CRC-16 or CRC-32 of the HDR modes, checked by the receiving engine. | i3c_t_irq_raw parity and CRC bits, response error code | 60.00 % | 60.00 % | 0.11 | 10 | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | literature |
| SM-02 | Bus time-outs | time-out | Stall timer of the controller and stretch timer of an I2C bus end the transfer. Software sets both limits. | i3c_irq_raw.str_to, response error 0x6 or 0x8 | 60.00 % | 60.00 % | 25.01 | 50 | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | literature |
| SM-03 | APB code | information redundancy | Error detecting code over address, control and data between the SoC and the registers. The code of the read data is made from the register copy, so it does not share the read multiplexer. | i3c_sfty_sts.apb, o_sfty_alarm | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-04B | Register copy | hardware redundancy | Second register block on the core clock with an own request crossing. The settings are compared all the time; a difference of 32 cycles is an error. The accesses are replayed and checked as well. | i3c_sfty_sts.csr, o_sfty_alarm | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-05 | Queue ECC with word index | information redundancy | SECDED code over each queue word and its index. The word is encoded before the write and checked at the user of the word; it holds for flop and RAM storage. | i3c_sfty_sts.ecc, i3c_sfty_cnt.cor | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-06 | Lockstep of the controller logic | hardware redundancy | Copy, 2 cycles behind, of u_host, the queue control, u_ctrl_cmd, u_ctrl_bit and u_ctrl_hdr. All inputs and outputs belong to the core clock; synchronizers stay outside. | i3c_sfty_sts.lck, o_sfty_alarm | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-07 | Lockstep of the target core | hardware redundancy | Copy of u_tgt_core, 2 cycles behind. The part in the SCL domain is the module u_tgt_cdc. | i3c_sfty_sts.tlk, o_sfty_alarm | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-08A | Target bus checker, SDR | diverse redundancy | Samples SCL and SDA with the core clock, decodes SDR and I2C frames again and compares address, direction, data and message ends with the entries that u_tgt_core takes from the crossing, and sent bytes with those that it gives to the crossing. Not covered: the words, the length and the status that u_tgt_core makes from these entries, and a wrong own address, because the checker takes the address from u_tgt_ccc. | i3c_sfty_sts.chk, o_sfty_alarm | 90.00 % | 90.00 % | 0.51 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-08B | Target bus checker, full | diverse redundancy | As SM-08A, and also command codes, dynamic addresses with an own copy, the ENTDAA identity, HDR modes, requests and acknowledge bits. The words, the length and the status that u_tgt_core makes are covered by SM-07 only. | i3c_sfty_sts.chk, o_sfty_alarm | 99.00 % | 99.00 % | 0.51 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard; an independent second decoder with compare | literature |
| SM-09 | Pad monitor | monitoring | Own synchronizers read SCL and SDA back, compare them with the driven level and detect a drive outside the active role. An alarm releases both lines. | i3c_sfty_sts.pad, o_sfty_alarm | 90.00 % | 90.00 % | 0.02 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-10 | Progress watchdog | time-out | Timers restart at each byte or event of a transfer, request and handoff. The lock keeps them on, with a limit that software sets to at most 4 ms (reset value 1.33 ms at 600 MHz). | i3c_sfty_sts.wdg, o_sfty_alarm | 90.00 % | 90.00 % | 4.01 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-11 | Alarm collector and safe state | monitoring | Latches every alarm, drives a two-rail alarm output, stops new commands and releases the bus. | o_sfty_alarm[1:0] | 0.00 % | 90.00 % | 0.011 | n/a | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard; the two rails show a stuck output | literature |
| SM-12 | SoC clock monitor (at integration, AOU-06) | monitoring | The SoC compares i_clk_core and i_clk_apb with an independent reference. | SoC clock alarm | 99.00 % | 0.00 % | 0.11 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-13 | SoC reset monitor (at integration, AOU-07) | monitoring | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb. | SoC reset alarm | 99.00 % | 0.00 % | 0.11 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-14 | SoC LBIST and MBIST (at integration, AOU-08) | self-test | Logic and memory self-test of the IP at every power-up. | SoC self-test result | 0.00 % | 90.00 % | 0 | n/a | assumed stuck-at coverage of 90 % | literature |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-12 | SoC clock monitor | AOU-06 | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| SM-13 | SoC reset monitor | AOU-07 | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| SM-14 | SoC LBIST and MBIST | AOU-08 | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |

### Evidence of the coverage

A mechanism that runs only at start-up or on demand gets no credit for transient faults.

| ID | Name | Runs | DC permanent | DC transient | DC latent | Method | Formula or basis | Campaigns | Confidence |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | not stated | 60.00 % | 60.00 % | 60.00 % | not stated | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | - | literature |
| SM-02 | Bus time-outs | not stated | 60.00 % | 60.00 % | 60.00 % | not stated | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | - | literature |
| SM-03 | APB code | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | FI-01 | literature |
| SM-04B | Register copy | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | FI-02 | literature |
| SM-05 | Queue ECC with word index | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | FI-03 | literature |
| SM-06 | Lockstep of the controller logic | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | FI-04 | literature |
| SM-07 | Lockstep of the target core | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | FI-05 | literature |
| SM-08A | Target bus checker, SDR | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | FI-06 | literature |
| SM-08B | Target bus checker, full | not stated | 99.00 % | 99.00 % | 99.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard; an independent second decoder with compare | FI-07 | literature |
| SM-09 | Pad monitor | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | FI-08 | literature |
| SM-10 | Progress watchdog | not stated | 90.00 % | 90.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | FI-09 | literature |
| SM-11 | Alarm collector and safe state | not stated | 0.00 % | 0.00 % | 90.00 % | not stated | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard; the two rails show a stuck output | FI-10 | literature |
| SM-12 | SoC clock monitor | not stated | 99.00 % | 99.00 % | 0.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | - | literature |
| SM-13 | SoC reset monitor | not stated | 99.00 % | 99.00 % | 0.00 % | not stated | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | - | literature |
| SM-14 | SoC LBIST and MBIST | not stated | 0.00 % | 0.00 % | 90.00 % | not stated | assumed stuck-at coverage of 90 % | - | literature |

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | implemented | detector | i3c_sfty_inj.sel = 9, 0xA, 0xB | inverts one received check bit in front of the checker of the SDR target, the HDR target or the HDR controller | parity or CRC event in i3c_t_irq_raw, or response error 1 or 2 | the control clears itself after the frame; software clears the event | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:168 |
| SM-02 | Bus time-outs | implemented | detector | i3c_tm_stall.limit | short limit, then a write command with an empty transmit queue; the stall timer itself expires | response error 0x6 and the transfer error interrupt | software writes the normal limit and resets the data queue | needs a software command on a bus that is reserved for the test; a wrong limit ends a transfer with an error, so it is always indicated | m_i3c_ctrl_cmd.sv:196 |
| SM-03 | APB code | implemented | detector | i3c_sfty_inj.sel = 1 | inverts one code bit before the checker | i3c_sfty_sts.apb status and the alarm output | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:160 |
| SM-04B | Register copy | implemented | detector | i3c_sfty_inj.sel = 2 | inverts one bit of the copy before the comparator | i3c_sfty_sts.csr, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:161 |
| SM-05 | Queue ECC with word index | implemented | detector | i3c_sfty_inj.sel = 3, two, grp | flips one or two bits of the code word between encoder and storage | one bit: corrected and counted; two bits: i3c_sfty_sts.ecc | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:162 |
| SM-06 | Lockstep of the controller logic | implemented | detector | i3c_sfty_inj.sel = 4, grp | inverts one comparator input of the selected signal group | i3c_sfty_sts.lck, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:163 |
| SM-07 | Lockstep of the target core | implemented | detector | i3c_sfty_inj.sel = 5, grp | inverts one comparator input | i3c_sfty_sts.tlk, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:164 |
| SM-08A | Target bus checker, SDR | planned | detector | i3c_sfty_inj.sel = 6 | inverts one bit of the decoded byte before the compare | i3c_sfty_sts.chk at the next target message | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | gates in u_sfty_tgt; control register i3c_sfty_inj |
| SM-08B | Target bus checker, full | implemented | detector | i3c_sfty_inj.sel = 6, grp | inverts one bit of the selected result before the compare | i3c_sfty_sts.chk at the next target message | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:165 |
| SM-09 | Pad monitor | implemented | detector | i3c_sfty_inj.sel = 7 | inverts the expected level before the compare | i3c_sfty_sts.pad and release of both lines | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:166 |
| SM-10 | Progress watchdog | implemented | detector | i3c_sfty_inj.sel = 8 | holds the progress event back before the timer | i3c_sfty_sts.wdg within the limit | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:167 |
| SM-11 | Alarm collector and safe state | implemented | detector | each value of i3c_sfty_inj.sel in turn | an error in front of each detector, one after the other | one status bit and one alarm for each | the control clears itself after one injected error; software clears the status bit | accepted only with the key 0x5A, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_mon) | m_i3c_sfty_mon.sv:159 |
| SM-12 | SoC clock monitor | by the integrator | - | - | - | SoC clock alarm | - | - | AOU-06 |
| SM-13 | SoC reset monitor | by the integrator | - | - | - | SoC reset alarm | - | - | AOU-07 |
| SM-14 | SoC LBIST and MBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-08 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-01 | i3c_sfty_inj.sel = 9, 0xA, 0xB | parity or CRC event in i3c_t_irq_raw, or response error 1 or 2 | the control clears itself after the frame; software clears the event |
| SM-02 | i3c_tm_stall.limit | response error 0x6 and the transfer error interrupt | software writes the normal limit and resets the data queue |
| SM-03 | i3c_sfty_inj.sel = 1 | i3c_sfty_sts.apb status and the alarm output | the control clears itself after one injected error; software clears the status bit |
| SM-04B | i3c_sfty_inj.sel = 2 | i3c_sfty_sts.csr, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit |
| SM-05 | i3c_sfty_inj.sel = 3, two, grp | one bit: corrected and counted; two bits: i3c_sfty_sts.ecc | the control clears itself after one injected error; software clears the status bit |
| SM-06 | i3c_sfty_inj.sel = 4, grp | i3c_sfty_sts.lck, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit |
| SM-07 | i3c_sfty_inj.sel = 5, grp | i3c_sfty_sts.tlk, o_sfty_alarm | the control clears itself after one injected error; software clears the status bit |
| SM-08A | i3c_sfty_inj.sel = 6 | i3c_sfty_sts.chk at the next target message | the control clears itself after one injected error; software clears the status bit |
| SM-08B | i3c_sfty_inj.sel = 6, grp | i3c_sfty_sts.chk at the next target message | the control clears itself after one injected error; software clears the status bit |
| SM-09 | i3c_sfty_inj.sel = 7 | i3c_sfty_sts.pad and release of both lines | the control clears itself after one injected error; software clears the status bit |
| SM-10 | i3c_sfty_inj.sel = 8 | i3c_sfty_sts.wdg within the limit | the control clears itself after one injected error; software clears the status bit |
| SM-11 | each value of i3c_sfty_inj.sel in turn | one status bit and one alarm for each | the control clears itself after one injected error; software clears the status bit |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-01 | Bus protocol checks | implemented | m_i3c_tgt_sdr.sv:167, m_i3c_ctrl_hdr.sv:110, m_i3c_tgt_hdr.sv:112 |  |
| SM-02 | Bus time-outs | partial | m_i3c_ctrl_cmd.sv:196, m_i3c_ctrl_bit.sv:132 | The value 0 switches the stretch time-out off, the reset value of 25 ms is longer than the FTTI of SG-01, SG-02 and SG-04, and the target role has no time-out. |
| SM-03 | APB code | implemented | m_i3c_sfty_mon.sv:359, m_i3c_sfty_mon.sv:374, m_i3c_sfty_mon.sv:410 |  |
| SM-04B | Register copy | implemented | m_i3c_sfty_dcls.sv:940, m_i3c_sfty_dcls.sv:2187 |  |
| SM-05 | Queue ECC with word index | implemented | m_i3c_fifo.sv:285, m_i3c_fifo.sv:339 |  |
| SM-06 | Lockstep of the controller logic | implemented | m_i3c_sfty_dcls.sv:1633, m_i3c_sfty_dcls.sv:1840, m_i3c_sfty_dcls.sv:1944, m_i3c_sfty_dcls.sv:2017, m_i3c_sfty_dcls.sv:2188 |  |
| SM-07 | Lockstep of the target core | implemented | m_i3c_sfty_dcls.sv:2372, m_i3c_sfty_dcls.sv:2589 |  |
| SM-08A | Target bus checker, SDR | absent | - |  |
| SM-08B | Target bus checker, full | implemented | m_i3c_sfty_tgt.sv:1428 |  |
| SM-09 | Pad monitor | implemented | m_i3c_sfty_mon.sv:616, m_i3c_pad.sv:429 |  |
| SM-10 | Progress watchdog | implemented | m_i3c_sfty_mon.sv:730 |  |
| SM-11 | Alarm collector and safe state | implemented | m_i3c_sfty_mon.sv:895 |  |
| SM-12 | SoC clock monitor | external | - |  |
| SM-13 | SoC reset monitor | external | - |  |
| SM-14 | SoC LBIST and MBIST | external | - |  |

### Answers to the findings of the RTL scan

| ID | Answer |
|---|---|
| RF-001 | DFI-01 |
| RF-002 | DFI-01 |
| RF-003 | DFI-01 |
| RF-004 | DFI-01 |
| RF-005 | DFI-01 |
| RF-006 | DFI-01 |
| RF-007 | SM-05 |
| RF-008 | Not a detector: the comment of the synchronizer cell names parity as an example of its reset value |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | SM-06 |
| SC-002 | SM-05 |
| SC-003 | SM-09 |
| SC-004 | Rejected: simulation model of metastability, not in the synthesis branch. |
| SC-005 | Rejected: word in a comment, no parity logic. |
| SC-006 | Rejected: reg_tmr_flag is a timer end flag, no redundancy. |
| SC-007 | Rejected: i_cfg_lock is the handoff lock time and LOCK a role state. |
| SC-008 | SM-01 |
| SC-009 | SM-01 |
| SC-010 | SM-05 |
| SC-011 | Rejected: sig_en is an interrupt signal enable. |
| SC-012 | SM-05 |
| SC-013 | Two functions: the interrupt force bits test the interrupt path only (OI-05); i_inj_ecc is the test error of SM-05. |
| SC-014 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-015 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-016 | SM-05 |
| SC-017 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-018 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-019 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-020 | SM-11 |
| SC-021 | SM-03 |
| SC-022 | SM-11 |
| SC-023 | SM-10 |
| SC-024 | SM-08B |
| SC-025 | SM-08B |
| SC-026 | SM-08B |
| SC-027 | SM-01 |
| SC-028 | SM-01 |
| SC-029 | SM-01 |
| SC-030 | Rejected: w_flush_safe selects a safe moment for a FIFO flush. |
| SC-031 | Rejected: w_chk_type is the kind of the pending request. |
| SC-032 | SM-01 |
| SC-033 | SM-01 |
| SC-034 | SM-01 |
| SC-035 | SM-01 |
| SC-036 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-037 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-038 | SM-05 |
| SC-039 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-040 | SM-06 |
| SC-041 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-042 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-043 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-044 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-045 | SM-05 |
| SC-046 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-047 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |
| SC-048 | Wires, registers or the copy of a function that another module holds; see the candidates of m_i3c_sfty_mon, m_i3c_fifo, m_i3c_tgt_sdr and m_i3c_ctrl_hdr. |

### Protection of each block (CFG-D)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_i3c_top/u_csr | covered | SM-03, SM-04B, SM-10, SM-12, SM-13 | - |
| m_i3c_top/u_ctrl_cmd | covered | SM-02, SM-06, SM-10 | - |
| m_i3c_top/u_ctrl_bit | covered | SM-02, SM-06, SM-09, SM-10 | - |
| m_i3c_top/u_ctrl_hdr | covered | SM-01, SM-06, SM-10 | - |
| m_i3c_top/u_tgt_sdr | covered | SM-01, SM-08B, SM-09, SM-10 | - |
| m_i3c_top/u_tgt_ccc | covered | SM-08B, SM-10 | - |
| m_i3c_top/u_tgt_core | covered | SM-07, SM-10 | - |
| m_i3c_top/u_tgt_cdc | covered | SM-08B, SM-10 | - |
| m_i3c_top/u_tgt_hdr | covered | SM-01, SM-08B, SM-09 | - |
| m_i3c_top/u_pad | covered | SM-08B, SM-09, SM-10 | - |
| m_i3c_top/u_host/u_host own logic | covered | SM-06, SM-12, SM-13 | - |
| m_i3c_top/u_host/u_i3c_fifo_cmd/fifo_cmd control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_cmd/u_i3c_mem (cmd) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_resp/fifo_resp control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_resp/u_i3c_mem (resp) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_ibi/fifo_ibi control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_ibi/u_i3c_mem (ibi) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_tx/fifo_tx control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_tx/u_i3c_mem (tx) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_rx/fifo_rx control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_rx/u_i3c_mem (rx) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_tx/fifo_tgt_tx control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_tx/u_i3c_mem (tgt_tx) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_rx/fifo_tgt_rx control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_rx/u_i3c_mem (tgt_rx) | covered | SM-05 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_msg/fifo_tgt_msg control | covered | SM-05, SM-06, SM-10 | - |
| m_i3c_top/u_host/u_i3c_fifo_tgt_msg/u_i3c_mem (tgt_msg) | covered | SM-05 | - |
| m_i3c_top/u_sfty_mon code units | safety mechanism | - | - |
| m_i3c_top/u_host/queue encoders, decoders | safety mechanism | - | - |
| m_i3c_top/u_csr_copy | safety mechanism | - | - |
| m_i3c_top/u_sfty_dcls | safety mechanism | - | - |
| m_i3c_top/u_sfty_mon | safety mechanism | - | - |
| m_i3c_top/u_tgt_core_copy | safety mechanism | - | - |
| m_i3c_top/u_sfty_tgt | safety mechanism | - | - |

### Protection of each data route (CFG-D)

**R01 Command, controller**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC (APB, DMA, fault manager) | u_csr | SM-03 |  |
| u_csr | u_i3c_mem (cmd) | SM-05 |  |
| u_i3c_mem (cmd) | fifo_cmd control | SM-05 |  |
| fifo_cmd control | u_ctrl_cmd | SM-05, SM-06 |  |

**R02 Transmit data, controller**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC (APB, DMA, fault manager) | u_csr | SM-03 |  |
| u_csr | u_i3c_mem (tx) | SM-05 |  |
| u_i3c_mem (tx) | fifo_tx control | SM-05 |  |
| fifo_tx control | u_ctrl_cmd | SM-05, SM-06 |  |
| u_ctrl_cmd | u_ctrl_bit | SM-06 |  |
| u_ctrl_bit | u_pad | SM-06, SM-09 |  |
| u_pad | I3C / I2C bus | SM-09 |  |

**R03 Receive data, controller**

| From | To | Protected by | Note |
|---|---|---|---|
| I3C / I2C bus | u_pad | UNPROTECTED | data of an SDR read and of I2C has no check code on the bus; software adds an end-to-end check (AOU-03) |
| u_pad | u_ctrl_bit | SM-09 |  |
| u_ctrl_bit | u_ctrl_cmd | SM-06 |  |
| u_ctrl_cmd | u_i3c_mem (rx) | SM-06, SM-05 |  |
| u_i3c_mem (rx) | fifo_rx control | SM-05 |  |
| fifo_rx control | u_host own logic | SM-05, SM-06, SM-03 |  |
| u_host own logic | u_csr | SM-03 |  |
| u_csr | SoC (APB, DMA, fault manager) | SM-03 |  |

**R04 Response**

| From | To | Protected by | Note |
|---|---|---|---|
| u_ctrl_cmd | u_i3c_mem (resp) | SM-05 |  |
| u_i3c_mem (resp) | fifo_resp control | SM-05 |  |
| fifo_resp control | u_host own logic | SM-05, SM-06, SM-03 |  |
| u_host own logic | u_csr | SM-03 |  |
| u_csr | SoC (APB, DMA, fault manager) | SM-03 |  |

**R05 In-band interrupt data**

| From | To | Protected by | Note |
|---|---|---|---|
| u_ctrl_cmd | u_i3c_mem (ibi) | SM-05 |  |
| u_i3c_mem (ibi) | fifo_ibi control | SM-05 |  |
| fifo_ibi control | u_host own logic | SM-05, SM-06, SM-03 |  |
| u_host own logic | u_csr | SM-03 |  |
| u_csr | SoC (APB, DMA, fault manager) | SM-03 |  |

**R06 HDR transmit, controller**

| From | To | Protected by | Note |
|---|---|---|---|
| u_ctrl_cmd | u_ctrl_hdr | SM-06 |  |
| u_ctrl_hdr | u_ctrl_bit | SM-06, SM-01 |  |
| u_ctrl_bit | u_pad | SM-06, SM-01, SM-09 |  |
| u_pad | I3C / I2C bus | SM-01, SM-09 |  |

**R07 HDR receive, controller**

| From | To | Protected by | Note |
|---|---|---|---|
| I3C / I2C bus | u_pad | SM-01 |  |
| u_pad | u_ctrl_bit | SM-01, SM-09 |  |
| u_ctrl_bit | u_ctrl_hdr | SM-01, SM-06 |  |
| u_ctrl_hdr | u_ctrl_cmd | SM-06 |  |

**R08 Receive data, target**

| From | To | Protected by | Note |
|---|---|---|---|
| I3C / I2C bus | u_pad | SM-01 |  |
| u_pad | u_tgt_sdr | SM-01, SM-08B |  |
| u_tgt_sdr | u_tgt_cdc | SM-08B |  |
| u_tgt_cdc | u_tgt_core | SM-08B |  |
| u_tgt_core | u_i3c_mem (tgt_rx) | SM-08B, SM-05 |  |
| u_i3c_mem (tgt_rx) | fifo_tgt_rx control | SM-05 |  |
| fifo_tgt_rx control | u_host own logic | SM-05, SM-06, SM-03 |  |
| u_host own logic | u_csr | SM-03 |  |
| u_csr | SoC (APB, DMA, fault manager) | SM-03 |  |

**R09 Transmit data, target**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC (APB, DMA, fault manager) | u_csr | SM-03 |  |
| u_csr | u_i3c_mem (tgt_tx) | SM-05 |  |
| u_i3c_mem (tgt_tx) | fifo_tgt_tx control | SM-05 |  |
| fifo_tgt_tx control | u_tgt_core | SM-05, SM-06, SM-08B |  |
| u_tgt_core | u_tgt_cdc | SM-08B |  |
| u_tgt_cdc | u_tgt_sdr | SM-08B |  |
| u_tgt_sdr | u_pad | SM-08B |  |
| u_pad | I3C / I2C bus | SM-08B, SM-09 |  |

**R10 HDR data, target**

| From | To | Protected by | Note |
|---|---|---|---|
| I3C / I2C bus | u_pad | SM-01 |  |
| u_pad | u_tgt_sdr | SM-01, SM-08B |  |
| u_tgt_sdr | u_tgt_hdr | SM-01, SM-08B |  |

**R11 Target message entry**

| From | To | Protected by | Note |
|---|---|---|---|
| u_tgt_core | u_i3c_mem (tgt_msg) | SM-07, SM-05 |  |
| u_i3c_mem (tgt_msg) | fifo_tgt_msg control | SM-05 |  |
| fifo_tgt_msg control | u_host own logic | SM-05, SM-06, SM-03 |  |
| u_host own logic | u_csr | SM-03 |  |
| u_csr | SoC (APB, DMA, fault manager) | SM-03 |  |

**R12 Settings to the bus timing**

| From | To | Protected by | Note |
|---|---|---|---|
| SoC (APB, DMA, fault manager) | u_csr | SM-03 |  |
| u_csr | u_ctrl_bit | SM-04B |  |

**R13 Device address**

| From | To | Protected by | Note |
|---|---|---|---|
| u_csr | u_host own logic | SM-04B |  |
| u_host own logic | u_ctrl_cmd | SM-06 |  |

**R14 Interrupt and DMA request**

| From | To | Protected by | Note |
|---|---|---|---|
| u_host own logic | SoC (APB, DMA, fault manager) | SM-06 |  |

**R15 Dynamic address of the target**

| From | To | Protected by | Note |
|---|---|---|---|
| u_tgt_sdr | u_tgt_ccc | SM-08B |  |
| u_tgt_ccc | u_tgt_core | SM-08B |  |
| u_tgt_core | u_csr | SM-08B, SM-07 |  |

## 7. Dependent failure analysis

| ID | Class | Initiator | Redundancy | Elements | Coupling | Avoid or control | Mechanisms | Measure checked against the same initiator | Verification | Result |
|---|---|---|---|---|---|---|---|---|---|---|
| DFI-01 | - | Common core clock | - | logic and copy of SM-06, SM-07 and SM-04B | one clock tree | delay between the copies, clock monitor of the SoC (SM-12) | - | - | - | low, when the clock tree of the copies is split |
| DFI-02 | - | Common core reset | - | logic and copy of SM-06, SM-07 and SM-04B | one reset net | separate reset synchronizers or buffers, reset monitor of the SoC (SM-13) | - | - | - | low |
| DFI-03 | - | Common supply and temperature | - | all redundant pairs | one supply | voltage and temperature monitor of the SoC (AOU-05) | - | - | - | integrator |
| DFI-04 | - | Placement | - | logic and copies | short or local event hits both | own placement regions with a distance rule | - | - | - | low, to be shown in layout |
| DFI-05 | - | Shared pin input | - | target engines and SM-08A, SM-08B, SM-09 | one SCL and SDA input buffer | own synchronizers from the pin on; the input buffer is a pad cell of the SoC | - | - | - | wrong level at the pin is seen by both |
| DFI-06 | - | Shared comparator and alarm | - | SM-06, SM-07, SM-04B, SM-11 | one comparator output | error injection at start-up, two-rail alarm | - | - | - | low |
| DFI-07 | - | Shared synchronizers | - | logic and copy of SM-06 | both copies get the same synchronized SCL and SDA | SM-09 reads the lines with own synchronizers | - | - | - | low |
| DFI-08 | - | Systematic error in RTL | - | logic and copies | same source code | development process, independent bus models of the verification; SM-08A and SM-08B are written independently | - | - | - | not removed by lockstep |
| DFI-09 | - | Scan logic | - | all | scan mode releases the pads and changes the clocks | scan mode locked in operation (AOU-05) | - | - | - | integrator |

## 8. FMEDA results

No safe fraction is claimed. Each failure mode counts in full. A fault of a mission block that a mechanism detects is reported, so it is not latent. The queue storage includes the check bits.

Result for each queue build, with the same model and the same inputs:

| Storage | Depth, command / data | Set | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Added area | Verdict |
|---|---|---|---|---|---|---|---|---|
| flop | 4 / 8 | ASIL B | 97.71 % | 96.79 % | 95.44 % | 0.2981 | 140.89 % | PASS (estimate) |
| flop | 16 / 64 | ASIL B | 97.87 % | 96.79 % | 95.95 % | 0.3525 | 100.89 % | PASS (estimate) |
| flop | 128 / 256 | ASIL B | 97.87 % | 96.79 % | 97.12 % | 0.5928 | 44.92 % | PASS (estimate) |
| RAM | 4 / 8 | ASIL B | 97.73 % | 96.79 % | 95.50 % | 0.2982 | 135.47 % | PASS (estimate) |
| RAM | 16 / 64 | ASIL B | 97.86 % | 96.79 % | 95.82 % | 0.3688 | 110.72 % | PASS (estimate) |
| RAM | 128 / 256 | ASIL B | 97.87 % | 96.79 % | 96.63 % | 0.6891 | 66.47 % | PASS (estimate) |
| flop | 4 / 8 | ASIL D | 99.69 % | 99.66 % | 95.38 % | 0.0372 | 162.83 % | PASS (estimate) |
| flop | 16 / 64 | ASIL D | 99.63 % | 99.44 % | 95.86 % | 0.0916 | 116.44 % | PASS (estimate) |
| flop | 128 / 256 | ASIL D | 99.40 % | 99.17 % | 97.00 % | 0.3319 | 51.78 % | PASS (estimate) |
| RAM | 4 / 8 | ASIL D | 99.69 % | 99.66 % | 95.44 % | 0.0373 | 156.57 % | PASS (estimate) |
| RAM | 16 / 64 | ASIL D | 99.65 % | 99.39 % | 95.74 % | 0.1079 | 127.79 % | PASS (estimate) |
| RAM | 128 / 256 | ASIL D | 99.49 % | 99.14 % | 96.51 % | 0.4282 | 76.62 % | PASS (estimate) |

The added area is the share of the safety hardware in the sizes of the RTL scan. The scan counts large parity trees and wide compares without the sharing that synthesis finds, so synthesis has to confirm it.

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-051 | M_TX | transient | bit of a stored word changes | 1.07737 | 99.00 % | 0.010774 |
| FM-061 | M_RX | transient | bit of a stored word changes | 1.07737 | 99.00 % | 0.010774 |
| FM-071 | M_TTX | transient | bit of a stored word changes | 1.07737 | 99.00 % | 0.010774 |
| FM-081 | M_TRX | transient | bit of a stored word changes | 1.07737 | 99.00 % | 0.010774 |
| FM-021 | M_CMD | transient | bit of a stored word changes | 0.52020 | 99.00 % | 0.005202 |
| FM-041 | M_IBI | transient | bit of a stored word changes | 0.28900 | 99.00 % | 0.002890 |
| FM-031 | M_RESP | transient | bit of a stored word changes | 0.28177 | 99.00 % | 0.002818 |
| FM-091 | M_MSG | transient | bit of a stored word changes | 0.27540 | 99.00 % | 0.002754 |
| FM-009 | CSR | transient | wrong read data | 0.25260 | 99.00 % | 0.002526 |
| FM-099 | HOST | transient | push or pop lost, repeated or unintended | 0.22350 | 99.00 % | 0.002235 |
| FM-007 | CSR | transient | stored setting changes | 0.21050 | 99.00 % | 0.002105 |
| FM-148 | TCORE | transient | wrong word, length or status | 0.19332 | 99.00 % | 0.001933 |
| FM-052 | M_TX | transient | wrong word written or read | 0.19013 | 99.00 % | 0.001901 |
| FM-062 | M_RX | transient | wrong word written or read | 0.19013 | 99.00 % | 0.001901 |
| FM-072 | M_TTX | transient | wrong word written or read | 0.19013 | 99.00 % | 0.001901 |

The complete tables are in the workbook.

### Result of each safety goal (CFG-D)

| Goal | Text | ASIL | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Limits (SPFM, LFM, PMHF) | Unused allowance | Own modes controlled | Verdict | Failed gates |
|---|---|---|---|---|---|---|---|---|---|---|---|
| SG-01 | The IP shall not deliver wrong data to software or send wrong data on the bus without an indication. | D | 99.63 % | 99.44 % | 95.86 % | 0.0916 | >= 99 %, >= 90 %, < 1 FIT | 44.04 % | 99.31 % | PASS | - |
| SG-02 | The IP shall not make an unintended transfer or use a wrong address, command, direction or length without an indication. | D | 99.67 % | 99.46 % | 95.90 % | 0.0874 | >= 99 %, >= 90 %, < 1 FIT | 46.30 % | 99.32 % | PASS | - |
| SG-03 | The IP shall not block the bus or drive SCL or SDA when it is not allowed to, also during a handoff, without an indication. | D | 99.69 % | 99.70 % | 99.38 % | 0.0087 | >= 99 %, >= 90 %, < 1 FIT | 69.27 % | 98.55 % | PASS | - |
| SG-04 | The IP shall not lose or delay a transfer, in-band interrupt or interrupt without an indication. | D | 99.90 % | 99.89 % | 97.79 % | 0.0098 | >= 99 %, >= 90 %, < 1 FIT | 77.95 % | 99.67 % | PASS | - |

Each safety goal is judged on its own and the weakest one decides. A goal counts all failure modes of the blocks that can violate it; modes without effect on it are safe faults. `Own modes controlled` leaves these safe faults out: a low value next to a PASS means that the logic of this goal is weak and only small compared with its blocks. `Unused allowance` is the part of the permitted uncovered failure rate that is still free.

### Result of each block (CFG-D)

A block without protection stays visible here, also when the total passes.

| Block | Name | SPFM perm. | SPFM trans. | Residual (FIT) | Part of all residual | Note |
|---|---|---|---|---|---|---|
| M_TX | u_i3c_mem (tx) | 99.00 % | 99.00 % | 0.012983 | 11.93 % | - |
| M_RX | u_i3c_mem (rx) | 99.00 % | 99.00 % | 0.012983 | 11.93 % | - |
| M_TTX | u_i3c_mem (tgt_tx) | 99.00 % | 99.00 % | 0.012983 | 11.93 % | - |
| M_TRX | u_i3c_mem (tgt_rx) | 99.00 % | 99.00 % | 0.012983 | 11.93 % | - |
| CSR | u_csr | 99.00 % | 99.00 % | 0.009525 | 8.75 % | - |
| HOST | u_host own logic | 99.00 % | 99.00 % | 0.007931 | 7.28 % | - |
| M_CMD | u_i3c_mem (cmd) | 99.00 % | 99.00 % | 0.006268 | 5.76 % | - |
| TCORE | u_tgt_core | 99.00 % | 99.00 % | 0.003707 | 3.40 % | - |
| M_IBI | u_i3c_mem (ibi) | 99.00 % | 99.00 % | 0.003482 | 3.20 % | - |
| M_RESP | u_i3c_mem (resp) | 99.00 % | 99.00 % | 0.003395 | 3.12 % | - |
| CCMD | u_ctrl_cmd | 99.00 % | 99.00 % | 0.003328 | 3.05 % | - |
| M_MSG | u_i3c_mem (tgt_msg) | 99.00 % | 99.00 % | 0.003319 | 3.04 % | - |
| THDR | u_tgt_hdr | 97.65 % | 97.65 % | 0.002991 | 2.74 % | below the target |
| PAD | u_pad | 88.80 % | 88.80 % | 0.002188 | 2.01 % | below the target |
| TSDR | u_tgt_sdr | 97.65 % | 97.65 % | 0.001579 | 1.45 % | below the target |
| CHDR | u_ctrl_hdr | 99.00 % | 99.00 % | 0.001300 | 1.19 % | - |
| TCCC | u_tgt_ccc | 99.00 % | 99.00 % | 0.001142 | 1.04 % | - |
| CBIT | u_ctrl_bit | 99.00 % | 99.00 % | 0.000981 | 0.90 % | - |
| Q_CMD | fifo_cmd control | 99.00 % | 99.00 % | 0.000855 | 0.78 % | - |
| Q_MSG | fifo_tgt_msg control | 99.00 % | 99.00 % | 0.000833 | 0.76 % | - |
| TCDC | u_tgt_cdc | 99.00 % | 99.00 % | 0.000723 | 0.66 % | - |
| Q_IBI | fifo_ibi control | 99.00 % | 99.00 % | 0.000606 | 0.55 % | - |
| Q_TX | fifo_tx control | 99.00 % | 99.00 % | 0.000554 | 0.50 % | - |
| Q_RX | fifo_rx control | 99.00 % | 99.00 % | 0.000554 | 0.50 % | - |
| Q_TTX | fifo_tgt_tx control | 99.00 % | 99.00 % | 0.000554 | 0.50 % | - |
| Q_TRX | fifo_tgt_rx control | 99.00 % | 99.00 % | 0.000554 | 0.50 % | - |
| Q_RESP | fifo_resp control | 99.00 % | 99.00 % | 0.000510 | 0.46 % | - |
| S_APB | u_sfty_mon code units | 100.00 % | - | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_ECC | queue encoders, decoders | 100.00 % | - | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_CSR | u_csr_copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_LCK | u_sfty_dcls | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_MON | u_sfty_mon | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_TLK | u_tgt_core_copy | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |
| S_CKB | u_sfty_tgt | 100.00 % | 100.00 % | 0.000000 | 0.00 % | mechanism, counted in the LFM |

### Sensitivity of the verdict (CFG-D)

Verdict of CFG-D with other inputs:

| Changed input | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Weakest goal | Verdict |
|---|---|---|---|---|---|---|
| As modelled | 99.63 % | 99.44 % | 95.86 % | 0.0916 | SG-01 | PASS |
| Equal shares for all failure modes of a block | 99.55 % | 99.47 % | 96.15 % | 0.0864 | SG-01 | PASS |
| No safe faults | 99.63 % | 99.44 % | 95.86 % | 0.0916 | SG-01 | PASS |
| All base failure rates doubled | 99.63 % | 99.44 % | 95.86 % | 0.1831 | SG-01 | PASS |

Coverage of one mechanism that may be lost, as a fraction of its value, while every gate still passes. A mechanism that decides the verdict needs evidence first:

| Mechanism | Name | Coverage that may be lost | Meaning | Coverage method |
|---|---|---|---|---|
| SM-05 | Queue ECC with word index | 1.02 % | DECIDES THE VERDICT | not stated |
| SM-04B | Register copy | 6.10 % | DECIDES THE VERDICT | not stated |
| SM-06 | Lockstep of the controller logic | 6.88 % | DECIDES THE VERDICT | not stated |
| SM-14 | SoC LBIST and MBIST | 17.35 % | - | not stated |
| SM-03 | APB code | 18.75 % | - | not stated |
| SM-07 | Lockstep of the target core | 24.36 % | - | not stated |
| SM-08B | Target bus checker, full | 49.07 % | - | not stated |
| SM-01 | Bus protocol checks | none is needed | - | not stated |
| SM-02 | Bus time-outs | none is needed | - | not stated |
| SM-09 | Pad monitor | none is needed | - | not stated |
| SM-10 | Progress watchdog | none is needed | - | not stated |
| SM-11 | Alarm collector and safe state | none is needed | - | not stated |
| SM-12 | SoC clock monitor | none is needed | - | not stated |
| SM-13 | SoC reset monitor | none is needed | - | not stated |

### Base failure rates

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

## 9. Safety score of each configuration

`CFG-BL` leaves out the lockstep of the controller logic only. It fails the ASIL B gates in 6 of the six queue builds. `CFG-RTL` shows the build with all mechanisms of the IP switched off.

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Weakest goal | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-NONE | No mechanism | 20.82 % | 12.27 % | 100.00 % | 9.1019 | 0.00 % | 33.6 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | SG-01 | FM-051 | - | same |
| CFG-RTL | Mechanisms off | 22.80 % | 13.17 % | 99.13 % | 9.0029 | 0.00 % | 43.7 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | SG-01 | FM-051 | SM-12, SM-13, SM-14 | FAIL (estimate), 43.7 |
| CFG-BL | B set without lockstep | 89.58 % | 89.15 % | 96.60 % | 1.0771 | 45.79 % | 70.6 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | SG-04 | FM-099 | SM-12, SM-13, SM-14 | FAIL (estimate), 58.4 |
| CFG-B | ASIL B set | 97.87 % | 96.79 % | 95.83 % | 0.3525 | 108.76 % | 78.6 | FAIL (estimate) | SPFM permanent, SPFM transient | SG-03 | FM-148 | SM-12, SM-13, SM-14 | FAIL (estimate), 63.2 |
| CFG-D | ASIL D set | 99.63 % | 99.44 % | 95.86 % | 0.0916 | 116.44 % | 98.6 | PASS (estimate) | - | SG-01 | FM-051 | SM-12, SM-13, SM-14 | FAIL (estimate), 83.9 |

> **Note:** Mechanisms under `At integration` are implemented outside this element, by the integrator, and are credited in the metrics, score and verdict. The credit is valid only when the integrator fulfils the named Assumption of Use; `Element alone` shows the result without it. Their hardware, failure rate and area are not in this FMEDA.

| ID | Mechanism at integration | Assumption of Use | Text |
|---|---|---|---|
| SM-12 | SoC clock monitor | AOU-06 | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| SM-13 | SoC reset monitor | AOU-07 | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| SM-14 | SoC LBIST and MBIST | AOU-08 | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |

A configuration passes only when every gate passes. The score ranks configurations and never offsets a failed gate.

| Config | Mechanisms | Note |
|---|---|---|
| CFG-NONE | none | reference point |
| CFG-RTL | SM-01, SM-02, SM-12, SM-13, SM-14 | behavior of PARA_ASIL_TARGET = 0 with the SoC monitors, on the size of this build |
| CFG-BL | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | shows what the lockstep buys |
| CFG-B | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 1 |
| CFG-D | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | PARA_ASIL_TARGET = 2 |

### Least hardware for ASIL D

Designs that reach every gate:

| Design | Aim | Mechanisms | Area | Latency (cycles) | Unused allowance | Weakest goal | Verdict | Proof |
|---|---|---|---|---|---|---|---|---|
| Selected: CFG-D | choice of the user | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | 116.44 % | 0 | 44.04 % | SG-01 | PASS | - |
| Smallest area | least added area that passes | SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-11, SM-14 | 116.44 % | 0 | 15.88 % | SG-03 | PASS | proven minimum |
| Balanced | least added area that keeps 25 % of every allowance unused | SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-11, SM-13, SM-14 | 116.44 % | 0 | 40.86 % | SG-01 | PASS | proven minimum |
| Largest margin | largest margin that was found | SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08A, SM-08B, SM-09, SM-11, SM-13, SM-14 | 119.37 % | 0 | 44.95 % | SG-01 | PASS | best found |

The search obeys every gate of every goal, the fault tolerant time, the alarm path, `requires` and `excludes`, the measures against dependent failures, and the limits in `optimize`. It cannot know a reason that is missing in the model: a mechanism that serves availability, debug or a customer requirement belongs in `optimize.must`.

What each mechanism of CFG-D buys:

| Mechanism | Name | Added kgate | Latency (cycles) | Power | Verification effort | Residual FIT it removes | FIT per kgate | What fails without it |
|---|---|---|---|---|---|---|---|---|
| SM-06 | Lockstep of the controller logic | 141.93 | - | - | - | 1.326813 | 0.009349 | SPFM permanent, SPFM transient |
| SM-04B | Register copy | 54.82 | - | - | - | 0.282028 | 0.005144 | SPFM permanent, SPFM transient |
| SM-05 | Queue ECC with word index | 31.37 | - | - | - | 6.771283 | 0.215880 | SPFM permanent, SPFM transient, PMHF |
| SM-08B | Target bus checker, full | 14.30 | - | - | - | 0.236800 | 0.016561 | SPFM permanent, SPFM transient |
| SM-07 | Lockstep of the target core | 9.60 | - | - | - | 0.293599 | 0.030574 | SPFM permanent, SPFM transient |
| SM-11 | Alarm collector and safe state | 5.96 | - | - | - | 0.000000 | 0.000000 | alarm path |
| SM-03 | APB code | 4.46 | - | - | - | 0.282885 | 0.063470 | SPFM permanent, SPFM transient |
| SM-01 | Bus protocol checks | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-02 | Bus time-outs | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-09 | Pad monitor | 0.00 | - | - | - | 0.013477 | no gates | NOT NEEDED by a gate |
| SM-10 | Progress watchdog | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-12 | SoC clock monitor | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-13 | SoC reset monitor | 0.00 | - | - | - | 0.000000 | no gates | NOT NEEDED by a gate |
| SM-14 | SoC LBIST and MBIST | 0.00 | - | - | - | 0.000000 | no gates | LFM |

## 10. Verification and fault injection plan

Every coverage value has to be confirmed by a fault injection campaign. The start-up test of each mechanism has to run in simulation before it is written as software.

| ID | Target | Fault model | Level | Mechanism | Faults / fault list | Faults needed | Confidence | Workload | Observation points | Diagnostic points | Window (ms) | Pass criterion | Measured coverage |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| FI-01 | APB code, address and data | bit flip and stuck-at | - | SM-03 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-02 | register block and its copy | bit flip and stuck-at | - | SM-04B | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-03 | queue words and pointers | one and two bit flips, wrong index | - | SM-05 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-04 | host, queue control, controller engines | bit flip and stuck-at | - | SM-06 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-05 | core-clock part of u_tgt_core | bit flip and stuck-at | - | SM-07 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-06 | u_tgt_sdr, SCL side of u_tgt_core | bit flip and stuck-at | - | SM-08A | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-07 | u_tgt_sdr, u_tgt_ccc, u_tgt_hdr | bit flip and stuck-at | - | SM-08B | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-08 | u_pad output stage and line shorts | stuck-at, short to ground | - | SM-09 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-09 | state machines | state held | - | SM-10 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |
| FI-10 | alarm rails | stuck-at | - | SM-11 | - / - | - | - | - | - | - | - | alarm within FDTI and measured coverage not below the FMEDA value | not run |

The coverage counts detected faults against all dangerous faults; safe faults are left out. The model may claim at most the lower bound.

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All FIT values are placeholders and all sizes are estimates from the RTL text. | foundry contact, synthesis | absolute PMHF cannot be used for sign-off |
| OI-02 | All coverages of this model come from the coverage classes. The fault injection campaign of 2026-12-30 on the RTL gives for 435 faults of the ASIL D set: 100.0 % (95 % interval 98 to 100 %), no dangerous fault (verification/logs/fault_campaign.md). The sample is too small to confirm the value of a single mechanism, and gates, library cells and memories have no fault runs. | verification | SPFM and LFM can change |
| OI-04 | i3c_tm_str.limit = 0 switches the stretch time-out off, and its reset value of 25 000 us is longer than the 10 ms FTTI of SG-01, SG-02 and SG-04. | integrator | SM-02 is credited for SG-03 only; SM-10 covers a blocked bus in all builds with safety mechanisms |
| OI-05 | The interrupt force bits set the event bits directly. | software | they test the interrupt path only, not a detector |
| OI-06 | SM-08A, SM-08B and SM-09 sample the bus with the core clock, so the target role needs the core clock range of the controller role (200 MHz or more for 12.5 MHz I3C). | integrator | without the core clock the target path is unprotected |
| OI-07 | Failure mode shares are engineering estimates; no safe fraction is claimed. | safety engineer | distribution inside a block |
| OI-08 | In the ASIL B set these failure modes of the target role have no mechanism: addresses, settings and replies of u_tgt_ccc (with the identity sent in ENTDAA), and words, length and status of a message, addresses and timers of u_tgt_core. Faults 693, 705 and 762 of the fault injection campaign show it: a wrong identity and a length that is 8 bytes too small, both without an alarm. | designer, integrator | accepted by the user on 2026-12-29 without an RTL change; a product that uses the target role takes PARA_ASIL_TARGET = 2 (REC-11). With PARA_ASIL_TARGET = 1 the system needs the measures of HDS section 18.8 |
| OI-09 | The register i3c_sfty_ctrl.wdg allows a limit above 4 ms (up to 7.0 ms at 600 MHz, more at a lower clock). | integrator | software has to set the limit to at most 4 ms before the lock; the hardware does not limit it |
| OI-10 | A transient fault that changes a state in one lockstep copy leaves a lasting difference. | software | the alarm clears only after a reset of the IP |
| OI-11 | The bus checker of the target gives up on HDR messages whose bits it cannot sample safely. In block simulation it lost 20 to 55 messages of the HDR test at a core clock of 200 to 240 MHz and 3 at 600 MHz. | safety analysis | the coverage of SM-08B for HDR holds near 600 MHz only; fault injection has to give the value for a lower clock |
| OI-12 | The margin of the SPFM for transient faults is small: 99.10 % against 99 % for ASIL D with RAM queues of the largest depth. | safety analysis | repeat the calculation with synthesis sizes and foundry failure rates |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-D.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | APB transfers, the register crossing and the read multiplexer have no check. | Add SM-03 with code ports on the top. | SM-03 | u_csr | not visible in the metrics | Software reads back every setting and adds a CRC to the queue data; medium coverage at most. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-02 | must | Settings registers are not checked after the write. | Add SM-04B for both levels. It replaces the signature SM-04A of the first proposal. | SM-04B | u_csr | not visible in the metrics | Periodic software readback within half of the FTTI; costs bus time. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-03 | must | Queue words have no parity or ECC, as flops and as RAM; a wrong index is not seen. | Add SM-05 with the word index in the code. | SM-05 | u_i3c_mem (cmd), u_i3c_mem (resp), u_i3c_mem (ibi), u_i3c_mem (tx), u_i3c_mem (rx), u_i3c_mem (tgt_tx), u_i3c_mem (tgt_rx), u_i3c_mem (tgt_msg) | not visible in the metrics | Parity: detects an odd number of wrong bits only. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-04 | must | Host, queue control and controller engines have no redundancy. | Add SM-06 on the core clock, synchronizers outside. | SM-06 | u_host own logic, u_ctrl_cmd, u_ctrl_bit, u_ctrl_hdr, fifo_cmd control, fifo_resp control, fifo_ibi control, fifo_tx control, fifo_rx control, fifo_tgt_tx control, fifo_tgt_rx control, fifo_tgt_msg control | not visible in the metrics | Monitors without a copy: CFG-BL shows the result. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-05 | must | u_tgt_core holds core-clock and SCL logic in one module, so it cannot run in lockstep. | ASIL D: split the SCL part into a module of its own, then add SM-07. | SM-07 | u_tgt_core | not visible in the metrics | Keep the module and accept the coverage of SM-08B and SM-10 only. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-06 | must | The target engines in the SCL domain have only protocol checks. | Add SM-08A for ASIL B and SM-08B for ASIL D. | SM-08A, SM-08B | u_tgt_sdr, u_tgt_ccc, u_tgt_hdr, u_tgt_core | 0.0916 -> 0.0916 FIT, score 98.6 -> 98.4, area 119.37 % | Lockstep in the SCL domain; not possible for the event detector, which uses SDA as a clock. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-07 | must | Nothing compares the driven with the seen bus level on an I3C bus, and nothing releases a line that is driven wrongly. | Add SM-09. | SM-09 | u_pad | not visible in the metrics | Monitor in the pad ring of the SoC. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-08 | must | The stretch time-out can be switched off, its reset value is 25 ms, and the target role has no time-out. | Add SM-10 with a lock; keep SM-02 as a functional time-out. | SM-10, SM-02 | u_ctrl_cmd, u_ctrl_bit, u_tgt_core | not visible in the metrics | Software timer for every transfer. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-09 | must | There is no safety alarm output and no common safe state. | Add SM-11 with a two-rail output. | SM-11 | u_host own logic | not visible in the metrics | Use the functional interrupts; they share the logic that they report on. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-10 | should | Software cannot test the parity and CRC checkers in silicon. | Add an inversion of one received check bit in front of each checker. | SM-01 | u_tgt_sdr, u_tgt_hdr, u_ctrl_hdr | not visible in the metrics | Test with a second device that sends a wrong check bit. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |
| REC-11 | should | The ASIL B set has no mechanism for the dynamic address, the settings and the replies of the target command codes, or for the timers of u_tgt_core. The gates pass with these faults counted as residual. | For a product that uses the target role at ASIL B, take SM-08B in place of SM-08A for u_tgt_ccc, and add SM-07 for u_tgt_core. | SM-08B, SM-07 | u_tgt_ccc, u_tgt_core | not visible in the metrics | The controller reads the target status and address back periodically over the bus. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | done |

### Effect of further mechanisms

Start: CFG-D ASIL D set

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 99.63 % | 99.44 % | 95.86 % | 0.0916 | 116.44 % | 98.6 | none |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-08A | Target bus checker, SDR | 99.63 % | 99.44 % | 95.82 % | 0.0916 | 119.37 % | 98.4 | none |

CFG-D reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-051 | u_i3c_mem (tx) | transient | bit of a stored word changes | 99.00 % | 0.010774 |
| FM-061 | u_i3c_mem (rx) | transient | bit of a stored word changes | 99.00 % | 0.010774 |
| FM-071 | u_i3c_mem (tgt_tx) | transient | bit of a stored word changes | 99.00 % | 0.010774 |
| FM-081 | u_i3c_mem (tgt_rx) | transient | bit of a stored word changes | 99.00 % | 0.010774 |
| FM-021 | u_i3c_mem (cmd) | transient | bit of a stored word changes | 99.00 % | 0.005202 |
| FM-041 | u_i3c_mem (ibi) | transient | bit of a stored word changes | 99.00 % | 0.002890 |
| FM-031 | u_i3c_mem (resp) | transient | bit of a stored word changes | 99.00 % | 0.002818 |
| FM-091 | u_i3c_mem (tgt_msg) | transient | bit of a stored word changes | 99.00 % | 0.002754 |

## 13. Systematic faults and freedom from interference

Random hardware metrics say nothing about design errors. These activities control them:

| Activity | Status | Evidence or reason | Owner |
|---|---|---|---|
| Requirements are traced to design and tests | NOT STATED | - | - |
| Robust design principles are kept: synchronous, modular, defined after reset | NOT STATED | - | - |
| RTL coding rules are checked | NOT STATED | - | - |
| Lint is clean or every finding is explained | NOT STATED | - | - |
| Clock domain crossings are reviewed | NOT STATED | - | - |
| Reset domain crossings are reviewed | NOT STATED | - | - |
| Third-party macros are validated and used within their constraints | NOT STATED | - | - |
| Functional verification covers every requirement | NOT STATED | - | - |
| Code and functional coverage are closed | NOT STATED | - | - |
| Timing constraints and timing are reviewed | NOT STATED | - | - |
| Netlist is equivalent to the RTL, safety logic is not optimised away | NOT STATED | - | - |
| Production test and its isolation in operation are reviewed | NOT STATED | - | - |
| Equivalence, timing and clock crossings are checked again after test insertion and after layout | NOT STATED | - | - |
| Physical independence is checked in the layout | NOT STATED | - | - |
| Voltage drop, electromigration and crosstalk are signed off | NOT STATED | - | - |
| Design rules and layout against schematic are clean | NOT STATED | - | - |
| Manufacturing test coverage and screening of early failures are defined | NOT STATED | - | - |
| Characterisation, error injection and qualification are done on silicon | NOT STATED | - | - |
| Versions of specification, RTL, model and evidence are recorded | NOT STATED | - | - |
| Confidence in the tools is assessed | NOT STATED | - | - |

## 14. Abbreviations

| Term | Meaning |
|---|---|
| ASIL | Automotive Safety Integrity Level |
| SM | Safety Mechanism |
| SG | Safety Goal |
| FSR / TSR / HSR | Functional / Technical / Hardware Safety Requirement |
| SEooC | Safety Element out of Context |
| FTTI | Fault Tolerant Time Interval |
| FDTI / FRTI | Fault Detection / Fault Reaction Time Interval |
| DC | Diagnostic Coverage |
| SPFM / LFM | Single-Point / Latent Fault Metric |
| PMHF | Probabilistic Metric for random Hardware Failures |
| FIT | Failures In Time, 1 per 1e9 hours |
| DFA | Dependent Failure Analysis |
| FMEDA | Failure Modes, Effects and Diagnostic Analysis |
| APB | Advanced Peripheral Bus |
| CCC | Common Command Code |
| CDC | Clock Domain Crossing |
| CRC | Cyclic Redundancy Check |
| CSR | Control and Status Register |
| DCLS | Dual-Core Lockstep: a second copy with a comparator |
| DMA | Direct Memory Access |
| ECC | Error Correcting Code |
| FIFO | First In First Out queue |
| HDR | High Data Rate mode of I3C |
| HDR-BT | HDR Bulk Transport |
| HDR-DDR | HDR Double Data Rate |
| IBI | In-Band Interrupt |
| SCL | Serial Clock line |
| SDA | Serial Data line |
| SDR | Single Data Rate mode of I3C |
| SECDED | Single Error Correction, Double Error Detection |
