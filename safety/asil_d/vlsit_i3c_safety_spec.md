# VLSIT_I3C Safety Specification

| Item | Value |
|---|---|
| Version / date | 0.1 / 2026-12-27 |
| Target | ASIL D |
| Source specification | VLSIT_I3C_CONTROLLER_HDS v0.5 and the RTL of 031_I3C_Controller |
| Development | Safety Element out of Context |
| Selected configuration | CFG-D ASIL D set |
| Result | PASS (estimate), score 100.0 |
| Credited mechanisms at integration | SM-12, SM-13, SM-14 |
| Evidence level | ESTIMATE |
| Diagrams | vlsit_i3c_safety.drawio |
| FMEDA workbook | vlsit_i3c_fmeda.xlsx |

> This document supports an ISO 26262:2018 safety case. It is not a certificate, a confirmation review or a functional safety assessment. Failure rates or coverages are assumptions, so the verdict compares configurations and is not sign-off evidence.

## Tóm tắt tiếng Việt (Vietnamese summary)

**Kết quả là ước tính (ESTIMATE), không phải chứng nhận.** FIT là giá trị giữ chỗ, kích thước ước tính từ RTL, độ phủ lấy theo mức điển hình và chưa có chiến dịch tiêm lỗi.

- RTL hiện tại (`CFG-RTL`) không đạt ASIL B và không đạt ASIL D: SPFM chỉ vài phần trăm vì hàng đợi, thanh ghi và FSM không có bảo vệ.
- Bộ ASIL D (`CFG-D`) đạt mọi ngưỡng ASIL D ở cả sáu cấu hình hàng đợi (flop hoặc RAM, độ sâu nhỏ nhất, mặc định, lớn nhất). Biên của SPFM mỏng: thấp nhất 99,22 % so với ngưỡng 99 %.
- Kết quả đạt có tính cả ba cơ chế do SoC thực hiện: giám sát clock (SM-12), giám sát reset (SM-13), LBIST/MBIST (SM-14). Xem AOU-06, AOU-07, AOU-08. Khi không tính chúng, bộ D không đạt vì thiếu LFM; bộ B cũng không đạt ở độ sâu nhỏ nhất.
- Rủi ro chính: các cơ chế SM-03 đến SM-11 chưa có trong RTL; dữ liệu SDR đọc về và I2C cần phần mềm bảo vệ đầu cuối; ở bộ B, địa chỉ động, cài đặt và trả lời của lệnh CCC phía target chưa có cơ chế nào (OI-08, REC-11); vai trò target cần clock lõi chạy đủ nhanh để SM-08 và SM-09 lấy mẫu bus.

## 1. Scope and element description

The element is `m_i3c_top` with both roles, all HDR modes, handoff and Hot-Join built in. It is analysed as a Safety Element out of Context. The RTL was only read. The size of each block comes from a scan of the RTL text with the synthesis branch selected.

The queues can be built from flops or RAM, with a depth parameter. This model uses the default build (flops, depth 16 and 64). Section FMEDA lists the result for the other builds. The storage of the target messages and the crossing FIFOs are always flops.

