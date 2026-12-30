# Fault injection campaigns

Results of `scripts/fault_campaign.py report`, workload `tests/fault_run.svh`, RTL with the second copy of the pad output flops. The terms are defined in `dv_spec.md` section 6.5. Written on 2026-12-30.

## ASIL B, 15 faults for each element

Run without a fault: no alarm, no failed check.

| Element | Faults | Detected | Indicated | Dangerous | No effect | Time-out | Not run | Coverage | 95 % interval |
|---|---|---|---|---|---|---|---|---|---|
| copy comparators | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| copy u_csr_copy | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| copy u_ctrl_bit_copy | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| copy u_ctrl_cmd_copy | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| copy u_ctrl_hdr_copy | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| copy u_host_copy | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| fifo_cmd control | 15 | 3 | 0 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| fifo_ibi control | 15 | 3 | 0 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| fifo_resp control | 15 | 3 | 0 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| fifo_rx control | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| fifo_tgt_msg control | 15 | 3 | 0 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| fifo_tgt_rx control | 15 | 0 | 0 | 0 | 15 | 0 | 0 | - | - |
| fifo_tgt_tx control | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| fifo_tx control | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| top wiring | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| u_csr | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| u_ctrl_bit | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| u_ctrl_cmd | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| u_ctrl_hdr | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| u_host | 15 | 0 | 0 | 0 | 15 | 0 | 0 | - | - |
| u_pad | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| u_sfty_mon | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| u_sfty_tgt | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| u_tgt_ccc | 15 | 0 | 0 | 2 | 13 | 0 | 0 | 0.0 % | 0 to 66 % |
| u_tgt_cdc | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| u_tgt_core | 15 | 0 | 0 | 1 | 14 | 0 | 0 | 0.0 % | 0 to 79 % |
| u_tgt_hdr | 15 | 2 | 1 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| u_tgt_sdr | 15 | 4 | 2 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| all | 420 | 110 | 3 | 3 | 304 | 0 | 0 | 97.4 % | 93 to 99 % |

First event by status bit: read code: 3, bit 0: 2, bit 1: 23, bit 2: 1, bit 3: 62, bit 5: 18, bit 7: 1
Time from the fault to the event: median 1541 ns, largest 90600 ns

## ASIL D, 15 faults for each element

Run without a fault: no alarm, no failed check.

| Element | Faults | Detected | Indicated | Dangerous | No effect | Time-out | Not run | Coverage | 95 % interval |
|---|---|---|---|---|---|---|---|---|---|
| copy comparators | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| copy u_csr_copy | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| copy u_ctrl_bit_copy | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| copy u_ctrl_cmd_copy | 15 | 9 | 0 | 0 | 6 | 0 | 0 | 100.0 % | 70 to 100 % |
| copy u_ctrl_hdr_copy | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| copy u_host_copy | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| copy u_tgt_core_copy | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| fifo_cmd control | 15 | 3 | 0 | 0 | 12 | 0 | 0 | 100.0 % | 44 to 100 % |
| fifo_ibi control | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| fifo_resp control | 15 | 2 | 0 | 0 | 13 | 0 | 0 | 100.0 % | 34 to 100 % |
| fifo_rx control | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| fifo_tgt_msg control | 15 | 1 | 0 | 0 | 14 | 0 | 0 | 100.0 % | 21 to 100 % |
| fifo_tgt_rx control | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| fifo_tgt_tx control | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| fifo_tx control | 15 | 1 | 0 | 0 | 14 | 0 | 0 | 100.0 % | 21 to 100 % |
| top wiring | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| u_csr | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| u_ctrl_bit | 15 | 9 | 0 | 0 | 6 | 0 | 0 | 100.0 % | 70 to 100 % |
| u_ctrl_cmd | 15 | 7 | 0 | 0 | 8 | 0 | 0 | 100.0 % | 65 to 100 % |
| u_ctrl_hdr | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| u_host | 15 | 1 | 0 | 0 | 14 | 0 | 0 | 100.0 % | 21 to 100 % |
| u_pad | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| u_sfty_mon | 15 | 4 | 0 | 0 | 11 | 0 | 0 | 100.0 % | 51 to 100 % |
| u_sfty_tgt | 15 | 5 | 0 | 0 | 10 | 0 | 0 | 100.0 % | 57 to 100 % |
| u_tgt_ccc | 15 | 0 | 0 | 0 | 15 | 0 | 0 | - | - |
| u_tgt_cdc | 15 | 6 | 0 | 0 | 9 | 0 | 0 | 100.0 % | 61 to 100 % |
| u_tgt_core | 15 | 9 | 0 | 0 | 6 | 0 | 0 | 100.0 % | 70 to 100 % |
| u_tgt_hdr | 15 | 6 | 2 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| u_tgt_sdr | 15 | 8 | 0 | 0 | 7 | 0 | 0 | 100.0 % | 68 to 100 % |
| all | 435 | 150 | 2 | 0 | 283 | 0 | 0 | 100.0 % | 98 to 100 % |

First event by status bit: read code: 2, bit 1: 31, bit 2: 3, bit 3: 63, bit 4: 21, bit 5: 27, bit 6: 3
Time from the fault to the event: median 372 ns, largest 68890 ns

## ASIL B, every output flop of the pad stage in both devices, one clock, stuck at 0 and stuck at 1, and the faults 604, 607, 612 and 613

Run without a fault: no alarm, no failed check.

| Element | Faults | Detected | Indicated | Dangerous | No effect | Time-out | Not run | Coverage | 95 % interval |
|---|---|---|---|---|---|---|---|---|---|
| pad stage A | 69 | 47 | 0 | 0 | 22 | 0 | 0 | 100.0 % | 92 to 100 % |
| pad stage B | 69 | 40 | 0 | 0 | 29 | 0 | 0 | 100.0 % | 91 to 100 % |
| u_pad | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 100.0 % | 51 to 100 % |
| all | 142 | 91 | 0 | 0 | 51 | 0 | 0 | 100.0 % | 96 to 100 % |

First event by status bit: bit 3: 91
Time from the fault to the event: median 10 ns, largest 7235 ns

## ASIL D, the faults 604, 607, 612 and 613

Run without a fault: no alarm, no failed check.

| Element | Faults | Detected | Indicated | Dangerous | No effect | Time-out | Not run | Coverage | 95 % interval |
|---|---|---|---|---|---|---|---|---|---|
| u_pad | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 100.0 % | 51 to 100 % |
| all | 4 | 4 | 0 | 0 | 0 | 0 | 0 | 100.0 % | 51 to 100 % |

First event by status bit: bit 3: 4
Time from the fault to the event: median 10 ns, largest 11 ns

The three dangerous faults of the ASIL B run are 693 and 705 in m_i3c_tgt_ccc and 762 in m_i3c_tgt_core. HDS section 18.8 names the measures of the system for them.