This analysis describes the RTL below `m_i3c_top` (84 files, inventory `m_i3c_top_rtl_inventory.json`). Blocks, sizes and mechanisms come from the RTL; CFG-RTL is the design as built.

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
| LPARA_VERSION | 65536 |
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
| CSR | u_csr | TOP | APB slave, APB to core crossing, all registers and the read multiplexer | 53690 | 1633 | 0 | yes |
| CCMD | u_ctrl_cmd | TOP | controller command engine, IBI server, responses | 12147 | 617 | 0 | yes |
| CBIT | u_ctrl_bit | TOP | controller bit engine, bus timing, role state machine | 4531 | 178 | 0 | yes |
| CHDR | u_ctrl_hdr | TOP | controller HDR-DDR and HDR-BT engine with checksum | 6255 | 235 | 0 | yes |
| TSDR | u_tgt_sdr | TOP | target frame engine in the SCL domain, address match, SDA drive | 3085 | 122 | 0 | yes |
| TCCC | u_tgt_ccc | TOP | target command codes and dynamic addresses in the SCL domain | 4864 | 209 | 0 | yes |
| TCORE | u_tgt_core | TOP | target messages, requests, timers in the core domain; crossing FIFOs | 11125 | 837 | 0 | yes |
| THDR | u_tgt_hdr | TOP | target HDR-DDR and HDR-BT engine in the SCL domain | 5368 | 233 | 0 | yes |
| PAD | u_pad | TOP | pin synchronizers, SCL and SDA clock select, output stage | 515 | 37 | 0 | yes |
| HOST | u_host own logic | HOSTP | port decoder, thresholds, DMA, interrupts, device tables, HDR-BT start | 23864 | 1485 | 0 | yes |
| P_CMD | u_i3c_fifo_cmd | HOSTP | queue of command words | - | - | - | yes |
| Q_CMD | fifo_cmd control | P_CMD | pointers, level, flags and two-word prefetch: command words | 2126 | 147 | 0 | yes |
| M_CMD | u_i3c_mem (cmd) | P_CMD | storage: command words | 6568 | 1088 | 0 | yes |
| P_RESP | u_i3c_fifo_resp | HOSTP | queue of response words | - | - | - | yes |
| Q_RESP | fifo_resp control | P_RESP | pointers, level, flags and two-word prefetch: response words | 1281 | 83 | 0 | yes |
| M_RESP | u_i3c_mem (resp) | P_RESP | storage: response words | 3304 | 544 | 0 | yes |
| P_IBI | u_i3c_fifo_ibi | HOSTP | queue of in-band interrupt status and data | - | - | - | yes |
| Q_IBI | fifo_ibi control | P_IBI | pointers, level, flags and two-word prefetch: in-band interrupt status and data | 1570 | 101 | 0 | yes |
| M_IBI | u_i3c_mem (ibi) | P_IBI | storage: in-band interrupt status and data | 3406 | 561 | 0 | yes |
| P_TX | u_i3c_fifo_tx | HOSTP | queue of controller transmit data | - | - | - | yes |
| Q_TX | fifo_tx control | P_TX | pointers, level, flags and two-word prefetch: controller transmit data | 1419 | 89 | 0 | yes |
| M_TX | u_i3c_mem (tx) | P_TX | storage: controller transmit data | 12680 | 2080 | 0 | yes |
| P_RX | u_i3c_fifo_rx | HOSTP | queue of controller receive data | - | - | - | yes |
| Q_RX | fifo_rx control | P_RX | pointers, level, flags and two-word prefetch: controller receive data | 1419 | 89 | 0 | yes |
| M_RX | u_i3c_mem (rx) | P_RX | storage: controller receive data | 12680 | 2080 | 0 | yes |
| P_TTX | u_i3c_fifo_tgt_tx | HOSTP | queue of target transmit data | - | - | - | yes |
| Q_TTX | fifo_tgt_tx control | P_TTX | pointers, level, flags and two-word prefetch: target transmit data | 1419 | 89 | 0 | yes |
| M_TTX | u_i3c_mem (tgt_tx) | P_TTX | storage: target transmit data | 12680 | 2080 | 0 | yes |
| P_TRX | u_i3c_fifo_tgt_rx | HOSTP | queue of target receive data | - | - | - | yes |
| Q_TRX | fifo_tgt_rx control | P_TRX | pointers, level, flags and two-word prefetch: target receive data | 1419 | 89 | 0 | yes |
| M_TRX | u_i3c_mem (tgt_rx) | P_TRX | storage: target receive data | 12680 | 2080 | 0 | yes |
| P_MSG | u_i3c_fifo_tgt_msg | HOSTP | queue of target message entries | - | - | - | yes |
| Q_MSG | fifo_tgt_msg control | P_MSG | pointers, level, flags and two-word prefetch: target message entries | 2057 | 144 | 0 | yes |
| M_MSG | u_i3c_mem (tgt_msg) | P_MSG | storage: target message entries | 3496 | 576 | 0 | yes |
| SFTY | m_i3c_sfty (planned) | TOP | wrapper of the safety mechanisms | - | - | - | yes |
| S_APB | u_sfty_apb | SFTY | checks and generates the code of the APB channel | 3000 | 250 | 0 | yes |
| S_SIG | u_sfty_sig | SFTY | predicted signature of the settings and register scan | 3500 | 150 | 0 | yes |
| S_CSR | u_sfty_csr | SFTY | second register block on the core clock and comparator | 42952 | 1470 | 0 | yes |
| S_ECC | u_sfty_ecc | SFTY | encoders and decoders of the queue words | 2500 | 150 | 0 | yes |
| S_CODE | queue check bits | HOSTP | check bits beside the queue words | 14849 | 2440 | 0 | yes |
| S_LCK | u_sfty_dcls | SFTY | second copy of the core-clock controller logic, comparator | 65458 | 3681 | 0 | yes |
| S_TLK | u_sfty_tgt_dcls | SFTY | second copy of the core-clock part of u_tgt_core | 11014 | 829 | 0 | yes |
| S_CKA | u_sfty_tgt_chk (B) | SFTY | core-clock SDR and I2C frame checker | 10990 | 538 | 0 | yes |
| S_CKB | u_sfty_tgt_chk (D) | SFTY | core-clock frame, CCC, HDR and request checker | 16317 | 764 | 0 | yes |
| S_PAD | u_sfty_pad | SFTY | own synchronizers, compare of driven and seen level, release | 1500 | 120 | 0 | yes |
| S_WDG | u_sfty_wdg | SFTY | progress timers for transfers, requests and handoff | 1500 | 200 | 0 | yes |
| S_ALM | u_sfty_alm | SFTY | alarm status, two-rail output, safe state, injection control | 1500 | 120 | 0 | yes |

## 2. Assumptions and Assumptions of Use

| ID | Topic | Status | Assumption |
|---|---|---|---|
| AOU-01 | Goals | open | The integrator confirms SG-01 to SG-04, their ASIL, safe states and FTTI against the hazard analysis of the item. The IP detects and reports within the first half of the FTTI; the SoC reacts in the second half. |
| AOU-02 | Failure budget | open | The IP may use 10 % of the item target: 10 FIT for ASIL B and 1 FIT for ASIL D. All base failure rates are placeholders until the foundry supplies data. |
| AOU-03 | End-to-end protection | open | Software or the sensor protects SDR read data and I2C data on the bus by a CRC and a counter, because the bus standards define no check code for them. No credit is taken for it in the FMEDA. |
| AOU-04 | APB code | open | The SoC generates the code of APB address, control and write data, checks the code of the read data, and supervises PREADY with a time-out. |
| AOU-05 | Environment | open | The SoC monitors supply and temperature, and locks scan mode during operation. |
| AOU-06 | Clock monitor | open | The SoC detects a stopped or wrong i_clk_core and i_clk_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-07 | Reset monitor | open | The SoC detects a stuck or unintended i_rst_n_core and i_rst_n_apb within 0.11 ms with a coverage of at least 99 %, and tests the monitor at every power-up. |
| AOU-08 | Self-test | open | The SoC runs LBIST, and MBIST for a build with RAM queues, on the IP at every power-up with a stuck-at coverage of at least 90 %. |
| AOU-09 | Start-up test | open | Software runs the error injection of every mechanism at every power-up, sets the lock, and keeps the stretch limit between 1 and 4000 us. |
| AOU-10 | Alarm | open | The SoC evaluates both rails of the alarm output and reaches the safe state of the item within the second half of the FTTI. |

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
| HSR-04 | ASIL B: a predicted signature shall cover all settings registers. | D | TSR-02 | SM-04A | simulation with fault injection, review |
| HSR-05 | ASIL D: a second register block shall be compared with the first one. | D | TSR-02 | SM-04B | simulation with fault injection, review |
| HSR-06 | Each queue word and its index shall be covered by a SECDED code, for flop and RAM storage. | D | TSR-01 | SM-05 | simulation with fault injection, review |
| HSR-07 | u_host, the queue control and the three controller engines shall run in lockstep on the core clock. | D | TSR-03 | SM-06 | simulation with fault injection, review |
| HSR-08 | ASIL D: the core-clock part of the target core shall run in lockstep. | D | TSR-03 | SM-07 | simulation with fault injection, review |
| HSR-09 | ASIL B: a core-clock checker shall decode SDR and I2C frames and compare them with the target messages. | D | TSR-04 | SM-08A | simulation with fault injection, review |
| HSR-10 | ASIL D: the checker shall also cover command codes, HDR modes, requests and acknowledge bits. | D | TSR-04 | SM-08B | simulation with fault injection, review |
| HSR-11 | The pad monitor shall compare driven and seen levels with own synchronizers and release the lines. | D | TSR-05 | SM-09 | simulation with fault injection, review |
| HSR-12 | The watchdog shall not be switched off after the lock, and its limit shall not exceed 4 ms. | D | TSR-06 | SM-10 | simulation with fault injection, review |
| HSR-13 | The alarm output shall use two rails of opposite value. | D | TSR-07 | SM-11 | simulation with fault injection, review |
| HSR-14 | Each listed mechanism shall have an error injection in front of its detector, with key, one-shot control and armed status; SM-02 uses its limit register. | D | TSR-08 | SM-02, SM-03, SM-04A, SM-04B, SM-05, SM-06, SM-07, SM-08A, SM-08B, SM-09, SM-10, SM-11 | simulation of the start-up test for each mechanism, review |

## 6. Safety mechanisms

The set for ASIL B uses SM-04A and SM-08A. The set for ASIL D replaces them by SM-04B and SM-08B and adds SM-07. All other mechanisms are the same.

The lockstep covers only logic of the core clock, with the synchronizers outside. The SCL and SDA domain is covered by a second, independent decoder that samples the bus with the core clock.

Mechanisms that exist today: SM-01 is complete, but software cannot test it in silicon. SM-02 is partial.

| ID | Name | Type | Principle | Alarm | DC RF | DC latent | FDTI + FRTI (ms) | FTTI (ms) | Coverage basis | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | information redundancy | Odd parity of target write bytes, parity and CRC-5, CRC-16 or CRC-32 of the HDR modes, checked by the receiving engine. | i3c_t_irq_raw parity and CRC bits, response error code | 60.00 % | 60.00 % | 0.11 | 10 | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | literature |
| SM-02 | Bus time-outs | time-out | Stall timer of the controller and stretch timer of an I2C bus end the transfer. Software sets both limits. | i3c_irq_raw.str_to, response error 0x6 or 0x8 | 60.00 % | 60.00 % | 25.01 | 50 | ISO 26262-5 Annex D, low class; user to confirm in the own copy of the standard | literature |
| SM-03 | APB code | information redundancy | Error detecting code over address, control and data between the SoC and the registers. Each read source supplies its own code, which passes a separate read multiplexer. | alm_apb | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-04A | Register signature | information redundancy | Signature predicted from the checked write address and data, compared with a scan over the settings registers. | alm_sig | 90.00 % | 90.00 % | 0.06 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-04B | Register copy | hardware redundancy | Second register block on the core clock with an own request crossing. The settings are compared all the time, status bits after a short filter. | alm_csr | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-05 | Queue ECC with word index | information redundancy | SECDED code over each queue word and its index. The word is encoded before the write and checked at the user of the word; it holds for flop and RAM storage. | alm_ecc, corrected-error counter | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-06 | Lockstep of the controller logic | hardware redundancy | Delayed copy of u_host, the queue control, u_ctrl_cmd, u_ctrl_bit and u_ctrl_hdr. All inputs and outputs belong to the core clock; synchronizers stay outside. | alm_lck | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-07 | Lockstep of the target core | hardware redundancy | Delayed copy of the core-clock part of u_tgt_core. The part in the SCL domain moves to a module of its own first. | alm_tlk | 99.00 % | 99.00 % | 0.011 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard | literature |
| SM-08A | Target bus checker, SDR | diverse redundancy | Samples SCL and SDA with the core clock, decodes SDR and I2C frames again and compares address, direction, data and length with the target messages. | alm_chk | 90.00 % | 90.00 % | 0.51 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-08B | Target bus checker, full | diverse redundancy | As SM-08A, and also command codes, dynamic addresses, HDR modes, requests and acknowledge bits. | alm_chk | 99.00 % | 99.00 % | 0.51 | 10 | ISO 26262-5 Annex D, high class; user to confirm in the own copy of the standard; an independent second decoder with compare | literature |
| SM-09 | Pad monitor | monitoring | Own synchronizers read SCL and SDA back, compare them with the driven level and detect a drive outside the active role. An alarm releases both lines. | alm_pad | 90.00 % | 90.00 % | 0.02 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
| SM-10 | Progress watchdog | time-out | Timers restart at each byte or event of a transfer, request and handoff. The lock keeps them on, with a limit of at most 4 ms. | alm_wdg | 90.00 % | 90.00 % | 4.01 | 10 | ISO 26262-5 Annex D, medium class; user to confirm in the own copy of the standard | literature |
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

### Error injection for software tests in silicon

Software uses these controls on the real chip to prove that each mechanism still detects an error and that its alarm arrives. Scope `detector`: the error enters before the check. Scope `alarm`: only the alarm is forced, so the detector stays untested.

| ID | Mechanism | State | Scope | Software control | Injected error | Expected reaction | Return to normal | Guard against unintended use | Hardware, evidence or reason |
|---|---|---|---|---|---|---|---|---|---|
| SM-01 | Bus protocol checks | absent | - | - | - | - | - | - | - |
| SM-02 | Bus time-outs | implemented | detector | i3c_tm_stall.limit | short limit, then a write command with an empty transmit queue; the stall timer itself expires | response error 0x6 and the transfer error interrupt | software writes the normal limit and resets the data queue | needs a software command on a bus that is reserved for the test; a wrong limit ends a transfer with an error, so it is always indicated | m_i3c_ctrl_cmd.sv:195, m_i3c_ctrl_cmd.sv:1076 |
| SM-03 | APB code | planned | detector | SFTY_INJ.apb | inverts one code bit before the checker | alm_apb status and the alarm output | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_apb; control register in u_sfty_alm |
| SM-04A | Register signature | planned | detector | SFTY_INJ.sig | inverts one bit of the predicted signature | alm_sig within one scan | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_sig; control register in u_sfty_alm |
| SM-04B | Register copy | planned | detector | SFTY_INJ.csr | inverts one bit of the copy before the comparator | alm_csr | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_csr; control register in u_sfty_alm |
| SM-05 | Queue ECC with word index | planned | detector | SFTY_INJ.ecc, SFTY_INJ.ecc_bits | flips one or two bits of the code word between encoder and storage | one bit: corrected and counted; two bits: alm_ecc | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_ecc; control register in u_sfty_alm |
| SM-06 | Lockstep of the controller logic | planned | detector | SFTY_INJ.lck, SFTY_INJ.lck_grp | inverts one comparator input of the selected signal group | alm_lck | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_dcls; control register in u_sfty_alm |
| SM-07 | Lockstep of the target core | planned | detector | SFTY_INJ.tlk | inverts one comparator input | alm_tlk | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_tgt_dcls; control register in u_sfty_alm |
| SM-08A | Target bus checker, SDR | planned | detector | SFTY_INJ.chk | inverts one bit of the decoded byte before the compare | alm_chk at the next target message | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_tgt_chk; control register in u_sfty_alm |
| SM-08B | Target bus checker, full | planned | detector | SFTY_INJ.chk, SFTY_INJ.chk_grp | inverts one bit of the selected result before the compare | alm_chk at the next target message | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_tgt_chk; control register in u_sfty_alm |
| SM-09 | Pad monitor | planned | detector | SFTY_INJ.pad | inverts the expected level before the compare | alm_pad and release of both lines | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_pad; control register in u_sfty_alm |
| SM-10 | Progress watchdog | planned | detector | SFTY_INJ.wdg | holds the progress event back before the timer | alm_wdg within the limit | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_wdg; control register in u_sfty_alm |
| SM-11 | Alarm collector and safe state | planned | detector | each bit of SFTY_INJ in turn | an error in front of each detector, one after the other | one status bit and one alarm for each | the control clears itself after one injected error; software clears the status bit | accepted only after the unlock key, with the bus free and no command waiting; one-shot, clears itself; the armed bit is readable, and an unintended injection raises the alarm of the mechanism itself (see the rows of u_sfty_alm) | gates in u_sfty_alm; control register in u_sfty_alm |
| SM-12 | SoC clock monitor | by the integrator | - | - | - | SoC clock alarm | - | - | AOU-06 |
| SM-13 | SoC reset monitor | by the integrator | - | - | - | SoC reset alarm | - | - | AOU-07 |
| SM-14 | SoC LBIST and MBIST | by the integrator | - | - | - | SoC self-test result | - | - | AOU-08 |

Software test sequence, for each row: bring the element into the state that the guard requires, clear the status, activate the control, wait for the expected reaction within FDTI + FRTI, then return to normal and check that no alarm is left. A missing reaction is a failure of the mechanism.

| ID | Activate | Check | Return to normal |
|---|---|---|---|
| SM-02 | i3c_tm_stall.limit | response error 0x6 and the transfer error interrupt | software writes the normal limit and resets the data queue |
| SM-03 | SFTY_INJ.apb | alm_apb status and the alarm output | the control clears itself after one injected error; software clears the status bit |
| SM-04A | SFTY_INJ.sig | alm_sig within one scan | the control clears itself after one injected error; software clears the status bit |
| SM-04B | SFTY_INJ.csr | alm_csr | the control clears itself after one injected error; software clears the status bit |
| SM-05 | SFTY_INJ.ecc, SFTY_INJ.ecc_bits | one bit: corrected and counted; two bits: alm_ecc | the control clears itself after one injected error; software clears the status bit |
| SM-06 | SFTY_INJ.lck, SFTY_INJ.lck_grp | alm_lck | the control clears itself after one injected error; software clears the status bit |
| SM-07 | SFTY_INJ.tlk | alm_tlk | the control clears itself after one injected error; software clears the status bit |
| SM-08A | SFTY_INJ.chk | alm_chk at the next target message | the control clears itself after one injected error; software clears the status bit |
| SM-08B | SFTY_INJ.chk, SFTY_INJ.chk_grp | alm_chk at the next target message | the control clears itself after one injected error; software clears the status bit |
| SM-09 | SFTY_INJ.pad | alm_pad and release of both lines | the control clears itself after one injected error; software clears the status bit |
| SM-10 | SFTY_INJ.wdg | alm_wdg within the limit | the control clears itself after one injected error; software clears the status bit |
| SM-11 | each bit of SFTY_INJ in turn | one status bit and one alarm for each | the control clears itself after one injected error; software clears the status bit |

### Mechanisms found in the RTL

| ID | Name | State in the RTL | Evidence | Note |
|---|---|---|---|---|
| SM-01 | Bus protocol checks | implemented | m_i3c_tgt_sdr.sv:603, m_i3c_ctrl_hdr.sv:470, m_i3c_tgt_core.sv:778 |  |
| SM-02 | Bus time-outs | partial | m_i3c_ctrl_cmd.sv:1076, m_i3c_ctrl_bit.sv:876 | The value 0 switches the stretch time-out off, the reset value of 25 ms is longer than the FTTI of SG-01, SG-02 and SG-04, and the target role has no time-out. |
| SM-03 | APB code | absent | - |  |
| SM-04A | Register signature | absent | - |  |
| SM-04B | Register copy | absent | - |  |
| SM-05 | Queue ECC with word index | absent | - |  |
| SM-06 | Lockstep of the controller logic | absent | - |  |
| SM-07 | Lockstep of the target core | absent | - |  |
| SM-08A | Target bus checker, SDR | absent | - |  |
| SM-08B | Target bus checker, full | absent | - |  |
| SM-09 | Pad monitor | absent | - |  |
| SM-10 | Progress watchdog | absent | - |  |
| SM-11 | Alarm collector and safe state | absent | - |  |
| SM-12 | SoC clock monitor | external | - |  |
| SM-13 | SoC reset monitor | external | - |  |
| SM-14 | SoC LBIST and MBIST | external | - |  |

### Answers to the mechanism candidates of the RTL scan

| ID | Answer |
|---|---|
| SC-001 | Rejected: reg_tmr_flag is a timer end flag (m_i3c_ctrl_bit.sv:239, 653), no redundancy. |
| SC-002 | Rejected: i_cfg_lock is the handoff lock time and LOCK a role state (m_i3c_ctrl_bit.sv:133, 157). |
| SC-003 | SM-01 |
| SC-004 | SM-01 |
| SC-005 | Rejected: sig_en is an interrupt signal enable (m_i3c_host.sv:166, 171). |
| SC-006 | Rejected as fault detection: forces interrupt bits (m_i3c_host.sv, o_we_irq_raw); tests only the interrupt path. |
| SC-007 | SM-01 |
| SC-008 | Rejected: w_flush_safe selects a safe moment for a FIFO flush (m_i3c_tgt_core.sv:418). |
| SC-009 | Rejected: w_chk_type is the kind of the pending request (m_i3c_tgt_core.sv:1052). |
| SC-010 | SM-01 |
| SC-011 | SM-01 |
| SC-012 | SM-01 |
| SC-013 | SM-01 |
| SC-014 | Rejected: crc32 selects the bus checksum, sig_en is an enable; the check itself is SM-01. |
| SC-015 | Same as SC-006. |
| SC-016 | Wires of the bus parity event; see SM-01. dat_da_par is the address parity bit that software writes. |
| SC-017 | Same as SC-002. |
| SC-018 | Same as SC-014. |
| SC-019 | Same as SC-006. |
| SC-020 | Same as SC-016. |
| SC-021 | Same as SC-002. |

### Protection of each block (CFG-D)

| Block | State | Protected by | Failure modes without a mechanism |
|---|---|---|---|
| m_i3c_top/u_csr | covered | SM-03, SM-04B, SM-10, SM-12, SM-13 | - |
| m_i3c_top/u_ctrl_cmd | covered | SM-02, SM-06, SM-10 | - |
| m_i3c_top/u_ctrl_bit | covered | SM-02, SM-06, SM-09, SM-10 | - |
| m_i3c_top/u_ctrl_hdr | covered | SM-01, SM-06, SM-10 | - |
| m_i3c_top/u_tgt_sdr | covered | SM-01, SM-08B, SM-09, SM-10 | - |
| m_i3c_top/u_tgt_ccc | covered | SM-08B, SM-10 | - |
| m_i3c_top/u_tgt_core | covered | SM-07, SM-08B, SM-10 | - |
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
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_apb | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_csr | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_ecc | safety mechanism | - | - |
| m_i3c_top/u_host/queue check bits | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_dcls | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_tgt_dcls | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_tgt_chk (D) | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_pad | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_wdg | safety mechanism | - | - |
| m_i3c_top/m_i3c_sfty (planned)/u_sfty_alm | safety mechanism | - | - |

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
| u_tgt_sdr | u_tgt_core | SM-08B |  |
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
| u_tgt_core | u_tgt_sdr | SM-08B |  |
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

| ID | Initiator | Elements | Coupling mechanism | Measure | Residual |
|---|---|---|---|---|---|
| DFI-01 | Common core clock | logic and copy of SM-06, SM-07 and SM-04B | one clock tree | delay between the copies, clock monitor of the SoC (SM-12) | low, when the clock tree of the copies is split |
| DFI-02 | Common core reset | logic and copy of SM-06, SM-07 and SM-04B | one reset net | separate reset synchronizers or buffers, reset monitor of the SoC (SM-13) | low |
| DFI-03 | Common supply and temperature | all redundant pairs | one supply | voltage and temperature monitor of the SoC (AOU-05) | integrator |
| DFI-04 | Placement | logic and copies | short or local event hits both | own placement regions with a distance rule | low, to be shown in layout |
| DFI-05 | Shared pin input | target engines and SM-08A, SM-08B, SM-09 | one SCL and SDA input buffer | own synchronizers from the pin on; the input buffer is a pad cell of the SoC | wrong level at the pin is seen by both |
| DFI-06 | Shared comparator and alarm | SM-06, SM-07, SM-04B, SM-11 | one comparator output | error injection at start-up, two-rail alarm | low |
| DFI-07 | Shared synchronizers | logic and copy of SM-06 | both copies get the same synchronized SCL and SDA | SM-09 reads the lines with own synchronizers | low |
| DFI-08 | Systematic error in RTL | logic and copies | same source code | development process, independent bus models of the verification; SM-08A and SM-08B are written independently | not removed by lockstep |
| DFI-09 | Scan logic | all | scan mode releases the pads and changes the clocks | scan mode locked in operation (AOU-05) | integrator |

## 8. FMEDA results

No safe fraction is claimed. Each failure mode counts in full. A fault of a mission block that a mechanism detects is reported, so it is not latent.

Result for each queue build, with the same model and the same inputs:

| Storage | Depth, command / data | Set | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Added area | Verdict |
|---|---|---|---|---|---|---|---|---|
| flop | 4 / 8 | ASIL B | 94.34 % | 95.39 % | 93.85 % | 0.3590 | 60.55 % | PASS (estimate) |
| flop | 16 / 64 | ASIL B | 95.40 % | 97.01 % | 94.62 % | 0.4040 | 50.95 % | PASS (estimate) |
| flop | 128 / 256 | ASIL B | 97.23 % | 98.43 % | 95.96 % | 0.6042 | 35.68 % | PASS (estimate) |
| RAM | 4 / 8 | ASIL B | 94.47 % | 95.39 % | 93.95 % | 0.3592 | 59.25 % | PASS (estimate) |
| RAM | 16 / 64 | ASIL B | 95.17 % | 97.26 % | 94.44 % | 0.4175 | 53.45 % | PASS (estimate) |
| RAM | 128 / 256 | ASIL B | 96.55 % | 98.59 % | 95.46 % | 0.6843 | 41.87 % | PASS (estimate) |
| flop | 4 / 8 | ASIL D | 99.43 % | 99.42 % | 94.46 % | 0.0513 | 97.41 % | PASS (estimate) |
| flop | 16 / 64 | ASIL D | 99.39 % | 99.33 % | 94.97 % | 0.0963 | 78.08 % | PASS (estimate) |
| flop | 128 / 256 | ASIL D | 99.30 % | 99.23 % | 96.01 % | 0.2965 | 48.24 % | PASS (estimate) |
| RAM | 4 / 8 | ASIL D | 99.43 % | 99.42 % | 94.52 % | 0.0514 | 94.87 % | PASS (estimate) |
| RAM | 16 / 64 | ASIL D | 99.40 % | 99.31 % | 94.85 % | 0.1097 | 82.92 % | PASS (estimate) |
| RAM | 128 / 256 | ASIL D | 99.33 % | 99.22 % | 95.60 % | 0.3765 | 60.12 % | PASS (estimate) |

At a small depth the unprotected share is larger, because the queues are smaller and the control logic keeps its size. At a large depth the queue storage dominates the residual rate.

Limits for ASIL D: SPFM >= 99 %, LFM >= 90 %, PMHF < 1 FIT (10 % share of the item target).

Selected configuration, failure modes ranked by residual failure rate:

| Row | Block | Type | Failure mode | Lambda (FIT) | DC RF | Residual (FIT) |
|---|---|---|---|---|---|---|
| FM-051 | M_TX | transient | bit of a stored word changes | 0.88400 | 99.00 % | 0.008840 |
| FM-061 | M_RX | transient | bit of a stored word changes | 0.88400 | 99.00 % | 0.008840 |
| FM-071 | M_TTX | transient | bit of a stored word changes | 0.88400 | 99.00 % | 0.008840 |
| FM-081 | M_TRX | transient | bit of a stored word changes | 0.88400 | 99.00 % | 0.008840 |
| FM-021 | M_CMD | transient | bit of a stored word changes | 0.46240 | 99.00 % | 0.004624 |
| FM-009 | CSR | transient | wrong read data | 0.24495 | 99.00 % | 0.002450 |
| FM-091 | M_MSG | transient | bit of a stored word changes | 0.24480 | 99.00 % | 0.002448 |
| FM-041 | M_IBI | transient | bit of a stored word changes | 0.23842 | 99.00 % | 0.002384 |
| FM-031 | M_RESP | transient | bit of a stored word changes | 0.23120 | 99.00 % | 0.002312 |
| FM-099 | HOST | transient | push or pop lost, repeated or unintended | 0.22275 | 99.00 % | 0.002228 |
| FM-149 | TCORE | transient | wrong word, length or status | 0.20925 | 99.00 % | 0.002093 |
| FM-007 | CSR | transient | stored setting changes | 0.20413 | 99.00 % | 0.002041 |
| FM-100 | HOST | transient | wrong device entry | 0.18563 | 99.00 % | 0.001856 |
| FM-158 | THDR | transient | SDA driven at a wrong time | 0.01747 | 90.00 % | 0.001747 |
| FM-008 | CSR | transient | write lost or to the wrong register | 0.16330 | 99.00 % | 0.001633 |

The complete tables are in the workbook.

## 9. Safety score of each configuration

`CFG-BL` leaves out the lockstep of the controller logic only. It fails the ASIL B gates in all six queue builds, so the lockstep is part of the ASIL B set.

| Config | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Verdict | Failed gates | Worst row | At integration | Element alone |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| CFG-NONE | No mechanism | 0.00 % | 0.00 % | 100.00 % | 9.1643 | 0.00 % | 33.6 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | FM-051 | - | same |
| CFG-RTL | As built | 3.55 % | 1.73 % | 90.00 % | 8.9976 | 0.00 % | 43.6 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | FM-051 | SM-12, SM-13, SM-14 | FAIL (estimate), 28.6 |
| CFG-BL | B set without lockstep | 76.94 % | 85.16 % | 94.45 % | 1.7060 | 19.12 % | 58.9 | FAIL (estimate) | SPFM permanent, SPFM transient, PMHF | FM-099 | SM-12, SM-13, SM-14 | FAIL (estimate), 46.7 |
| CFG-B | ASIL B set | 95.40 % | 97.01 % | 94.62 % | 0.4040 | 50.95 % | 76.5 | FAIL (estimate) | SPFM permanent, SPFM transient | FM-151 | SM-12, SM-13, SM-14 | FAIL (estimate), 61.5 |
| CFG-D | ASIL D set | 99.39 % | 99.33 % | 94.97 % | 0.0963 | 78.08 % | 100.0 | PASS (estimate) | - | FM-051 | SM-12, SM-13, SM-14 | FAIL (estimate), 84.5 |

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
| CFG-RTL | SM-01, SM-02, SM-12, SM-13, SM-14 | RTL of today with the SoC monitors |
| CFG-BL | SM-01, SM-02, SM-03, SM-04A, SM-05, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | shows what the lockstep buys |
| CFG-B | SM-01, SM-02, SM-03, SM-04A, SM-05, SM-06, SM-08A, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | proposed for PARA_ASIL_TARGET = ASIL B |
| CFG-D | SM-01, SM-02, SM-03, SM-04B, SM-05, SM-06, SM-07, SM-08B, SM-09, SM-10, SM-11, SM-12, SM-13, SM-14 | proposed for PARA_ASIL_TARGET = ASIL D |

## 10. Verification and fault injection plan

Every coverage value has to be confirmed by a fault injection campaign. The start-up test of each mechanism has to run in simulation before it is written as software.

| ID | Target | Fault model | Mechanism | Pass criterion |
|---|---|---|---|---|
| FI-01 | APB code, address and data | bit flip and stuck-at | SM-03 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-02 | settings registers and write decoder | bit flip and stuck-at | SM-04A | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-03 | register block and its copy | bit flip and stuck-at | SM-04B | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-04 | queue words and pointers | one and two bit flips, wrong index | SM-05 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-05 | host, queue control, controller engines | bit flip and stuck-at | SM-06 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-06 | core-clock part of u_tgt_core | bit flip and stuck-at | SM-07 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-07 | u_tgt_sdr, SCL side of u_tgt_core | bit flip and stuck-at | SM-08A | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-08 | u_tgt_sdr, u_tgt_ccc, u_tgt_hdr | bit flip and stuck-at | SM-08B | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-09 | u_pad output stage and line shorts | stuck-at, short to ground | SM-09 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-10 | state machines | state held | SM-10 | alarm within FDTI and measured coverage not below the FMEDA value |
| FI-11 | alarm rails | stuck-at | SM-11 | alarm within FDTI and measured coverage not below the FMEDA value |

## 11. Open issues

| ID | Issue | Owner | Impact |
|---|---|---|---|
| OI-01 | All FIT values are placeholders and all sizes are estimates from the RTL text. | foundry contact, synthesis | absolute PMHF cannot be used for sign-off |
| OI-02 | All coverages come from the coverage classes; no fault injection was run. | verification | SPFM and LFM can change |
| OI-03 | The queue drops a push at full without a status (ERR-002 of the design specification; reg_full in m_i3c_fifo.sv). | designer | software overflow is silent; the lockstep does not see it because both copies behave the same |
| OI-04 | i3c_tm_str.limit = 0 switches the stretch time-out off (m_i3c_ctrl_bit.sv:876), and its reset value of 25 000 us (m_vlsit_csr_i3c.sv:2864) is longer than the 10 ms FTTI of SG-01, SG-02 and SG-04. | designer, integrator | SM-02 is credited for SG-03 only |
| OI-05 | The interrupt force bits set the event bits directly (m_i3c_host.sv:1031). | software | they test the interrupt path only, not a detector |
| OI-06 | SM-08A, SM-08B and SM-09 sample the bus with the core clock, so the target role needs the core clock range of the controller role (200 MHz or more for 12.5 MHz I3C). | integrator | without the core clock the target path is unprotected |
| OI-07 | Failure mode shares are engineering estimates; no safe fraction is claimed. | safety engineer | distribution inside a block |
| OI-08 | In the ASIL B set three failure modes have no mechanism: settings and replies of u_tgt_ccc, and addresses and timers of u_tgt_core. | designer, integrator | accepted residual, or SM-08B and SM-07 (REC-11) |

## 12. Improvement recommendations

The effect is that of the recommendation alone, added to CFG-RTL.

| ID | Priority | Finding | Change | Mechanisms | Blocks | Effect | Alternative | Verification | Status |
|---|---|---|---|---|---|---|---|---|---|
| REC-01 | must | APB transfers, the register crossing and the read multiplexer have no check. | Add SM-03 with code ports on the top. | SM-03 | u_csr | 8.9976 -> 8.4155 FIT, score 43.6 -> 43.9, area 1.45 % | Software reads back every setting and adds a CRC to the queue data; medium coverage at most. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-02 | must | Settings registers are not checked after the write. | Add SM-04A for ASIL B and SM-04B for ASIL D, selected by a parameter. | SM-04A, SM-04B | u_csr | 8.9976 -> 8.3665 FIT, score 43.6 -> 43.9, area 22.58 % | Periodic software readback within half of the FTTI; costs bus time. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-03 | must | Queue words have no parity or ECC, as flops and as RAM; a wrong index is not seen. | Add SM-05 with the word index in the code. | SM-05 | u_i3c_mem (cmd), u_i3c_mem (resp), u_i3c_mem (ibi), u_i3c_mem (tx), u_i3c_mem (rx), u_i3c_mem (tgt_tx), u_i3c_mem (tgt_rx), u_i3c_mem (tgt_msg) | 8.9976 -> 3.1765 FIT, score 43.6 -> 50.0, area 8.43 % | Parity: detects an odd number of wrong bits only. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-04 | must | Host, queue control and controller engines have no redundancy. | Add SM-06 on the core clock, synchronizers outside. | SM-06 | u_host own logic, u_ctrl_cmd, u_ctrl_bit, u_ctrl_hdr, fifo_cmd control, fifo_resp control, fifo_ibi control, fifo_tx control, fifo_rx control, fifo_tgt_tx control, fifo_tgt_rx control, fifo_tgt_msg control | 8.9976 -> 7.3021 FIT, score 43.6 -> 44.6, area 31.83 % | Monitors without a copy: CFG-BL shows the result. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-05 | must | u_tgt_core holds core-clock and SCL logic in one module, so it cannot run in lockstep. | ASIL D: split the SCL part into a module of its own, then add SM-07. | SM-07 | u_tgt_core | 8.9976 -> 8.6049 FIT, score 43.6 -> 43.8, area 5.35 % | Keep the module and accept the coverage of SM-08B and SM-10 only. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-06 | must | The target engines in the SCL domain have only protocol checks. | Add SM-08A for ASIL B and SM-08B for ASIL D. | SM-08A, SM-08B | u_tgt_sdr, u_tgt_ccc, u_tgt_hdr, u_tgt_core | 8.9976 -> 8.5080 FIT, score 43.6 -> 43.9, area 13.27 % | Lockstep in the SCL domain; not possible for the event detector, which uses SDA as a clock. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-07 | must | Nothing compares the driven with the seen bus level on an I3C bus, and nothing releases a line that is driven wrongly. | Add SM-09. | SM-09 | u_pad | 8.9976 -> 8.8961 FIT, score 43.6 -> 43.7, area 0.72 % | Monitor in the pad ring of the SoC. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-08 | must | The stretch time-out can be switched off, its reset value is 25 ms, and the target role has no time-out. | Add SM-10 with a lock; keep SM-02 as a functional time-out. | SM-10, SM-02 | u_ctrl_cmd, u_ctrl_bit, u_tgt_core | 8.9976 -> 8.7182 FIT, score 43.6 -> 43.8, area 0.72 % | Software timer for every transfer. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-09 | must | There is no safety alarm output and no common safe state. | Add SM-11 with a two-rail output. | SM-11 | u_host own logic | 8.9976 -> 8.9976 FIT, score 43.6 -> 43.6, area 0.72 % | Use the functional interrupts; they share the logic that they report on. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-10 | should | Software cannot test the parity and CRC checkers in silicon. | Add an inversion of one received check bit in front of each checker. | SM-01 | u_tgt_sdr, u_tgt_hdr, u_ctrl_hdr | not visible in the metrics | Test with a second device that sends a wrong check bit. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |
| REC-11 | should | The ASIL B set has no mechanism for the dynamic address, the settings and the replies of the target command codes, or for the timers of u_tgt_core. The gates pass with these faults counted as residual. | For a product that uses the target role at ASIL B, take SM-08B in place of SM-08A for u_tgt_ccc, and add SM-07 for u_tgt_core. | SM-08B, SM-07 | u_tgt_ccc, u_tgt_core | 8.9976 -> 8.3335 FIT, score 43.6 -> 44.0, area 13.29 % | The controller reads the target status and address back periodically over the bus. | fault injection campaign for the mechanism, start-up test in simulation, regression with the parameter off | proposed |

### Effect of further mechanisms

Start: CFG-RTL As built

| SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|
| 3.55 % | 1.73 % | 90.00 % | 8.9976 | 0.00 % | 43.6 | SPFM permanent, SPFM transient, PMHF |

Each further mechanism alone:

| Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|
| SM-05 | Queue ECC with word index | 43.58 % | 70.89 % | 96.18 % | 3.1765 | 8.43 % | 50.0 | SPFM permanent, SPFM transient, PMHF |
| SM-06 | Lockstep of the controller logic | 47.31 % | 33.76 % | 94.11 % | 7.3021 | 31.83 % | 44.6 | SPFM permanent, SPFM transient, PMHF |
| SM-04B | Register copy | 34.96 % | 15.22 % | 93.79 % | 8.3665 | 20.88 % | 43.9 | SPFM permanent, SPFM transient, PMHF |
| SM-03 | APB code | 21.14 % | 8.91 % | 95.42 % | 8.4155 | 1.45 % | 43.9 | SPFM permanent, SPFM transient, PMHF |
| SM-08B | Target bus checker, full | 18.02 % | 10.84 % | 94.19 % | 8.5080 | 7.93 % | 43.9 | SPFM permanent, SPFM transient, PMHF |
| SM-07 | Lockstep of the target core | 13.02 % | 10.24 % | 93.16 % | 8.6049 | 5.35 % | 43.8 | SPFM permanent, SPFM transient, PMHF |
| SM-04A | Register signature | 15.56 % | 6.31 % | 90.00 % | 8.6234 | 1.70 % | 43.8 | SPFM permanent, SPFM transient, PMHF |
| SM-08A | Target bus checker, SDR | 12.52 % | 7.83 % | 90.00 % | 8.6944 | 5.34 % | 43.8 | SPFM permanent, SPFM transient, LFM, PMHF |
| SM-10 | Progress watchdog | 9.22 % | 5.77 % | 90.00 % | 8.7182 | 0.72 % | 43.8 | SPFM permanent, SPFM transient, PMHF |
| SM-09 | Pad monitor | 6.34 % | 3.45 % | 90.00 % | 8.8961 | 0.72 % | 43.7 | SPFM permanent, SPFM transient, PMHF |
| SM-11 | Alarm collector and safe state | 4.24 % | 2.40 % | 90.00 % | 8.9976 | 0.72 % | 43.6 | SPFM permanent, SPFM transient, PMHF |

Step by step, largest gain first:

| Step | Add | Name | SPFM perm. | SPFM trans. | LFM | PMHF (FIT) | Area | Score | Failed gates |
|---|---|---|---|---|---|---|---|---|---|
| 1 | SM-05 | Queue ECC with word index | 43.58 % | 70.89 % | 96.18 % | 3.1765 | 8.43 % | 50.0 | SPFM permanent, SPFM transient, PMHF |
| 2 | SM-06 | Lockstep of the controller logic | 73.65 % | 87.15 % | 95.31 % | 1.6794 | 40.26 % | 59.0 | SPFM permanent, SPFM transient, PMHF |
| 3 | SM-04B | Register copy | 88.13 % | 92.31 % | 94.99 % | 1.0483 | 61.15 % | 71.1 | SPFM permanent, SPFM transient, PMHF |
| 4 | SM-08B | Target bus checker, full | 93.40 % | 96.05 % | 95.01 % | 0.5587 | 69.08 % | 74.5 | SPFM permanent, SPFM transient |
| 5 | SM-03 | APB code | 98.00 % | 97.94 % | 95.15 % | 0.2843 | 70.54 % | 84.6 | SPFM permanent, SPFM transient |
| 6 | SM-07 | Lockstep of the target core | 99.28 % | 99.22 % | 95.04 % | 0.1097 | 75.90 % | 100.0 | none |

CFG-RTL+SM-05+SM-06+SM-04B+SM-08B+SM-03+SM-07 reaches every gate (estimate).

Largest residual failure modes that remain at the end of the path:

| Row | Block | Type | Failure mode | DC RF | Residual (FIT) |
|---|---|---|---|---|---|
| FM-051 | u_i3c_mem (tx) | transient | bit of a stored word changes | 99.00 % | 0.008840 |
| FM-061 | u_i3c_mem (rx) | transient | bit of a stored word changes | 99.00 % | 0.008840 |
| FM-071 | u_i3c_mem (tgt_tx) | transient | bit of a stored word changes | 99.00 % | 0.008840 |
| FM-081 | u_i3c_mem (tgt_rx) | transient | bit of a stored word changes | 99.00 % | 0.008840 |
| FM-163 | u_pad | transient | SCL or SDA driven wrongly | 0.00 % | 0.007400 |
| FM-164 | u_pad | transient | wrong level for the engines | 0.00 % | 0.005550 |
| FM-021 | u_i3c_mem (cmd) | transient | bit of a stored word changes | 99.00 % | 0.004624 |
| FM-009 | u_csr | transient | wrong read data | 99.00 % | 0.002450 |

## 13. Abbreviations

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
