# RTL IP Report — VLSIT_I3C — safety mechanisms for ASIL B and ASIL D — plan version 1

Status: Implemented (version 1); not verified

## 1. Inputs and scope

| Item | Value |
|---|---|
| RTL directories | `rtl/`, 14 files, 14 modules |
| Top module | m_i3c_top |
| Specification | [VLSIT_I3C_CONTROLLER_HDS.md](spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md) with 11 module specifications and the CSR workbook |
| Requirement source | [ASIL B](safety/asil_b/vlsit_i3c_safety_spec.md) and [ASIL D](safety/asil_d/vlsit_i3c_safety_spec.md) safety specifications, REC-01 to REC-11, OI-03, OI-04, OI-08. User instruction of 2026-12-27: implement all safety recommendations; AOU-01 to AOU-10 confirmed; verification after the specification and RTL are complete |
| Task-start snapshot | session work folder, copy of `rtl/` at commit d2fee53 |
| Tools available | the lint, elaboration and logic-depth tools of the earlier RTL work; none was run for this plan |
| Analysis limits | text-level scan; compiler directives and generate blocks are not elaborated; the function of a port is the comment of its group in the source |
| Pre-existing working-tree changes | none |

## 2. Hierarchy (top-down)

| Level | Instance path | Module | Count at this level | Count basis | Source |
| --- | --- | --- | --- | --- | --- |
| 0 | m_i3c_top | m_i3c_top | 1 | top module | m_i3c_top.sv:17 |
| 1 | u_csr | m_vlsit_csr_i3c | 1 |  | m_i3c_top.sv:803 |
| 2 | u_csr.u_rd_ack_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | csr/m_vlsit_csr_i3c.sv:2111 |
| 2 | u_csr.u_wr_ack_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | csr/m_vlsit_csr_i3c.sv:2134 |
| 2 | u_csr.u_rd_req_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | csr/m_vlsit_csr_i3c.sv:2155 |
| 2 | u_csr.u_wr_req_sync | m_vlsit_csr_sync | 1 | if(PARA_ASYNCHRONOUS == 32'd1) conditional | csr/m_vlsit_csr_i3c.sv:2173 |
| 1 | u_host | m_i3c_host | 1 |  | m_i3c_top.sv:1432 |
| 2 | u_host.u_i3c_fifo_cmd | m_i3c_fifo | 1 | if(PARA_EN_CTRL == 32'd1) conditional | m_i3c_host.sv:645 |
| 3 | u_host.u_i3c_fifo_cmd.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_resp | m_i3c_fifo | 1 | if(PARA_EN_CTRL == 32'd1) conditional | m_i3c_host.sv:665 |
| 3 | u_host.u_i3c_fifo_resp.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_ibi | m_i3c_fifo | 1 | if(PARA_EN_CTRL == 32'd1) conditional | m_i3c_host.sv:686 |
| 3 | u_host.u_i3c_fifo_ibi.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_tx | m_i3c_fifo | 1 | if(PARA_EN_CTRL == 32'd1) conditional | m_i3c_host.sv:707 |
| 3 | u_host.u_i3c_fifo_tx.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_rx | m_i3c_fifo | 1 | if(PARA_EN_CTRL == 32'd1) conditional | m_i3c_host.sv:727 |
| 3 | u_host.u_i3c_fifo_rx.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_tgt_tx | m_i3c_fifo | 1 | if(PARA_EN_TGT == 32'd1) conditional | m_i3c_host.sv:802 |
| 3 | u_host.u_i3c_fifo_tgt_tx.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_tgt_rx | m_i3c_fifo | 1 | if(PARA_EN_TGT == 32'd1) conditional | m_i3c_host.sv:822 |
| 3 | u_host.u_i3c_fifo_tgt_rx.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 2 | u_host.u_i3c_fifo_tgt_msg | m_i3c_fifo | 1 | if(PARA_EN_TGT == 32'd1) conditional | m_i3c_host.sv:842 |
| 3 | u_host.u_i3c_fifo_tgt_msg.u_i3c_mem | m_i3c_mem | 1 |  | m_i3c_fifo.sv:238 |
| 1 | u_ctrl_cmd | m_i3c_ctrl_cmd | 1 |  | m_i3c_top.sv:1614 |
| 1 | u_ctrl_bit | m_i3c_ctrl_bit | 1 |  | m_i3c_top.sv:1721 |
| 1 | u_ctrl_hdr | m_i3c_ctrl_hdr | 1 |  | m_i3c_top.sv:1794 |
| 1 | u_tgt_sdr | m_i3c_tgt_sdr | 1 |  | m_i3c_top.sv:1839 |
| 1 | u_tgt_ccc | m_i3c_tgt_ccc | 1 |  | m_i3c_top.sv:1931 |
| 1 | u_tgt_core | m_i3c_tgt_core | 1 |  | m_i3c_top.sv:2018 |
| 1 | u_tgt_hdr | m_i3c_tgt_hdr | 1 |  | m_i3c_top.sv:2188 |
| 1 | u_pad | m_i3c_pad | 1 |  | m_i3c_top.sv:2221 |

### Instance totals under the top

| Module | Total instances under the top | Parent modules | Source |
| --- | --- | --- | --- |
| m_i3c_ctrl_bit | 1 | m_i3c_top | m_i3c_ctrl_bit.sv:26 |
| m_i3c_ctrl_cmd | 1 | m_i3c_top | m_i3c_ctrl_cmd.sv:17 |
| m_i3c_ctrl_hdr | 1 | m_i3c_top | m_i3c_ctrl_hdr.sv:19 |
| m_i3c_fifo | 8 | m_i3c_host | m_i3c_fifo.sv:13 |
| m_i3c_host | 1 | m_i3c_top | m_i3c_host.sv:17 |
| m_i3c_mem | 8 | m_i3c_fifo | m_i3c_mem.sv:13 |
| m_i3c_pad | 1 | m_i3c_top | m_i3c_pad.sv:15 |
| m_i3c_tgt_ccc | 1 | m_i3c_top | m_i3c_tgt_ccc.sv:19 |
| m_i3c_tgt_core | 1 | m_i3c_top | m_i3c_tgt_core.sv:22 |
| m_i3c_tgt_hdr | 1 | m_i3c_top | m_i3c_tgt_hdr.sv:22 |
| m_i3c_tgt_sdr | 1 | m_i3c_top | m_i3c_tgt_sdr.sv:24 |
| m_vlsit_csr_i3c | 1 | m_i3c_top | csr/m_vlsit_csr_i3c.sv:15 |
| m_vlsit_csr_sync | 4 | m_vlsit_csr_i3c | csr/m_vlsit_csr_sync.sv:17 |

Instances of modules outside the scanned tree:

| Parent | Instance | Module | Source |
| --- | --- | --- | --- |
| m_i3c_mem | u_vlsit_sfifo_ram_macro | m_vlsit_sfifo_ram_macro | m_i3c_mem.sv:47 |
| m_i3c_pad | u_dont_touch_clk_scl | VLSIT_CELL_CKMUX2 | m_i3c_pad.sv:130 |
| m_i3c_pad | u_dont_touch_clk_sda | VLSIT_CELL_CKMUX2 | m_i3c_pad.sv:137 |
| m_i3c_pad | u_dont_touch_rst_scl | VLSIT_CELL_CKMUX2 | m_i3c_pad.sv:144 |
| m_i3c_pad | u_sync_scl | m_vlsit_afifo_cell_sync | m_i3c_pad.sv:157 |
| m_i3c_pad | u_sync_sda | m_vlsit_afifo_cell_sync | m_i3c_pad.sv:166 |
| m_i3c_pad | u_dont_touch_val | VLSIT_CELL_XOR2 | m_i3c_pad.sv:199 |
| m_i3c_pad | u_dont_touch_oe_edge | VLSIT_CELL_XOR2 | m_i3c_pad.sv:205 |
| m_i3c_pad | u_dont_touch_oe_start | VLSIT_CELL_XOR2 | m_i3c_pad.sv:211 |
| m_i3c_pad | u_dont_touch_oe | VLSIT_CELL_XOR2 | m_i3c_pad.sv:217 |
| m_i3c_pad | u_dont_touch_one | VLSIT_CELL_XOR2 | m_i3c_pad.sv:223 |
| m_i3c_pad | u_dont_touch_sns_mid | VLSIT_CELL_BUF | m_i3c_pad.sv:232 |
| m_i3c_pad | u_dont_touch_sns_val | VLSIT_CELL_BUF | m_i3c_pad.sv:237 |
| m_i3c_pad | u_dont_touch_oe_wait | VLSIT_CELL_NAND3 | m_i3c_pad.sv:242 |
| m_i3c_pad | u_dont_touch_oe_gate | VLSIT_CELL_AND2 | m_i3c_pad.sv:249 |
| m_i3c_pad | u_sync_oe | m_vlsit_afifo_cell_sync | m_i3c_pad.sv:257 |
| m_i3c_pad | u_sync_flt | m_vlsit_afifo_cell_sync | m_i3c_pad.sv:265 |
| m_i3c_pad | u_dont_touch_role_sval | VLSIT_CELL_MUX2 | m_i3c_pad.sv:386 |
| m_i3c_pad | u_dont_touch_role_soe | VLSIT_CELL_MUX2 | m_i3c_pad.sv:393 |
| m_i3c_pad | u_dont_touch_role_dval | VLSIT_CELL_MUX2 | m_i3c_pad.sv:400 |
| m_i3c_pad | u_dont_touch_role_doe | VLSIT_CELL_MUX2 | m_i3c_pad.sv:407 |
| m_i3c_pad | u_dont_touch_role_flt | VLSIT_CELL_MUX2 | m_i3c_pad.sv:414 |
| m_i3c_tgt_core | u_sync_rx_wr | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:568 |
| m_i3c_tgt_core | u_sync_tx_wr | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:576 |
| m_i3c_tgt_core | u_sync_tx_rd | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:584 |
| m_i3c_tgt_core | u_sync_evt | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:666 |
| m_i3c_tgt_core | u_sync_mode | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:1243 |
| m_i3c_tgt_core | u_sync_val | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:1251 |
| m_i3c_tgt_core | u_sync_busy | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:1272 |
| m_i3c_tgt_core | u_sync_live_req | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:1472 |
| m_i3c_tgt_core | u_sync_live_ack | m_vlsit_afifo_cell_sync | m_i3c_tgt_core.sv:1480 |
| m_i3c_top | u_tie_version | m_vlsit_tie | m_i3c_top.sv:792 |
| m_vlsit_csr_sync | u_sync | m_vlsit_afifo_cell_sync | csr/m_vlsit_csr_sync.sv:33 |

Instances outside `rtl/` come from the shared library of the repository, which this change does not touch.

## 3. Block diagrams

The diagrams are the draw.io figures of the design specification. The scan tool did not finish its own layout of the top within its time limit.

### 3.1 TOP block diagram: `m_i3c_top`

![m_i3c_top](spec/VLSIT_I3C_CONTROLLER_HDS/figures/i3c_block_diagram.svg)

Source: [i3c_block_diagram.drawio](spec/VLSIT_I3C_CONTROLLER_HDS/figures/i3c_block_diagram.drawio), from the design specification.

### 3.2 Level 1 block diagrams

#### Level 1 block diagram: `m_i3c_host`

![m_i3c_host](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_host_block_diagram.svg)

Source: [m_i3c_host_block_diagram.drawio](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_host_block_diagram.drawio), from the design specification.

#### Level 1 block diagram: `m_i3c_pad`

![m_i3c_pad](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_pad_block_diagram.svg)

Source: [m_i3c_pad_block_diagram.drawio](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_pad_block_diagram.drawio), from the design specification.

#### Level 1 block diagram: `m_vlsit_csr_i3c`

Generated module; its only children are four synchronizers (section 2).

### 3.3 Level 2 block diagrams

#### Level 2 block diagram: `m_i3c_fifo`

![m_i3c_fifo](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_fifo_block_diagram.svg)

Source: [m_i3c_fifo_block_diagram.drawio](spec/VLSIT_I3C_CONTROLLER_HDS/modules/figures/m_i3c_fifo_block_diagram.drawio), from the design specification.

### 3.4 draw.io diagram

Not produced as a separate file: the design specification already holds an editable draw.io figure for each module.

## 4. Functional analysis by instance

| Instance (path) | Module | Role in the IP | Receives from | Sends to | Behavior across the interface | Evidence |
|---|---|---|---|---|---|---|
| `u_csr` | `m_vlsit_csr_i3c` | APB slave and registers | SoC: APB; all blocks: status | settings to all blocks; access events to u_host | request and acknowledge cross CLK-APB to CLK-CORE through 4 synchronizers | `rtl/csr/m_vlsit_csr_i3c.sv:2111` |
| `u_host` | `m_i3c_host` | queues, interrupts, DMA, device tables | u_csr: port accesses; u_ctrl_cmd and u_tgt_core: words and events | commands and data to the engines; interrupts and DMA to the SoC | valid and ready per queue; a push at full is dropped | `rtl/m_i3c_host.sv:645`, `rtl/m_i3c_fifo.sv:83` |
| `u_ctrl_cmd` | `m_i3c_ctrl_cmd` | command engine, IBI server | u_host: commands and data | bit requests to u_ctrl_bit; responses to u_host | one bit request at a time | `rtl/m_i3c_ctrl_cmd.sv:1076` |
| `u_ctrl_bit` | `m_i3c_ctrl_bit` | SCL waveform, START, STOP, role | u_ctrl_cmd, u_ctrl_hdr | levels and enables to u_pad | bit valid, ready and done; lines come back through u_pad synchronizers | `rtl/m_i3c_ctrl_bit.sv:876` |
| `u_ctrl_hdr` | `m_i3c_ctrl_hdr` | HDR-DDR and HDR-BT framing and CRC | u_ctrl_cmd: bytes | bit pairs to u_ctrl_bit | pair valid, ready and done | `rtl/m_i3c_ctrl_hdr.sv:470` |
| `u_tgt_sdr` | `m_i3c_tgt_sdr` | target frames, address match, SDA drive | u_pad: pins | bytes to u_tgt_core and u_tgt_ccc | runs on SCL and SDA edges without the core clock | `rtl/m_i3c_tgt_sdr.sv:603` |
| `u_tgt_ccc` | `m_i3c_tgt_ccc` | command codes, dynamic addresses | u_tgt_sdr: bytes | addresses to u_tgt_sdr and u_tgt_core | CLK-SCL | `rtl/m_i3c_tgt_ccc.sv:498` |
| `u_tgt_hdr` | `m_i3c_tgt_hdr` | target HDR engine | u_tgt_sdr | bytes and drive to u_tgt_sdr | CLK-SCL | `rtl/m_i3c_tgt_hdr.sv:417` |
| `u_tgt_core` | `m_i3c_tgt_core` | target messages, requests, timers, crossing | u_tgt_sdr, u_tgt_ccc, u_csr | words and messages to u_host; settings to the target engines | two crossing FIFOs with Gray pointers; core and SCL logic in one module | `rtl/m_i3c_tgt_core.sv:554`, `rtl/m_i3c_tgt_core.sv:906` |
| `u_pad` | `m_i3c_pad` | synchronizers, clock select, output stage | engines: levels | pins; synchronized lines | scan mode forces both enables to 0 | `rtl/m_i3c_pad.sv:424` |

## 5. Module interfaces and signals

### 5.1 `m_i3c_top`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_top.sv:131` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_top.sv:132` |
| `i_clk_apb` | input | 1 | CLK-APB | clock/reset | APB4 | Clocks and resets | `rtl/m_i3c_top.sv:133` |
| `i_rst_n_apb` | input | 1 | CLK-APB | clock/reset | APB4 | Clocks and resets | `rtl/m_i3c_top.sv:134` |
| `i_apb_psel` | input | 1 | CLK-APB | level or pulse | APB4 | APB4 port | `rtl/m_i3c_top.sv:137` |
| `i_apb_penable` | input | 1 | CLK-APB | level or pulse | APB4 | APB4 port | `rtl/m_i3c_top.sv:138` |
| `i_apb_pwrite` | input | 1 | CLK-APB | level or pulse | APB4 | APB4 port | `rtl/m_i3c_top.sv:139` |
| `i_apb_paddr` | input | [15:0] | CLK-APB | bus | APB4 | APB4 port | `rtl/m_i3c_top.sv:140` |
| `i_apb_pwdata` | input | [31:0] | CLK-APB | bus | APB4 | APB4 port | `rtl/m_i3c_top.sv:141` |
| `i_apb_pstrb` | input | [3:0] | CLK-APB | bus | APB4 | APB4 port | `rtl/m_i3c_top.sv:142` |
| `i_apb_pprot` | input | [2:0] | CLK-APB | bus | APB4 | APB4 port | `rtl/m_i3c_top.sv:143` |
| `o_apb_pready` | output | 1 | CLK-APB | level or pulse | APB4 | APB4 port | `rtl/m_i3c_top.sv:144` |
| `o_apb_prdata` | output | [31:0] | CLK-APB | bus | APB4 | APB4 port | `rtl/m_i3c_top.sv:145` |
| `o_apb_pslverr` | output | 1 | CLK-APB | level or pulse | APB4 | APB4 port | `rtl/m_i3c_top.sv:146` |
| `o_int_hci` | output | 1 | CLK-CORE | level or pulse | custom | Interrupts | `rtl/m_i3c_top.sv:149` |
| `o_int_tgt` | output | 1 | CLK-CORE | level or pulse | custom | Interrupts | `rtl/m_i3c_top.sv:150` |
| `o_dma_tx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:153` |
| `i_dma_tx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:154` |
| `o_dma_rx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:155` |
| `i_dma_rx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:156` |
| `o_dma_tgt_tx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:157` |
| `i_dma_tgt_tx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:158` |
| `o_dma_tgt_rx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:159` |
| `i_dma_tgt_rx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA requests and acknowledges | `rtl/m_i3c_top.sv:160` |
| `o_ctrl_rst_per_req` | output | 1 | CLK-CORE | level or pulse | custom | Reset requests of the target reset pattern | `rtl/m_i3c_top.sv:163` |
| `o_ctrl_rst_chip_req` | output | 1 | CLK-CORE | level or pulse | custom | Reset requests of the target reset pattern | `rtl/m_i3c_top.sv:164` |
| `i_pad_scl` | input | 1 | pin, asynchronous | level or pulse | custom | SCL pad | `rtl/m_i3c_top.sv:167` |
| `o_pad_scl` | output | 1 | pin, asynchronous | level or pulse | custom | SCL pad | `rtl/m_i3c_top.sv:168` |
| `o_pad_scl_oe` | output | 1 | pin, asynchronous | level or pulse | custom | SCL pad | `rtl/m_i3c_top.sv:169` |
| `o_pad_scl_pu_en` | output | 1 | pin, asynchronous | level or pulse | custom | SCL pad | `rtl/m_i3c_top.sv:170` |
| `o_pad_scl_hk_en` | output | 1 | pin, asynchronous | level or pulse | custom | SCL pad | `rtl/m_i3c_top.sv:171` |
| `i_pad_sda` | input | 1 | pin, asynchronous | level or pulse | custom | SDA pad | `rtl/m_i3c_top.sv:174` |
| `o_pad_sda` | output | 1 | pin, asynchronous | level or pulse | custom | SDA pad | `rtl/m_i3c_top.sv:175` |
| `o_pad_sda_oe` | output | 1 | pin, asynchronous | level or pulse | custom | SDA pad | `rtl/m_i3c_top.sv:176` |
| `o_pad_sda_pu_en` | output | 1 | pin, asynchronous | level or pulse | custom | SDA pad | `rtl/m_i3c_top.sv:177` |
| `o_pad_sda_hk_en` | output | 1 | pin, asynchronous | level or pulse | custom | SDA pad | `rtl/m_i3c_top.sv:178` |
| `o_pad_drv_sel` | output | [1:0] | pin, asynchronous | bus | custom | Controls of both pads | `rtl/m_i3c_top.sv:181` |
| `o_pad_flt_dis` | output | 1 | pin, asynchronous | level or pulse | custom | Controls of both pads | `rtl/m_i3c_top.sv:182` |
| `i_dft_scan_mode` | input | 1 | scan | level or pulse | custom | Scan | `rtl/m_i3c_top.sv:185` |
| `i_dft_scan_en` | input | 1 | scan | level or pulse | custom | Scan | `rtl/m_i3c_top.sv:186` |
| `i_dft_scan_clk` | input | 1 | scan | clock/reset | custom | Scan | `rtl/m_i3c_top.sv:187` |
| `i_dft_scan_rst_n` | input | 1 | scan | clock/reset | custom | Scan | `rtl/m_i3c_top.sv:188` |

Parameters: `PARA_MAX_VER` = 32'd2, `PARA_EN_CTRL` = 32'd1, `PARA_EN_TGT` = 32'd1, `PARA_EN_HANDOFF` = 32'd1, `PARA_EN_HOT_JOIN` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1, `PARA_GRP_NUM` = 32'd2, `PARA_VTGT_NUM` = 32'd2, `PARA_DEV_NUM` = 32'd16, `PARA_CMD_DEPTH` = 32'd16, `PARA_RESP_DEPTH` = 32'd16, `PARA_IBI_DEPTH` = 32'd16, `PARA_TX_DEPTH` = 32'd64, `PARA_RX_DEPTH` = 32'd64, `PARA_TGT_TX_DEPTH` = 32'd64, `PARA_TGT_RX_DEPTH` = 32'd64, `PARA_MEM_TYPE` = 32'd0.

### 5.2 `m_i3c_ctrl_bit`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_bit.sv:55` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_bit.sv:56` |
| `i_soft_rst` | input | 1 | CLK-CORE | level or pulse | custom | Clock and reset | `rtl/m_i3c_ctrl_bit.sv:57` |
| `i_bit_valid` | input | 1 | CLK-CORE | level or pulse | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:60` |
| `i_bit_op` | input | [2:0] | CLK-CORE | bus | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:61` |
| `i_bit_data` | input | [1:0] | CLK-CORE | bus | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:62` |
| `i_bit_mode` | input | [1:0] | CLK-CORE | bus | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:63` |
| `i_bit_timing` | input | [3:0] | CLK-CORE | bus | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:64` |
| `o_bit_ready` | output | 1 | CLK-CORE | level or pulse | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:65` |
| `o_bit_done` | output | 1 | CLK-CORE | level or pulse | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:66` |
| `o_bit_rdata` | output | 1 | CLK-CORE | level or pulse | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:67` |
| `o_bit_arb_lost` | output | 1 | CLK-CORE | level or pulse | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:68` |
| `o_bus_state` | output | [3:0] | CLK-CORE | bus | custom | Bit requests of the command engine | `rtl/m_i3c_ctrl_bit.sv:69` |
| `i_role_op` | input | [1:0] | CLK-CORE | bus | custom | Role: bit 0 = accept the role at the next STOP, bit 1 = give the role at the next STOP | `rtl/m_i3c_ctrl_bit.sv:72` |
| `o_role_state` | output | [2:0] | CLK-CORE | bus | custom | Role: bit 0 = accept the role at the next STOP, bit 1 = give the role at the next STOP | `rtl/m_i3c_ctrl_bit.sv:73` |
| `o_role_ce3` | output | 1 | CLK-CORE | level or pulse | custom | Role: bit 0 = accept the role at the next STOP, bit 1 = give the role at the next STOP | `rtl/m_i3c_ctrl_bit.sv:74` |
| `i_pair_valid` | input | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:77` |
| `i_pair_patt` | input | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:78` |
| `i_pair_data` | input | [1:0] | CLK-CORE | bus | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:79` |
| `i_pair_oe` | input | [1:0] | CLK-CORE | bus | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:80` |
| `i_pair_pu` | input | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:81` |
| `o_pair_ready` | output | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:82` |
| `o_pair_done` | output | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:83` |
| `o_pair_rdata` | output | [1:0] | CLK-CORE | bus | custom | Bit pairs of the HDR engine | `rtl/m_i3c_ctrl_bit.sv:84` |
| `o_ctrl_scl` | output | 1 | CLK-CORE | level or pulse | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:87` |
| `o_ctrl_scl_oe` | output | 1 | CLK-CORE | level or pulse | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:88` |
| `o_ctrl_sda` | output | 1 | CLK-CORE | level or pulse | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:89` |
| `o_ctrl_sda_oe` | output | 1 | CLK-CORE | level or pulse | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:90` |
| `o_ctrl_pu_en` | output | [1:0] | CLK-CORE | bus | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:91` |
| `o_ctrl_hk_en` | output | [1:0] | CLK-CORE | bus | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:92` |
| `o_drv_sel` | output | [1:0] | CLK-CORE | bus | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:93` |
| `o_role_sel` | output | 1 | CLK-CORE | level or pulse | custom | Pad request, vectors are {SDA, SCL} | `rtl/m_i3c_ctrl_bit.sv:94` |
| `i_scl_sync` | input | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_ctrl_bit.sv:97` |
| `i_sda_sync` | input | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_ctrl_bit.sv:98` |
| `i_cfg_bus_en` | input | 1 | CLK-CORE | level or pulse | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:101` |
| `i_cfg_sc_en` | input | [1:0] | CLK-CORE | bus | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:102` |
| `i_cfg_bus_type` | input | [1:0] | CLK-CORE | bus | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:103` |
| `i_cfg_slow_hdr` | input | [1:0] | CLK-CORE | bus | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:104` |
| `i_cfg_fmp_drv` | input | 1 | CLK-CORE | level or pulse | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:105` |
| `i_cfg_idle_pu_off` | input | 1 | CLK-CORE | level or pulse | custom | Settings: role, bus and pad | `rtl/m_i3c_ctrl_bit.sv:106` |
| `i_cfg_od_high` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:109` |
| `i_cfg_od_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:110` |
| `i_cfg_pp_high` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:111` |
| `i_cfg_pp_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:112` |
| `i_cfg_sdr1_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:113` |
| `i_cfg_sdr2_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:114` |
| `i_cfg_sdr3_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:115` |
| `i_cfg_sdr4_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:116` |
| `i_cfg_fm_high` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:117` |
| `i_cfg_fm_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:118` |
| `i_cfg_fmp_high` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:119` |
| `i_cfg_fmp_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:120` |
| `i_cfg_sm_high` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:121` |
| `i_cfg_sm_low` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:122` |
| `i_cfg_cbp` | input | [7:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:123` |
| `i_cfg_cas` | input | [7:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:124` |
| `i_cfg_i2c_hold` | input | [11:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:125` |
| `i_cfg_smp_dly` | input | [7:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:126` |
| `i_cfg_pp_hold` | input | [7:0] | CLK-CORE | bus | custom | Settings: phase times in core cycles | `rtl/m_i3c_ctrl_bit.sv:127` |
| `i_cfg_free` | input | [15:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:130` |
| `i_cfg_tick` | input | [9:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:131` |
| `i_cfg_str_limit` | input | [15:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:132` |
| `i_cfg_lock` | input | [15:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:133` |
| `i_cfg_ovl` | input | [15:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:134` |
| `i_cfg_test_wait` | input | [15:0] | CLK-CORE | bus | custom | Settings: long times | `rtl/m_i3c_ctrl_bit.sv:135` |
| `o_tick` | output | 1 | CLK-CORE | level or pulse | custom | 1 us tick for the stall timer of the command engine | `rtl/m_i3c_ctrl_bit.sv:138` |

Parameters: `PARA_EN_CTRL` = 32'd1, `PARA_EN_HANDOFF` = 32'd1.

### 5.3 `m_i3c_ctrl_cmd`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_cmd.sv:87` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_cmd.sv:88` |
| `i_soft_rst` | input | 1 | CLK-CORE | level or pulse | custom | Clock and reset | `rtl/m_i3c_ctrl_cmd.sv:89` |
| `i_cmd_valid` | input | 1 | CLK-CORE | level or pulse | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:92` |
| `i_cmd_data` | input | [63:0] | CLK-CORE | bus | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:93` |
| `o_cmd_ready` | output | 1 | CLK-CORE | level or pulse | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:94` |
| `o_dev_search` | output | 1 | CLK-CORE | level or pulse | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:95` |
| `o_dev_idx` | output | [4:0] | CLK-CORE | bus | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:96` |
| `o_dev_addr` | output | [6:0] | CLK-CORE | bus | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:97` |
| `i_dev_entry` | input | [37:0] | CLK-CORE | bus | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:98` |
| `o_daa_valid` | output | 1 | CLK-CORE | level or pulse | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:99` |
| `o_daa_data` | output | [71:0] | CLK-CORE | bus | custom | Command queue, device table and address assignment result | `rtl/m_i3c_ctrl_cmd.sv:100` |
| `i_tx_valid` | input | 1 | CLK-CORE | level or pulse | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:103` |
| `i_tx_data` | input | [31:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:104` |
| `o_tx_ready` | output | 1 | CLK-CORE | level or pulse | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:105` |
| `i_tx_level` | input | [8:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:106` |
| `i_tx_start_lvl` | input | [8:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:107` |
| `o_rx_valid` | output | 1 | CLK-CORE | level or pulse | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:108` |
| `o_rx_data` | output | [31:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:109` |
| `i_rx_ready` | input | 1 | CLK-CORE | level or pulse | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:110` |
| `i_rx_free` | input | [8:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:111` |
| `i_rx_start_lvl` | input | [8:0] | CLK-CORE | bus | custom | Data queues | `rtl/m_i3c_ctrl_cmd.sv:112` |
| `o_resp_valid` | output | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:115` |
| `o_resp_data` | output | [31:0] | CLK-CORE | bus | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:116` |
| `i_resp_full` | input | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:117` |
| `o_ibi_valid` | output | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:118` |
| `o_ibi_data` | output | [32:0] | CLK-CORE | bus | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:119` |
| `i_ibi_full` | input | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:120` |
| `i_ibi_dat_full` | input | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:121` |
| `i_ibi_clr` | input | 1 | CLK-CORE | level or pulse | custom | Response queue and in-band interrupt queue (bit 32 marks a status word) | `rtl/m_i3c_ctrl_cmd.sv:122` |
| `i_bt_start` | input | 1 | CLK-CORE | level or pulse | custom | HDR-BT start: abort, length, bytes 3 to 0, address, rate, options; result: done, error, length | `rtl/m_i3c_ctrl_cmd.sv:125` |
| `i_bt_cmd` | input | [63:0] | CLK-CORE | bus | custom | HDR-BT start: abort, length, bytes 3 to 0, address, rate, options; result: done, error, length | `rtl/m_i3c_ctrl_cmd.sv:126` |
| `o_bt_result` | output | [20:0] | CLK-CORE | bus | custom | HDR-BT start: abort, length, bytes 3 to 0, address, rate, options; result: done, error, length | `rtl/m_i3c_ctrl_cmd.sv:127` |
| `i_bus_en` | input | 1 | CLK-CORE | level or pulse | custom | Control, busy flag and events | `rtl/m_i3c_ctrl_cmd.sv:130` |
| `i_ver_eff` | input | [1:0] | CLK-CORE | bus | custom | Control, busy flag and events | `rtl/m_i3c_ctrl_cmd.sv:131` |
| `o_ctrl_busy` | output | 1 | CLK-CORE | level or pulse | custom | Control, busy flag and events | `rtl/m_i3c_ctrl_cmd.sv:132` |
| `o_cmd_event` | output | [7:0] | CLK-CORE | bus | custom | Control, busy flag and events | `rtl/m_i3c_ctrl_cmd.sv:133` |
| `o_sc_event` | output | [12:0] | CLK-CORE | bus | custom | Control, busy flag and events | `rtl/m_i3c_ctrl_cmd.sv:134` |
| `o_bit_valid` | output | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:137` |
| `o_bit_op` | output | [2:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:138` |
| `o_bit_data` | output | [1:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:139` |
| `o_bit_mode` | output | [1:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:140` |
| `o_bit_timing` | output | [3:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:141` |
| `i_bit_ready` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:142` |
| `i_bit_done` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:143` |
| `i_bit_rdata` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:144` |
| `i_bit_arb_lost` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:145` |
| `i_bus_state` | input | [3:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:146` |
| `o_role_op` | output | [1:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:147` |
| `i_role_state` | input | [2:0] | CLK-CORE | bus | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:148` |
| `i_role_ce3` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:149` |
| `i_tick` | input | 1 | CLK-CORE | level or pulse | custom | Bit engine | `rtl/m_i3c_ctrl_cmd.sv:150` |
| `o_hdr_start` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:153` |
| `o_hdr_leave` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:154` |
| `o_hdr_mode` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:155` |
| `o_hdr_cmd` | output | [39:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:156` |
| `o_hdr_len` | output | [15:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:157` |
| `o_hdr_keep` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:158` |
| `o_hdr_crc32` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:159` |
| `o_hdr_dly_off` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:160` |
| `o_hdr_old_frm` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:161` |
| `o_hdr_end_cfg` | output | [2:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:162` |
| `o_hdr_abort` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:163` |
| `o_hdr_blk_ok` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:164` |
| `o_hdr_tx_valid` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:165` |
| `o_hdr_tx_data` | output | [7:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:166` |
| `i_hdr_tx_ready` | input | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:167` |
| `i_hdr_rx_valid` | input | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:168` |
| `i_hdr_rx_data` | input | [7:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:169` |
| `o_hdr_rx_ready` | output | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:170` |
| `i_hdr_stall` | input | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:171` |
| `i_hdr_done` | input | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:172` |
| `i_hdr_err` | input | [3:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:173` |
| `i_hdr_kept` | input | 1 | CLK-CORE | level or pulse | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:174` |
| `i_hdr_cnt` | input | [15:0] | CLK-CORE | bus | custom | HDR engine | `rtl/m_i3c_ctrl_cmd.sv:175` |
| `i_role_take_req` | input | 1 | CLK-CORE | level or pulse | custom | Role change | `rtl/m_i3c_ctrl_cmd.sv:178` |
| `o_role_give_req` | output | 1 | CLK-CORE | level or pulse | custom | Role change | `rtl/m_i3c_ctrl_cmd.sv:179` |
| `o_role_active` | output | 1 | CLK-CORE | level or pulse | custom | Role change | `rtl/m_i3c_ctrl_cmd.sv:180` |
| `i_cfg_run` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:183` |
| `i_cfg_hc_abort` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:184` |
| `i_cfg_pio_abort` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:185` |
| `i_cfg_halt_to` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:186` |
| `i_cfg_hj_nack` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:187` |
| `i_cfg_iba_inc` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:188` |
| `i_cfg_halted` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:189` |
| `o_we_halted` | output | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:190` |
| `i_cfg_ntf` | input | [2:0] | CLK-CORE | bus | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:191` |
| `i_cfg_bus_type` | input | [1:0] | CLK-CORE | bus | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:192` |
| `i_cfg_i2c_dev` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:193` |
| `i_cfg_ibi_seg` | input | [7:0] | CLK-CORE | bus | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:194` |
| `i_cfg_stall_limit` | input | [13:0] | CLK-CORE | bus | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:195` |
| `i_cfg_acr_op` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:196` |
| `i_cfg_prime` | input | 1 | CLK-CORE | level or pulse | custom | Settings; i_cfg_ntf is the report enable of refused {interrupt, role request, Hot-Join} | `rtl/m_i3c_ctrl_cmd.sv:197` |
| `o_sts_tid` | output | [3:0] | CLK-CORE | bus | custom | Debug status | `rtl/m_i3c_ctrl_cmd.sv:200` |
| `o_sts_state` | output | [5:0] | CLK-CORE | bus | custom | Debug status | `rtl/m_i3c_ctrl_cmd.sv:201` |
| `o_sts_xfer` | output | [5:0] | CLK-CORE | bus | custom | Debug status | `rtl/m_i3c_ctrl_cmd.sv:202` |
| `o_sts_ce2` | output | [7:0] | CLK-CORE | bus | custom | Debug status | `rtl/m_i3c_ctrl_cmd.sv:203` |

Parameters: `PARA_EN_CTRL` = 32'd1, `PARA_EN_HANDOFF` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1, `PARA_DEV_NUM` = 32'd16.

### 5.4 `m_i3c_ctrl_hdr`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_hdr.sv:66` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_ctrl_hdr.sv:67` |
| `i_soft_rst` | input | 1 | CLK-CORE | level or pulse | custom | Clock and reset | `rtl/m_i3c_ctrl_hdr.sv:68` |
| `i_hdr_start` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:71` |
| `i_hdr_leave` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:72` |
| `i_hdr_mode` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:73` |
| `i_hdr_cmd` | input | [39:0] | CLK-CORE | bus | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:74` |
| `i_hdr_len` | input | [15:0] | CLK-CORE | bus | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:75` |
| `i_hdr_keep` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:76` |
| `i_hdr_crc32` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:77` |
| `i_hdr_dly_off` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:78` |
| `i_hdr_old_frm` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:79` |
| `i_hdr_end_cfg` | input | [2:0] | CLK-CORE | bus | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:80` |
| `i_hdr_abort` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:81` |
| `i_hdr_blk_ok` | input | 1 | CLK-CORE | level or pulse | custom | Transfer control of the command engine; the fields are stable during a transfer | `rtl/m_i3c_ctrl_hdr.sv:82` |
| `i_hdr_tx_valid` | input | 1 | CLK-CORE | level or pulse | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:85` |
| `i_hdr_tx_data` | input | [7:0] | CLK-CORE | bus | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:86` |
| `o_hdr_tx_ready` | output | 1 | CLK-CORE | level or pulse | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:87` |
| `o_hdr_rx_valid` | output | 1 | CLK-CORE | level or pulse | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:88` |
| `o_hdr_rx_data` | output | [7:0] | CLK-CORE | bus | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:89` |
| `i_hdr_rx_ready` | input | 1 | CLK-CORE | level or pulse | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:90` |
| `o_hdr_stall` | output | 1 | CLK-CORE | level or pulse | custom | Byte stream | `rtl/m_i3c_ctrl_hdr.sv:91` |
| `o_hdr_done` | output | 1 | CLK-CORE | level or pulse | custom | Result | `rtl/m_i3c_ctrl_hdr.sv:94` |
| `o_hdr_err` | output | [3:0] | CLK-CORE | bus | custom | Result | `rtl/m_i3c_ctrl_hdr.sv:95` |
| `o_hdr_kept` | output | 1 | CLK-CORE | level or pulse | custom | Result | `rtl/m_i3c_ctrl_hdr.sv:96` |
| `o_hdr_cnt` | output | [15:0] | CLK-CORE | bus | custom | Result | `rtl/m_i3c_ctrl_hdr.sv:97` |
| `o_pair_valid` | output | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:100` |
| `o_pair_patt` | output | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:101` |
| `o_pair_data` | output | [1:0] | CLK-CORE | bus | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:102` |
| `o_pair_oe` | output | [1:0] | CLK-CORE | bus | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:103` |
| `o_pair_pu` | output | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:104` |
| `i_pair_ready` | input | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:105` |
| `i_pair_done` | input | 1 | CLK-CORE | level or pulse | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:106` |
| `i_pair_rdata` | input | [1:0] | CLK-CORE | bus | custom | Bit pairs of the bit engine | `rtl/m_i3c_ctrl_hdr.sv:107` |

Parameters: `PARA_EN_CTRL` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1.

### 5.5 `m_i3c_fifo`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_fifo.sv:35` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_fifo.sv:36` |
| `i_push` | input | 1 | CLK-CORE | level or pulse | custom | Push port | `rtl/m_i3c_fifo.sv:39` |
| `i_push_data` | input | [PARA_WIDTH-1:0] | CLK-CORE | bus | custom | Push port | `rtl/m_i3c_fifo.sv:40` |
| `i_push_head` | input | 1 | CLK-CORE | level or pulse | custom | Push port | `rtl/m_i3c_fifo.sv:41` |
| `o_full` | output | 1 | CLK-CORE | level or pulse | custom | Push port | `rtl/m_i3c_fifo.sv:42` |
| `o_dat_full` | output | 1 | CLK-CORE | level or pulse | custom | Push port | `rtl/m_i3c_fifo.sv:43` |
| `i_pop` | input | 1 | CLK-CORE | level or pulse | custom | Pop port | `rtl/m_i3c_fifo.sv:46` |
| `o_valid` | output | 1 | CLK-CORE | level or pulse | custom | Pop port | `rtl/m_i3c_fifo.sv:47` |
| `o_pop_data` | output | [PARA_WIDTH-1:0] | CLK-CORE | bus | custom | Pop port | `rtl/m_i3c_fifo.sv:48` |
| `o_level` | output | [LPARA_AW:0] | CLK-CORE | bus | custom | Fill level and clear | `rtl/m_i3c_fifo.sv:51` |
| `i_clr` | input | 1 | CLK-CORE | level or pulse | custom | Fill level and clear | `rtl/m_i3c_fifo.sv:52` |

Parameters: `PARA_DEPTH` = 32'd16, `PARA_WIDTH` = 32'd32, `PARA_MEM_TYPE` = 32'd0, `PARA_GROUP` = 32'd0.

### 5.6 `m_i3c_host`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_host.sv:117` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_host.sv:118` |
| `i_reg_wr_en` | input | 1 | CLK-CORE | level or pulse | custom | Register events of the register block | `rtl/m_i3c_host.sv:121` |
| `i_reg_wr_addr` | input | [15:0] | CLK-CORE | bus | custom | Register events of the register block | `rtl/m_i3c_host.sv:122` |
| `i_reg_rd_en` | input | 1 | CLK-CORE | level or pulse | custom | Register events of the register block | `rtl/m_i3c_host.sv:123` |
| `i_reg_rd_addr` | input | [15:0] | CLK-CORE | bus | custom | Register events of the register block | `rtl/m_i3c_host.sv:124` |
| `i_cfg_cmd_port` | input | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:127` |
| `i_cfg_data_port` | input | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:128` |
| `o_we_data_port` | output | 1 | CLK-CORE | level or pulse | custom | Queue port registers | `rtl/m_i3c_host.sv:129` |
| `o_ld_data_port` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:130` |
| `i_cfg_tgt_tx_port` | input | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:131` |
| `o_sts_resp_port` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:132` |
| `o_sts_ibi_port` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:133` |
| `o_sts_tgt_rx_port` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:134` |
| `o_sts_tgt_msg` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:135` |
| `o_sts_tgt_cmd` | output | [31:0] | CLK-CORE | bus | custom | Queue port registers | `rtl/m_i3c_host.sv:136` |
| `i_cfg_pio_en` | input | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:139` |
| `i_cfg_bus_en` | input | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:140` |
| `o_we_bus_en` | output | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:141` |
| `o_ld_bus_en` | output | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:142` |
| `i_cfg_tgt_en` | input | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:143` |
| `i_cfg_sc_en` | input | [1:0] | CLK-CORE | bus | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:144` |
| `i_cfg_hc_rst` | input | [5:0] | CLK-CORE | bus | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:145` |
| `o_we_hc_rst` | output | [5:0] | CLK-CORE | bus | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:146` |
| `i_cfg_tgt_rx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:147` |
| `i_cfg_tgt_tx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:148` |
| `o_we_tgt_rx_rst` | output | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:149` |
| `o_we_tgt_tx_rst` | output | 1 | CLK-CORE | level or pulse | custom | Enables, queue resets and their hardware loads | `rtl/m_i3c_host.sv:150` |
| `i_cfg_que_thr` | input | [23:0] | CLK-CORE | bus | custom | Thresholds and DMA enables | `rtl/m_i3c_host.sv:153` |
| `i_cfg_buf_thr` | input | [11:0] | CLK-CORE | bus | custom | Thresholds and DMA enables | `rtl/m_i3c_host.sv:154` |
| `i_cfg_tgt_thr` | input | [5:0] | CLK-CORE | bus | custom | Thresholds and DMA enables | `rtl/m_i3c_host.sv:155` |
| `i_cfg_dma_en` | input | [3:0] | CLK-CORE | bus | custom | Thresholds and DMA enables | `rtl/m_i3c_host.sv:156` |
| `i_cfg_irq_raw` | input | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:159` |
| `i_cfg_irq_en` | input | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:160` |
| `i_cfg_irq_inj` | input | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:161` |
| `o_we_irq_raw` | output | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:162` |
| `o_sts_irq` | output | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:163` |
| `i_cfg_hci_sts` | input | [3:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:164` |
| `i_cfg_hci_sts_en` | input | [3:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:165` |
| `i_cfg_hci_sig_en` | input | [3:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:166` |
| `i_cfg_hci_frc` | input | [3:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:167` |
| `o_we_hci_sts` | output | [3:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:168` |
| `i_cfg_pio_sts` | input | [1:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:169` |
| `i_cfg_pio_sts_en` | input | [6:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:170` |
| `i_cfg_pio_sig_en` | input | [6:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:171` |
| `i_cfg_pio_frc` | input | [6:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:172` |
| `o_we_pio_sts` | output | [1:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:173` |
| `o_sts_pio_lvl` | output | [4:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:174` |
| `i_cfg_sc_int` | input | [12:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:175` |
| `i_cfg_sc_int_en` | input | [12:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:176` |
| `i_cfg_sc_frc` | input | [12:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:177` |
| `o_we_sc_int` | output | [12:0] | CLK-CORE | bus | custom | Interrupt registers of the controller side | `rtl/m_i3c_host.sv:178` |
| `i_cfg_tgt_irq_raw` | input | [13:0] | CLK-CORE | bus | custom | Interrupt registers of the target side | `rtl/m_i3c_host.sv:181` |
| `i_cfg_tgt_irq_en` | input | [13:0] | CLK-CORE | bus | custom | Interrupt registers of the target side | `rtl/m_i3c_host.sv:182` |
| `i_cfg_tgt_irq_inj` | input | [13:0] | CLK-CORE | bus | custom | Interrupt registers of the target side | `rtl/m_i3c_host.sv:183` |
| `o_we_tgt_irq_raw` | output | [13:0] | CLK-CORE | bus | custom | Interrupt registers of the target side | `rtl/m_i3c_host.sv:184` |
| `o_sts_tgt_irq` | output | [13:0] | CLK-CORE | bus | custom | Interrupt registers of the target side | `rtl/m_i3c_host.sv:185` |
| `o_sts_dbg_que` | output | [28:0] | CLK-CORE | bus | custom | Fill levels for software | `rtl/m_i3c_host.sv:188` |
| `o_sts_dbg_buf` | output | [15:0] | CLK-CORE | bus | custom | Fill levels for software | `rtl/m_i3c_host.sv:189` |
| `o_sts_tgt_lvl` | output | [19:0] | CLK-CORE | bus | custom | Fill levels for software | `rtl/m_i3c_host.sv:190` |
| `i_cfg_ver_sel` | input | [1:0] | CLK-CORE | bus | custom | Protocol version | `rtl/m_i3c_host.sv:193` |
| `o_ver_eff` | output | [1:0] | CLK-CORE | bus | custom | Protocol version | `rtl/m_i3c_host.sv:194` |
| `i_cfg_tgt_ddr_en` | input | 1 | CLK-CORE | level or pulse | custom | Protocol version | `rtl/m_i3c_host.sv:195` |
| `i_cfg_tgt_bt_en` | input | 1 | CLK-CORE | level or pulse | custom | Protocol version | `rtl/m_i3c_host.sv:196` |
| `o_tgt_ddr_en` | output | 1 | CLK-CORE | level or pulse | custom | Protocol version | `rtl/m_i3c_host.sv:197` |
| `o_tgt_bt_en` | output | 1 | CLK-CORE | level or pulse | custom | Protocol version | `rtl/m_i3c_host.sv:198` |
| `i_cfg_dat_i2c` | input | [PARA_DEV_NUM-1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:201` |
| `i_cfg_dat_retry` | input | [PARA_DEV_NUM-1:0][1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:202` |
| `i_cfg_dat_da_par` | input | [PARA_DEV_NUM-1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:203` |
| `i_cfg_dat_da` | input | [PARA_DEV_NUM-1:0][6:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:204` |
| `i_cfg_dat_crr_rej` | input | [PARA_DEV_NUM-1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:205` |
| `i_cfg_dat_ibi_rej` | input | [PARA_DEV_NUM-1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:206` |
| `i_cfg_dat_ibi_pl` | input | [PARA_DEV_NUM-1:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:207` |
| `i_cfg_dat_sa` | input | [PARA_DEV_NUM-1:0][6:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:208` |
| `o_sts_dct_ph` | output | [PARA_DEV_NUM-1:0][31:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:209` |
| `o_sts_dct_pl` | output | [PARA_DEV_NUM-1:0][15:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:210` |
| `o_sts_dct_bcr` | output | [PARA_DEV_NUM-1:0][7:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:211` |
| `o_sts_dct_dcr` | output | [PARA_DEV_NUM-1:0][7:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:212` |
| `o_sts_dct_da` | output | [PARA_DEV_NUM-1:0][7:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:213` |
| `i_cfg_tbl_idx` | input | [4:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:214` |
| `o_we_tbl_idx` | output | 1 | CLK-CORE | level or pulse | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:215` |
| `o_ld_tbl_idx` | output | [4:0] | CLK-CORE | bus | custom | Device address table and device characteristics table | `rtl/m_i3c_host.sv:216` |
| `i_cfg_bt_tid` | input | [3:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:219` |
| `i_cfg_bt_addr` | input | [6:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:220` |
| `i_cfg_bt_rate` | input | [2:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:221` |
| `i_cfg_bt_opt` | input | [4:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:222` |
| `i_cfg_bt_bytes` | input | [31:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:223` |
| `i_cfg_bt_len` | input | [15:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:224` |
| `i_cfg_bt_start` | input | 1 | CLK-CORE | level or pulse | custom | HDR-BT registers | `rtl/m_i3c_host.sv:225` |
| `i_cfg_bt_abort` | input | 1 | CLK-CORE | level or pulse | custom | HDR-BT registers | `rtl/m_i3c_host.sv:226` |
| `o_clr_bt_start` | output | 1 | CLK-CORE | level or pulse | custom | HDR-BT registers | `rtl/m_i3c_host.sv:227` |
| `o_clr_bt_abort` | output | 1 | CLK-CORE | level or pulse | custom | HDR-BT registers | `rtl/m_i3c_host.sv:228` |
| `o_sts_bt` | output | [24:0] | CLK-CORE | bus | custom | HDR-BT registers | `rtl/m_i3c_host.sv:229` |
| `o_cmd_valid` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:232` |
| `o_cmd_data` | output | [63:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:233` |
| `i_cmd_ready` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:234` |
| `o_tx_valid` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:235` |
| `o_tx_data` | output | [31:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:236` |
| `i_tx_ready` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:237` |
| `o_tx_level` | output | [8:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:238` |
| `o_tx_start_lvl` | output | [8:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:239` |
| `i_rx_valid` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:240` |
| `i_rx_data` | input | [31:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:241` |
| `o_rx_ready` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:242` |
| `o_rx_free` | output | [8:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:243` |
| `o_rx_start_lvl` | output | [8:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:244` |
| `i_resp_valid` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:245` |
| `i_resp_data` | input | [31:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:246` |
| `o_resp_full` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:247` |
| `i_ibi_valid` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:248` |
| `i_ibi_data` | input | [32:0] | CLK-CORE | bus | custom | Command engine: queues | `rtl/m_i3c_host.sv:249` |
| `o_ibi_full` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:250` |
| `o_ibi_dat_full` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: queues | `rtl/m_i3c_host.sv:251` |
| `o_bus_en` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:254` |
| `o_soft_rst` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:255` |
| `i_ctrl_busy` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:256` |
| `i_dev_search` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:257` |
| `i_dev_idx` | input | [4:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:258` |
| `i_dev_addr` | input | [6:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:259` |
| `o_dev_entry` | output | [37:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:260` |
| `i_daa_valid` | input | 1 | CLK-CORE | level or pulse | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:261` |
| `i_daa_data` | input | [71:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:262` |
| `i_cmd_event` | input | [7:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:263` |
| `i_sc_event_ctrl` | input | [12:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:264` |
| `i_sc_event_tgt` | input | [5:0] | CLK-CORE | bus | custom | Command engine: control, device entry, address assignment result and events | `rtl/m_i3c_host.sv:265` |
| `i_tgt_max_we` | input | 1 | CLK-CORE | level or pulse | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:268` |
| `i_tgt_max` | input | [31:0] | CLK-CORE | bus | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:269` |
| `i_own_addr_we` | input | 1 | CLK-CORE | level or pulse | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:270` |
| `i_own_addr` | input | [7:0] | CLK-CORE | bus | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:271` |
| `o_we_tgt_max` | output | 1 | CLK-CORE | level or pulse | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:272` |
| `o_ld_tgt_max` | output | [31:0] | CLK-CORE | bus | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:273` |
| `o_we_hc_addr` | output | 1 | CLK-CORE | level or pulse | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:274` |
| `o_ld_hc_addr` | output | [7:0] | CLK-CORE | bus | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:275` |
| `o_we_acr_op` | output | 1 | CLK-CORE | level or pulse | custom | Values that the bus changes: length limits {mrl, mwl}, own dynamic address {valid, address} | `rtl/m_i3c_host.sv:276` |
| `o_bt_start` | output | 1 | CLK-CORE | level or pulse | custom | Command engine: HDR-BT transfer | `rtl/m_i3c_host.sv:279` |
| `o_bt_cmd` | output | [63:0] | CLK-CORE | bus | custom | Command engine: HDR-BT transfer | `rtl/m_i3c_host.sv:280` |
| `i_bt_result` | input | [20:0] | CLK-CORE | bus | custom | Command engine: HDR-BT transfer | `rtl/m_i3c_host.sv:281` |
| `o_tgt_tx_valid` | output | 1 | CLK-CORE | level or pulse | custom | Target core | `rtl/m_i3c_host.sv:284` |
| `o_tgt_tx_data` | output | [31:0] | CLK-CORE | bus | custom | Target core | `rtl/m_i3c_host.sv:285` |
| `i_tgt_tx_ready` | input | 1 | CLK-CORE | level or pulse | custom | Target core | `rtl/m_i3c_host.sv:286` |
| `i_tgt_rx_valid` | input | 1 | CLK-CORE | level or pulse | custom | Target core | `rtl/m_i3c_host.sv:287` |
| `i_tgt_rx_data` | input | [31:0] | CLK-CORE | bus | custom | Target core | `rtl/m_i3c_host.sv:288` |
| `o_tgt_rx_ready` | output | 1 | CLK-CORE | level or pulse | custom | Target core | `rtl/m_i3c_host.sv:289` |
| `o_tgt_arm` | output | 1 | CLK-CORE | level or pulse | custom | Target core | `rtl/m_i3c_host.sv:290` |
| `i_tgt_event` | input | [11:0] | CLK-CORE | bus | custom | Target core | `rtl/m_i3c_host.sv:291` |
| `i_tgt_msg` | input | [63:0] | CLK-CORE | bus | custom | Target core | `rtl/m_i3c_host.sv:292` |
| `o_dma_tx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:295` |
| `i_dma_tx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:296` |
| `o_dma_rx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:297` |
| `i_dma_rx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:298` |
| `o_dma_tgt_tx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:299` |
| `i_dma_tgt_tx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:300` |
| `o_dma_tgt_rx_req` | output | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:301` |
| `i_dma_tgt_rx_ack` | input | 1 | CLK-CORE | level or pulse | custom | DMA handshake | `rtl/m_i3c_host.sv:302` |
| `o_int_hci` | output | 1 | CLK-CORE | level or pulse | custom | Interrupts | `rtl/m_i3c_host.sv:305` |
| `o_int_tgt` | output | 1 | CLK-CORE | level or pulse | custom | Interrupts | `rtl/m_i3c_host.sv:306` |

Parameters: `PARA_MAX_VER` = 32'd2, `PARA_EN_CTRL` = 32'd1, `PARA_EN_TGT` = 32'd1, `PARA_EN_HANDOFF` = 32'd1, `PARA_EN_HOT_JOIN` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1, `PARA_GRP_NUM` = 32'd2, `PARA_VTGT_NUM` = 32'd2, `PARA_DEV_NUM` = 32'd16, `PARA_CMD_DEPTH` = 32'd16, `PARA_RESP_DEPTH` = 32'd16, `PARA_IBI_DEPTH` = 32'd16, `PARA_TX_DEPTH` = 32'd64, `PARA_RX_DEPTH` = 32'd64, `PARA_TGT_TX_DEPTH` = 32'd64, `PARA_TGT_RX_DEPTH` = 32'd64, `PARA_MEM_TYPE` = 32'd0.

### 5.7 `m_i3c_mem`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock | `rtl/m_i3c_mem.sv:32` |
| `i_wr_en` | input | 1 | CLK-CORE | level or pulse | custom | Write port | `rtl/m_i3c_mem.sv:35` |
| `i_wr_addr` | input | [LPARA_AW-1:0] | CLK-CORE | bus | custom | Write port | `rtl/m_i3c_mem.sv:36` |
| `i_wr_data` | input | [PARA_WIDTH-1:0] | CLK-CORE | bus | custom | Write port | `rtl/m_i3c_mem.sv:37` |
| `i_rd_en` | input | 1 | CLK-CORE | level or pulse | custom | Read port | `rtl/m_i3c_mem.sv:40` |
| `i_rd_addr` | input | [LPARA_AW-1:0] | CLK-CORE | bus | custom | Read port | `rtl/m_i3c_mem.sv:41` |
| `o_rd_data` | output | [PARA_WIDTH-1:0] | CLK-CORE | bus | custom | Read port | `rtl/m_i3c_mem.sv:42` |

Parameters: `PARA_DEPTH` = 32'd16, `PARA_WIDTH` = 32'd32, `PARA_MEM_TYPE` = 32'd0.

### 5.8 `m_i3c_pad`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_pad.sv:29` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clock and reset | `rtl/m_i3c_pad.sv:30` |
| `i_ctrl_scl` | input | 1 | CLK-CORE | level or pulse | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:33` |
| `i_ctrl_scl_oe` | input | 1 | CLK-CORE | level or pulse | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:34` |
| `i_ctrl_sda` | input | 1 | CLK-CORE | level or pulse | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:35` |
| `i_ctrl_sda_oe` | input | 1 | CLK-CORE | level or pulse | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:36` |
| `i_ctrl_pu_en` | input | [1:0] | CLK-CORE | bus | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:37` |
| `i_ctrl_hk_en` | input | [1:0] | CLK-CORE | bus | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:38` |
| `i_drv_sel` | input | [1:0] | CLK-CORE | bus | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:39` |
| `i_role_sel` | input | 1 | CLK-CORE | level or pulse | custom | Controller request, registered in the core domain; vectors are {SDA, SCL} | `rtl/m_i3c_pad.sv:40` |
| `o_scl_sync` | output | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_pad.sv:43` |
| `o_sda_sync` | output | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_pad.sv:44` |
| `i_tgt_sda` | input | [1:0] | CLK-CORE | bus | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:47` |
| `i_tgt_sda_oe` | input | [1:0] | CLK-CORE | bus | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:48` |
| `i_tgt_oe_wait` | input | 1 | CLK-CORE | level or pulse | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:49` |
| `i_tgt_one_n` | input | [1:0] | CLK-CORE | bus | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:50` |
| `i_tgt_flt_dis` | input | 1 | CLK-CORE | level or pulse | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:51` |
| `i_start_set` | input | 1 | CLK-CORE | level or pulse | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:52` |
| `i_start_clr` | input | 1 | CLK-CORE | level or pulse | custom | Target request; vectors are {falling edge flop, rising edge flop} | `rtl/m_i3c_pad.sv:53` |
| `o_clk_scl` | output | 1 | CLK-CORE | clock/reset | custom | Clocks, reset and data of the pin domains | `rtl/m_i3c_pad.sv:56` |
| `o_clk_sda` | output | 1 | CLK-CORE | clock/reset | custom | Clocks, reset and data of the pin domains | `rtl/m_i3c_pad.sv:57` |
| `o_rst_n_scl` | output | 1 | CLK-CORE | clock/reset | custom | Clocks, reset and data of the pin domains | `rtl/m_i3c_pad.sv:58` |
| `o_sda_pin` | output | 1 | CLK-CORE | level or pulse | custom | Clocks, reset and data of the pin domains | `rtl/m_i3c_pad.sv:59` |
| `i_cfg_bus_type` | input | [1:0] | CLK-CORE | bus | custom | Settings, quasi-static | `rtl/m_i3c_pad.sv:62` |
| `i_cfg_flt_keep` | input | 1 | CLK-CORE | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_pad.sv:63` |
| `i_cfg_hk_off` | input | 1 | CLK-CORE | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_pad.sv:64` |
| `i_cfg_i2c_scl_pu` | input | 1 | CLK-CORE | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_pad.sv:65` |
| `i_cfg_i2c_sda_pu` | input | 1 | CLK-CORE | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_pad.sv:66` |
| `o_sts_flt_dis` | output | 1 | CLK-CORE | level or pulse | custom | Status for the register block: filter bypass, SDA enable, SCL enable | `rtl/m_i3c_pad.sv:69` |
| `o_sts_sda_oe` | output | 1 | CLK-CORE | level or pulse | custom | Status for the register block: filter bypass, SDA enable, SCL enable | `rtl/m_i3c_pad.sv:70` |
| `o_sts_scl_oe` | output | 1 | CLK-CORE | level or pulse | custom | Status for the register block: filter bypass, SDA enable, SCL enable | `rtl/m_i3c_pad.sv:71` |
| `i_pad_scl` | input | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:74` |
| `i_pad_sda` | input | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:75` |
| `o_pad_scl` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:76` |
| `o_pad_scl_oe` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:77` |
| `o_pad_sda` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:78` |
| `o_pad_sda_oe` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:79` |
| `o_pad_scl_pu_en` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:80` |
| `o_pad_scl_hk_en` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:81` |
| `o_pad_sda_pu_en` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:82` |
| `o_pad_sda_hk_en` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:83` |
| `o_pad_drv_sel` | output | [1:0] | pin, asynchronous | bus | custom | Pins | `rtl/m_i3c_pad.sv:84` |
| `o_pad_flt_dis` | output | 1 | pin, asynchronous | level or pulse | custom | Pins | `rtl/m_i3c_pad.sv:85` |
| `i_dft_scan_mode` | input | 1 | scan | level or pulse | custom | Scan | `rtl/m_i3c_pad.sv:88` |
| `i_dft_scan_en` | input | 1 | scan | level or pulse | custom | Scan | `rtl/m_i3c_pad.sv:89` |
| `i_dft_scan_clk` | input | 1 | scan | clock/reset | custom | Scan | `rtl/m_i3c_pad.sv:90` |
| `i_dft_scan_rst_n` | input | 1 | scan | clock/reset | custom | Scan | `rtl/m_i3c_pad.sv:91` |

Parameters: `PARA_EN_CTRL` = 32'd1, `PARA_EN_TGT` = 32'd1.

### 5.9 `m_i3c_tgt_ccc`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Clock, reset and switch-off | `rtl/m_i3c_tgt_ccc.sv:70` |
| `i_rst_n_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Clock, reset and switch-off | `rtl/m_i3c_tgt_ccc.sv:71` |
| `i_tgt_clr` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Clock, reset and switch-off | `rtl/m_i3c_tgt_ccc.sv:72` |
| `i_ccc_valid` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:75` |
| `i_ccc_byte` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:76` |
| `i_ccc_start` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:77` |
| `i_ccc_hdr` | input | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:78` |
| `i_ccc_dyn_hit` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:79` |
| `i_ccc_sa_hit` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:80` |
| `i_ccc_grp_hit` | input | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:81` |
| `i_ccc_rstart` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:82` |
| `i_ccc_fresh` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:83` |
| `i_ccc_stop` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:84` |
| `i_ccc_hdr_on` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:85` |
| `i_ccc_tx_pop` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:86` |
| `i_ccc_tx_end` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:87` |
| `i_ccc_err` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:88` |
| `i_ccc_rst_patt` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and headers of u_tgt_sdr, valid before the SCL falling edge that uses them | `rtl/m_i3c_tgt_ccc.sv:89` |
| `i_daa_step` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Address assignment: one step for each SCL falling edge of the procedure | `rtl/m_i3c_tgt_ccc.sv:92` |
| `i_sda_pin` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Address assignment: one step for each SCL falling edge of the procedure | `rtl/m_i3c_tgt_ccc.sv:93` |
| `o_ccc_tx_byte` | output | [8:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:96` |
| `o_ccc_ack` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:97` |
| `o_ccc_code_st` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:98` |
| `o_ccc_dir_st` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:99` |
| `o_ccc_sw` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:100` |
| `o_ccc_code` | output | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:101` |
| `o_daa_on` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:102` |
| `o_daa_low` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:103` |
| `o_ccc_event` | output | [5:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Reply, acknowledge and state for u_tgt_sdr | `rtl/m_i3c_tgt_ccc.sv:104` |
| `o_dyn_addr` | output | [3:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Addresses, {valid, address} | `rtl/m_i3c_tgt_ccc.sv:107` |
| `o_grp_addr` | output | [15:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Addresses, {valid, address} | `rtl/m_i3c_tgt_ccc.sv:108` |
| `o_ccc_ibi_on` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:111` |
| `o_ccc_crr_on` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:112` |
| `o_ccc_hj_on` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:113` |
| `o_ccc_act_sts` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:114` |
| `o_ccc_rst_act` | output | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:115` |
| `o_ccc_escal` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:116` |
| `o_ccc_mrl` | output | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:117` |
| `o_ccc_mwl` | output | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:118` |
| `o_ccc_acc_nak` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:119` |
| `o_ccc_end_crc` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings made by the controller | `rtl/m_i3c_tgt_ccc.sv:120` |
| `i_cfg_ent_on` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:123` |
| `i_cfg_sa_vld` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:124` |
| `i_cfg_sa` | input | [3:0][6:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:125` |
| `i_cfg_pid` | input | [3:0][47:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:126` |
| `i_cfg_bcr` | input | [3:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:127` |
| `i_cfg_dcr` | input | [3:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Identity of the virtual targets | `rtl/m_i3c_tgt_ccc.sv:128` |
| `i_cfg_per_time` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:131` |
| `i_cfg_chip_time` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:132` |
| `i_cfg_gcap1` | input | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:133` |
| `i_cfg_gcap2` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:134` |
| `i_cfg_sc_on` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:135` |
| `i_cfg_daa_ent` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:136` |
| `i_cfg_daa_dasa` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:137` |
| `i_cfg_daa_aasa` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:138` |
| `i_cfg_rst_chip` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:139` |
| `i_cfg_clr_da` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:140` |
| `i_daa_ok` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:141` |
| `i_da_pre_toggle` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:142` |
| `i_da_pre_addr` | input | [6:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:143` |
| `i_cfg_mrl` | input | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:144` |
| `i_cfg_mwl` | input | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:145` |
| `i_cfg_ibi_len` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:146` |
| `i_cfg_turn` | input | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:147` |
| `i_cfg_rd_max` | input | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:148` |
| `i_cfg_wr_max` | input | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:149` |
| `i_cfg_ddr_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:150` |
| `i_cfg_bt_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:151` |
| `i_cfg_ver_eff` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Options of the target | `rtl/m_i3c_tgt_ccc.sv:152` |
| `i_sts_vendor` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:155` |
| `i_sts_act_mode` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:156` |
| `i_sts_pend` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:157` |
| `i_sts_slept` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:158` |
| `i_sts_dly_nak` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:159` |
| `i_sts_acc_ok` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Live status, already in the SCL domain | `rtl/m_i3c_tgt_ccc.sv:160` |

Parameters: `PARA_EN_TGT` = 32'd1, `PARA_MAX_VER` = 32'd2, `PARA_GRP_NUM` = 32'd2, `PARA_VTGT_NUM` = 32'd2, `PARA_EN_HANDOFF` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1.

### 5.10 `m_i3c_tgt_core`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_core` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_tgt_core.sv:70` |
| `i_rst_n_core` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_tgt_core.sv:71` |
| `i_clk_scl` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_tgt_core.sv:72` |
| `i_rst_n_scl` | input | 1 | CLK-CORE | clock/reset | custom | Clocks and resets | `rtl/m_i3c_tgt_core.sv:73` |
| `i_tgt_tx_valid` | input | 1 | CLK-CORE | level or pulse | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:76` |
| `i_tgt_tx_data` | input | [31:0] | CLK-CORE | bus | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:77` |
| `o_tgt_tx_ready` | output | 1 | CLK-CORE | level or pulse | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:78` |
| `o_tgt_rx_valid` | output | 1 | CLK-CORE | level or pulse | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:79` |
| `o_tgt_rx_data` | output | [31:0] | CLK-CORE | bus | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:80` |
| `i_tgt_rx_ready` | input | 1 | CLK-CORE | level or pulse | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:81` |
| `i_tgt_arm` | input | 1 | CLK-CORE | level or pulse | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:82` |
| `o_tgt_event` | output | [11:0] | CLK-CORE | bus | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:83` |
| `o_tgt_msg` | output | [63:0] | CLK-CORE | bus | custom | Target queues of u_host | `rtl/m_i3c_tgt_core.sv:84` |
| `o_role_take_req` | output | 1 | CLK-CORE | level or pulse | custom | Controller role | `rtl/m_i3c_tgt_core.sv:87` |
| `i_role_give_req` | input | 1 | CLK-CORE | level or pulse | custom | Controller role | `rtl/m_i3c_tgt_core.sv:88` |
| `i_role_active` | input | 1 | CLK-CORE | level or pulse | custom | Controller role | `rtl/m_i3c_tgt_core.sv:89` |
| `i_rx_push` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Received bytes, written by the SCL rising edge | `rtl/m_i3c_tgt_core.sv:92` |
| `i_rx_byte` | input | [11:0] | CLK-SCL side of the crossing | bus | custom | Received bytes, written by the SCL rising edge | `rtl/m_i3c_tgt_core.sv:93` |
| `i_tx_pop` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:96` |
| `i_tx_load` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:97` |
| `o_tx_byte` | output | [8:0] | CLK-SCL side of the crossing | bus | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:98` |
| `o_tx_empty` | output | 1 | CLK-SCL side of the crossing | level or pulse | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:99` |
| `o_tx_vt` | output | [1:0] | CLK-SCL side of the crossing | bus | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:100` |
| `o_tx_len` | output | [15:0] | CLK-SCL side of the crossing | bus | custom | Bytes to send, taken by the SCL falling edge | `rtl/m_i3c_tgt_core.sv:101` |
| `i_event_toggle` | input | [11:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:104` |
| `i_tgt_hdr_mode` | input | [1:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:105` |
| `i_tgt_busy` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:106` |
| `i_tgt_sda` | input | [1:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:107` |
| `i_dyn_addr` | input | [3:0][7:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:108` |
| `i_grp_addr` | input | [15:0][7:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:109` |
| `i_ccc_ibi_on` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:110` |
| `i_ccc_crr_on` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:111` |
| `i_ccc_hj_on` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:112` |
| `i_ccc_act_sts` | input | [1:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:113` |
| `i_ccc_rst_act` | input | [3:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:114` |
| `i_ccc_escal` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:115` |
| `i_ccc_mrl` | input | [15:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:116` |
| `i_ccc_mwl` | input | [15:0] | CLK-SCL side of the crossing | bus | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:117` |
| `i_ccc_acc_nak` | input | 1 | CLK-SCL side of the crossing | level or pulse | custom | Events and state of the SCL side | `rtl/m_i3c_tgt_core.sv:118` |
| `o_tgt_en` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:121` |
| `o_tgt_clr` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:122` |
| `o_start_toggle` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:123` |
| `o_req_pend` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:124` |
| `o_req_type` | output | [1:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:125` |
| `o_req_vt` | output | [1:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:126` |
| `o_req_mdb_en` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:127` |
| `o_req_mdb` | output | [7:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:128` |
| `o_req_plen` | output | [2:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:129` |
| `o_req_data` | output | [31:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:130` |
| `o_daa_ok` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:131` |
| `o_da_pre_toggle` | output | 1 | CLK-CORE | level or pulse | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:132` |
| `o_da_pre_addr` | output | [6:0] | CLK-CORE | bus | custom | Control of the SCL side | `rtl/m_i3c_tgt_core.sv:133` |
| `o_sts_vendor` | output | [7:0] | CLK-SCL side of the crossing | bus | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:136` |
| `o_sts_act_mode` | output | [1:0] | CLK-SCL side of the crossing | bus | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:137` |
| `o_sts_pend` | output | [3:0] | CLK-SCL side of the crossing | bus | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:138` |
| `o_sts_slept` | output | 1 | CLK-SCL side of the crossing | level or pulse | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:139` |
| `o_sts_dly_nak` | output | 1 | CLK-SCL side of the crossing | level or pulse | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:140` |
| `o_sts_acc_ok` | output | 1 | CLK-SCL side of the crossing | level or pulse | custom | Live status, registered in the SCL domain | `rtl/m_i3c_tgt_core.sv:141` |
| `o_ent_on` | output | [3:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:144` |
| `o_ent_sa_vld` | output | [3:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:145` |
| `o_ent_sa` | output | [3:0][6:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:146` |
| `o_ent_pid` | output | [3:0][47:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:147` |
| `o_ent_bcr` | output | [3:0][7:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:148` |
| `o_ent_dcr` | output | [3:0][7:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:149` |
| `o_ent_per_time` | output | [7:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:150` |
| `o_ent_chip_time` | output | [7:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:151` |
| `o_ent_gcap1` | output | [2:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:152` |
| `o_ent_gcap2` | output | [3:0] | CLK-CORE | bus | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:153` |
| `o_ent_sc_on` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:154` |
| `o_ent_daa_ent` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:155` |
| `o_ent_daa_dasa` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:156` |
| `o_ent_daa_aasa` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:157` |
| `o_ent_rst_chip` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:158` |
| `o_ent_clr_da` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:159` |
| `o_ent_nack_priv` | output | 1 | CLK-CORE | level or pulse | custom | Effective identity and options for the SCL side | `rtl/m_i3c_tgt_core.sv:160` |
| `i_scl_sync` | input | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_tgt_core.sv:163` |
| `i_sda_sync` | input | 1 | CLK-CORE | level or pulse | custom | Synchronized lines | `rtl/m_i3c_tgt_core.sv:164` |
| `i_cfg_en` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:167` |
| `i_cfg_hj_en` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:168` |
| `i_cfg_nack_all` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:169` |
| `i_cfg_sts_max` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:170` |
| `i_cfg_tx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:171` |
| `i_cfg_rx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:172` |
| `i_cfg_vendor` | input | [7:0] | CLK-CORE | bus | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:173` |
| `i_cfg_act_mode` | input | [1:0] | CLK-CORE | bus | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:174` |
| `i_cfg_pend` | input | [3:0] | CLK-CORE | bus | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:175` |
| `i_cfg_per_req` | input | 1 | CLK-CORE | level or pulse | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:176` |
| `i_cfg_per_time` | input | [7:0] | CLK-CORE | bus | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:177` |
| `i_cfg_chip_time` | input | [7:0] | CLK-CORE | bus | custom | Settings: target control and status bytes | `rtl/m_i3c_tgt_core.sv:178` |
| `i_cfg_vt_en` | input | [PARA_VTGT_NUM-1:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:181` |
| `i_cfg_sa_vld` | input | [PARA_VTGT_NUM-1:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:182` |
| `i_cfg_sa` | input | [PARA_VTGT_NUM-1:0][6:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:183` |
| `i_cfg_bcr` | input | [PARA_VTGT_NUM-1:0][7:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:184` |
| `i_cfg_dcr` | input | [PARA_VTGT_NUM-1:0][7:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:185` |
| `i_cfg_pidh` | input | [PARA_VTGT_NUM-1:0][15:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:186` |
| `i_cfg_pidl` | input | [PARA_VTGT_NUM-1:0][31:0] | CLK-CORE | bus | custom | Settings: identity of each virtual target, unused entries are 0 | `rtl/m_i3c_tgt_core.sv:187` |
| `i_cfg_req_start` | input | 1 | CLK-CORE | level or pulse | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:190` |
| `i_cfg_req_cancel` | input | 1 | CLK-CORE | level or pulse | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:191` |
| `i_cfg_req_type` | input | 1 | CLK-CORE | level or pulse | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:192` |
| `i_cfg_req_vt` | input | [1:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:193` |
| `i_cfg_req_plen` | input | [2:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:194` |
| `i_cfg_req_mdb` | input | [7:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:195` |
| `i_cfg_req_dat` | input | [31:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:196` |
| `i_cfg_msg_vt` | input | [1:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:197` |
| `i_cfg_msg_len` | input | [15:0] | CLK-CORE | bus | custom | Settings: request and transmit message | `rtl/m_i3c_tgt_core.sv:198` |
| `i_cfg_aval` | input | [15:0] | CLK-CORE | bus | custom | Settings: bus times | `rtl/m_i3c_tgt_core.sv:201` |
| `i_cfg_idle` | input | [15:0] | CLK-CORE | bus | custom | Settings: bus times | `rtl/m_i3c_tgt_core.sv:202` |
| `i_cfg_tick` | input | [9:0] | CLK-CORE | bus | custom | Settings: bus times | `rtl/m_i3c_tgt_core.sv:203` |
| `i_cfg_sc_en` | input | [1:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:206` |
| `i_cfg_sc_rst_chip` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:207` |
| `i_cfg_sc_daa_ent` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:208` |
| `i_cfg_sc_daa_dasa` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:209` |
| `i_cfg_sc_daa_aasa` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:210` |
| `i_cfg_sc_xact_en` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:211` |
| `i_cfg_sc_crr_send` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:212` |
| `i_cfg_sc_slept` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:213` |
| `i_cfg_sc_acr_op` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:214` |
| `i_cfg_sc_dly_nak` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:215` |
| `i_cfg_sc_rx_nak` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:216` |
| `i_cfg_sc_sa_vld` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:217` |
| `i_cfg_sc_sa` | input | [6:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:218` |
| `i_cfg_sc_bcr_var` | input | [4:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:219` |
| `i_cfg_sc_dcr` | input | [7:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:220` |
| `i_cfg_sc_pid_hi` | input | [14:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:221` |
| `i_cfg_sc_pid` | input | [31:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:222` |
| `i_cfg_sc_gcap1` | input | [2:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:223` |
| `i_cfg_sc_gcap2` | input | [3:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:224` |
| `i_cfg_sc_clr_da` | input | 1 | CLK-CORE | level or pulse | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:225` |
| `i_cfg_sc_per_time` | input | [7:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:226` |
| `i_cfg_sc_chip_time` | input | [7:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:227` |
| `i_cfg_hc_addr` | input | [7:0] | CLK-CORE | bus | custom | Settings: standby role | `rtl/m_i3c_tgt_core.sv:228` |
| `o_csr_da_vld` | output | [3:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:231` |
| `o_sc_da_vld` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:232` |
| `o_csr_da` | output | [3:0][6:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:233` |
| `o_csr_grp_vld` | output | [15:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:234` |
| `o_csr_grp` | output | [15:0][6:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:235` |
| `o_csr_rst_act` | output | [3:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:236` |
| `o_csr_act_sts` | output | [1:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:237` |
| `o_csr_hdr_mode` | output | [1:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:238` |
| `o_csr_hj_on` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:239` |
| `o_csr_crr_on` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:240` |
| `o_csr_ibi_on` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:241` |
| `o_csr_act` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:242` |
| `o_csr_busy` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:243` |
| `o_csr_req_result` | output | [2:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:244` |
| `o_csr_req_pend` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:245` |
| `o_csr_max_we` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:246` |
| `o_csr_mrl` | output | [15:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:247` |
| `o_csr_mwl` | output | [15:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:248` |
| `o_csr_per_req_we` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:249` |
| `o_csr_sc_hj_done` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:250` |
| `o_csr_sc_crr` | output | [2:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:251` |
| `o_csr_sc_action` | output | [7:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:252` |
| `o_csr_dly_nak_we` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:253` |
| `o_csr_rx_nak_we` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:254` |
| `o_csr_hc_addr_we` | output | 1 | CLK-CORE | level or pulse | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:255` |
| `o_csr_hc_addr` | output | [7:0] | CLK-CORE | bus | custom | Results for the registers | `rtl/m_i3c_tgt_core.sv:256` |
| `o_sc_event` | output | [5:0] | CLK-CORE | bus | custom | Standby events: 0 refused command, 1 setting, 2 reset, 3 role refused, 4 address, 5 request | `rtl/m_i3c_tgt_core.sv:259` |
| `o_ctrl_rst_per_req` | output | 1 | CLK-CORE | level or pulse | custom | Target reset requests | `rtl/m_i3c_tgt_core.sv:262` |
| `o_ctrl_rst_chip_req` | output | 1 | CLK-CORE | level or pulse | custom | Target reset requests | `rtl/m_i3c_tgt_core.sv:263` |

Parameters: `PARA_EN_TGT` = 32'd1, `PARA_EN_HOT_JOIN` = 32'd1, `PARA_EN_HANDOFF` = 32'd1, `PARA_VTGT_NUM` = 32'd2, `PARA_GRP_NUM` = 32'd2.

### 5.11 `m_i3c_tgt_hdr`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Clock and reset | `rtl/m_i3c_tgt_hdr.sv:75` |
| `i_rst_n_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Clock and reset | `rtl/m_i3c_tgt_hdr.sv:76` |
| `i_hdr_active` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Mode of the bus and SDA pin | `rtl/m_i3c_tgt_hdr.sv:79` |
| `i_hdr_mode_sel` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Mode of the bus and SDA pin | `rtl/m_i3c_tgt_hdr.sv:80` |
| `i_hdr_restart` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Mode of the bus and SDA pin | `rtl/m_i3c_tgt_hdr.sv:81` |
| `i_hdr_sda_in` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Mode of the bus and SDA pin | `rtl/m_i3c_tgt_hdr.sv:82` |
| `o_hdr_addr` | output | [6:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | `rtl/m_i3c_tgt_hdr.sv:86` |
| `o_hdr_rnw` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | `rtl/m_i3c_tgt_hdr.sv:87` |
| `i_hdr_match` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | `rtl/m_i3c_tgt_hdr.sv:88` |
| `i_hdr_rd_ok` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Address compare in the SDR engine. The address is given one SCL period before the last header pair; the SDR engine answers from flops in the period of that pair | `rtl/m_i3c_tgt_hdr.sv:89` |
| `i_hdr_tx_byte` | input | [8:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Bytes to send | `rtl/m_i3c_tgt_hdr.sv:92` |
| `i_hdr_tx_empty` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to send | `rtl/m_i3c_tgt_hdr.sv:93` |
| `i_hdr_tx_len` | input | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Bytes to send | `rtl/m_i3c_tgt_hdr.sv:94` |
| `o_hdr_tx_pop` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to send | `rtl/m_i3c_tgt_hdr.sv:95` |
| `o_hdr_rx_push` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and marks | `rtl/m_i3c_tgt_hdr.sv:98` |
| `o_hdr_rx_byte` | output | [10:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Received bytes and marks | `rtl/m_i3c_tgt_hdr.sv:99` |
| `o_hdr_crc_err` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Received bytes and marks | `rtl/m_i3c_tgt_hdr.sv:100` |
| `o_hdr_sda_pair` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | SDA request | `rtl/m_i3c_tgt_hdr.sv:103` |
| `o_hdr_oe` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | SDA request | `rtl/m_i3c_tgt_hdr.sv:104` |
| `i_cfg_ddr_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_tgt_hdr.sv:107` |
| `i_cfg_bt_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_tgt_hdr.sv:108` |
| `i_cfg_end_crc` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings, quasi-static | `rtl/m_i3c_tgt_hdr.sv:109` |

Parameters: `PARA_EN_TGT` = 32'd1, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1.

### 5.12 `m_i3c_tgt_sdr`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Pin clocks, reset and data | `rtl/m_i3c_tgt_sdr.sv:69` |
| `i_clk_sda` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Pin clocks, reset and data | `rtl/m_i3c_tgt_sdr.sv:70` |
| `i_rst_n_scl` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | clock/reset | custom | Pin clocks, reset and data | `rtl/m_i3c_tgt_sdr.sv:71` |
| `i_sda_pin` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Pin clocks, reset and data | `rtl/m_i3c_tgt_sdr.sv:72` |
| `o_rx_push` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:76` |
| `o_rx_byte` | output | [11:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:77` |
| `o_tx_pop` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:78` |
| `o_tx_load` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:79` |
| `i_tx_byte` | input | [8:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:80` |
| `i_tx_empty` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:81` |
| `i_tx_vt` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Bytes to and from the crossing FIFOs of u_tgt_core. Push is used by the next SCL rising edge, pop and load by the next SCL falling edge. | `rtl/m_i3c_tgt_sdr.sv:82` |
| `o_event_toggle` | output | [11:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Events and state for the core | `rtl/m_i3c_tgt_sdr.sv:85` |
| `o_tgt_hdr_mode` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Events and state for the core | `rtl/m_i3c_tgt_sdr.sv:86` |
| `o_tgt_busy` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Events and state for the core | `rtl/m_i3c_tgt_sdr.sv:87` |
| `i_tgt_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:90` |
| `i_start_toggle` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:91` |
| `i_req_pend` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:92` |
| `i_req_type` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:93` |
| `i_req_vt` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:94` |
| `i_req_mdb_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:95` |
| `i_req_mdb` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:96` |
| `i_req_plen` | input | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:97` |
| `i_req_data` | input | [31:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Requests of the core: enable, start request, and the request for the next header | `rtl/m_i3c_tgt_sdr.sv:98` |
| `o_tgt_sda` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:101` |
| `o_tgt_sda_oe` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:102` |
| `o_tgt_oe_wait` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:103` |
| `o_tgt_one_n` | output | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:104` |
| `o_tgt_flt_dis` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:105` |
| `o_start_set` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:106` |
| `o_start_clr` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Pad request: bit 1 = falling-edge flop, bit 0 = rising-edge flop | `rtl/m_i3c_tgt_sdr.sv:107` |
| `o_ccc_valid` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:110` |
| `o_ccc_byte` | output | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:111` |
| `o_ccc_start` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:112` |
| `o_ccc_hdr` | output | [2:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:113` |
| `o_ccc_dyn_hit` | output | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:114` |
| `o_ccc_sa_hit` | output | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:115` |
| `o_ccc_grp_hit` | output | [15:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:116` |
| `o_ccc_rstart` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:117` |
| `o_ccc_fresh` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:118` |
| `o_ccc_stop` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:119` |
| `o_ccc_hdr_on` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:120` |
| `o_ccc_tx_pop` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:121` |
| `o_ccc_tx_end` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:122` |
| `o_ccc_err` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:123` |
| `o_ccc_rst_patt` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:124` |
| `o_daa_step` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:125` |
| `i_ccc_tx_byte` | input | [8:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:126` |
| `i_ccc_ack` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:127` |
| `i_ccc_code_st` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:128` |
| `i_ccc_dir_st` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:129` |
| `i_ccc_sw` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:130` |
| `i_ccc_code` | input | [7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:131` |
| `i_daa_on` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:132` |
| `i_daa_low` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:133` |
| `i_ccc_event` | input | [5:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:134` |
| `i_dyn_addr` | input | [3:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:135` |
| `i_grp_addr` | input | [15:0][7:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Command code engine | `rtl/m_i3c_tgt_sdr.sv:136` |
| `o_hdr_active` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:139` |
| `o_hdr_mode_sel` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:140` |
| `o_hdr_tx_byte` | output | [8:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:141` |
| `o_hdr_tx_empty` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:142` |
| `o_hdr_sda_in` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:143` |
| `o_hdr_restart` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:144` |
| `o_hdr_match` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:145` |
| `o_hdr_rd_ok` | output | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:146` |
| `i_hdr_addr` | input | [6:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:147` |
| `i_hdr_rnw` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:148` |
| `i_hdr_sda_pair` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:149` |
| `i_hdr_oe` | input | [1:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:150` |
| `i_hdr_rx_push` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:151` |
| `i_hdr_rx_byte` | input | [10:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:152` |
| `i_hdr_tx_pop` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:153` |
| `i_hdr_crc_err` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | HDR engine | `rtl/m_i3c_tgt_sdr.sv:154` |
| `i_cfg_ent_on` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:157` |
| `i_cfg_sa_vld` | input | [3:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:158` |
| `i_cfg_sa` | input | [3:0][6:0] | CLK-SCL / CLK-SDA; settings quasi-static | bus | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:159` |
| `i_cfg_nack_priv` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:160` |
| `i_cfg_i2c_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:161` |
| `i_cfg_ddr_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:162` |
| `i_cfg_bt_en` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:163` |
| `i_cfg_flt_keep` | input | 1 | CLK-SCL / CLK-SDA; settings quasi-static | level or pulse | custom | Settings | `rtl/m_i3c_tgt_sdr.sv:164` |

Parameters: `PARA_EN_TGT` = 32'd1, `PARA_GRP_NUM` = 32'd2, `PARA_VTGT_NUM` = 32'd2, `PARA_EN_HDR_DDR` = 32'd1, `PARA_EN_HDR_BT` = 32'd1, `PARA_EN_HANDOFF` = 32'd1.

### 5.13 `m_vlsit_csr_i3c`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_apb` | input | 1 | CLK-APB | clock/reset | APB4 | APB clock and reset | `rtl/csr/m_vlsit_csr_i3c.sv:202` |
| `i_rst_n_apb` | input | 1 | CLK-APB | clock/reset | APB4 | APB clock and reset | `rtl/csr/m_vlsit_csr_i3c.sv:203` |
| `i_clk_reg` | input | 1 | CLK-CORE | clock/reset | custom | Register clock and reset (used only in asynchronous mode) | `rtl/csr/m_vlsit_csr_i3c.sv:206` |
| `i_rst_n_reg` | input | 1 | CLK-CORE | clock/reset | custom | Register clock and reset (used only in asynchronous mode) | `rtl/csr/m_vlsit_csr_i3c.sv:207` |
| `i_apb_psel` | input | 1 | CLK-APB | level or pulse | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:210` |
| `i_apb_penable` | input | 1 | CLK-APB | level or pulse | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:211` |
| `i_apb_pwrite` | input | 1 | CLK-APB | level or pulse | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:212` |
| `i_apb_paddr` | input | [LPARA_ADDR_W-1:0] | CLK-APB | bus | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:213` |
| `i_apb_pwdata` | input | [LPARA_DATA_W-1:0] | CLK-APB | bus | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:214` |
| `i_apb_pstrb` | input | [LPARA_STRB_W-1:0] | CLK-APB | bus | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:215` |
| `i_apb_pprot` | input | [2:0] | CLK-APB | bus | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:216` |
| `o_apb_pready` | output | 1 | CLK-APB | level or pulse | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:217` |
| `o_apb_pslverr` | output | 1 | CLK-APB | level or pulse | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:218` |
| `o_apb_prdata` | output | [LPARA_DATA_W-1:0] | CLK-APB | bus | APB4 | APB slave interface | `rtl/csr/m_vlsit_csr_i3c.sv:219` |
| `i_protect_en` | input | 1 | CLK-CORE | level or pulse | custom | Access check control | `rtl/csr/m_vlsit_csr_i3c.sv:222` |
| `i_slverr_en` | input | 1 | CLK-CORE | level or pulse | custom | Access check control | `rtl/csr/m_vlsit_csr_i3c.sv:223` |
| `o_reg_rd_en` | output | 1 | CLK-CORE | level or pulse | custom | Register transaction event sideband | `rtl/csr/m_vlsit_csr_i3c.sv:226` |
| `o_reg_rd_addr` | output | [LPARA_ADDR_W-1:0] | CLK-CORE | bus | custom | Register transaction event sideband | `rtl/csr/m_vlsit_csr_i3c.sv:227` |
| `o_reg_wr_en` | output | 1 | CLK-CORE | level or pulse | custom | Register transaction event sideband | `rtl/csr/m_vlsit_csr_i3c.sv:228` |
| `o_reg_wr_addr` | output | [LPARA_ADDR_W-1:0] | CLK-CORE | bus | custom | Register transaction event sideband | `rtl/csr/m_vlsit_csr_i3c.sv:229` |
| `i_i3c_version_ver_major` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_version | `rtl/csr/m_vlsit_csr_i3c.sv:232` |
| `i_i3c_version_ver_minor` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_version | `rtl/csr/m_vlsit_csr_i3c.sv:233` |
| `i_i3c_cap_vtgt_num` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:236` |
| `i_i3c_cap_grp_num` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:237` |
| `i_i3c_cap_mem_type` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:238` |
| `i_i3c_cap_hdr_bt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:239` |
| `i_i3c_cap_hdr_ddr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:240` |
| `i_i3c_cap_hot_join` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:241` |
| `i_i3c_cap_handoff` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:242` |
| `i_i3c_cap_tgt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:243` |
| `i_i3c_cap_ctrl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:244` |
| `i_i3c_cap_max_ver` | input | [1:0] | CLK-CORE | bus | custom | Register i3c_cap | `rtl/csr/m_vlsit_csr_i3c.sv:245` |
| `o_i3c_config_slow_hdr` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_config | `rtl/csr/m_vlsit_csr_i3c.sv:248` |
| `i_i3c_config_ver_eff` | input | [1:0] | CLK-CORE | bus | custom | Register i3c_config | `rtl/csr/m_vlsit_csr_i3c.sv:249` |
| `o_i3c_config_bus_type` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_config | `rtl/csr/m_vlsit_csr_i3c.sv:250` |
| `o_i3c_config_ver_sel` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_config | `rtl/csr/m_vlsit_csr_i3c.sv:251` |
| `o_i3c_pad_ctrl_fmp_drv` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:254` |
| `o_i3c_pad_ctrl_flt_keep` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:255` |
| `o_i3c_pad_ctrl_hk_off` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:256` |
| `o_i3c_pad_ctrl_idle_pu_off` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:257` |
| `o_i3c_pad_ctrl_i2c_sda_pu` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:258` |
| `o_i3c_pad_ctrl_i2c_scl_pu` | output | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:259` |
| `i_i3c_pad_sts_flt_dis` | input | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:262` |
| `i_i3c_pad_sts_drv_sel` | input | [1:0] | pin, asynchronous | bus | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:263` |
| `i_i3c_pad_sts_sda_oe` | input | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:264` |
| `i_i3c_pad_sts_scl_oe` | input | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:265` |
| `i_i3c_pad_sts_sda_in` | input | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:266` |
| `i_i3c_pad_sts_scl_in` | input | 1 | pin, asynchronous | level or pulse | custom | Register i3c_pad_sts | `rtl/csr/m_vlsit_csr_i3c.sv:267` |
| `o_i3c_dma_ctrl_rx_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_dma_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:270` |
| `o_i3c_dma_ctrl_tx_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_dma_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:271` |
| `o_i3c_irq_raw_ver_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:274` |
| `i_hw_wdata_i3c_irq_raw_ver_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:275` |
| `i_hw_we_i3c_irq_raw_ver_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:276` |
| `o_i3c_irq_raw_str_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:277` |
| `i_hw_wdata_i3c_irq_raw_str_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:278` |
| `i_hw_we_i3c_irq_raw_str_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:279` |
| `o_i3c_irq_raw_arb_los` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:280` |
| `i_hw_wdata_i3c_irq_raw_arb_los` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:281` |
| `i_hw_we_i3c_irq_raw_arb_los` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:282` |
| `o_i3c_irq_raw_bt_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:283` |
| `i_hw_wdata_i3c_irq_raw_bt_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:284` |
| `i_hw_we_i3c_irq_raw_bt_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:285` |
| `o_i3c_irq_raw_bt_done` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:286` |
| `i_hw_wdata_i3c_irq_raw_bt_done` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:287` |
| `i_hw_we_i3c_irq_raw_bt_done` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:288` |
| `o_i3c_irq_en_ver_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:291` |
| `o_i3c_irq_en_str_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:292` |
| `o_i3c_irq_en_arb_los` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:293` |
| `o_i3c_irq_en_bt_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:294` |
| `o_i3c_irq_en_bt_done` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:295` |
| `o_i3c_irq_inj_ver_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:298` |
| `o_i3c_irq_inj_str_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:299` |
| `o_i3c_irq_inj_arb_los` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:300` |
| `o_i3c_irq_inj_bt_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:301` |
| `o_i3c_irq_inj_bt_done` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:302` |
| `i_i3c_irq_sts_ver_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:305` |
| `i_i3c_irq_sts_str_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:306` |
| `i_i3c_irq_sts_arb_los` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:307` |
| `i_i3c_irq_sts_bt_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:308` |
| `i_i3c_irq_sts_bt_done` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:309` |
| `o_i3c_tm_od_high` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_od | `rtl/csr/m_vlsit_csr_i3c.sv:312` |
| `o_i3c_tm_od_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_od | `rtl/csr/m_vlsit_csr_i3c.sv:313` |
| `o_i3c_tm_pp_high` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_pp | `rtl/csr/m_vlsit_csr_i3c.sv:316` |
| `o_i3c_tm_pp_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_pp | `rtl/csr/m_vlsit_csr_i3c.sv:317` |
| `o_i3c_tm_sdr12_sdr2_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sdr12 | `rtl/csr/m_vlsit_csr_i3c.sv:320` |
| `o_i3c_tm_sdr12_sdr1_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sdr12 | `rtl/csr/m_vlsit_csr_i3c.sv:321` |
| `o_i3c_tm_sdr34_sdr4_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sdr34 | `rtl/csr/m_vlsit_csr_i3c.sv:324` |
| `o_i3c_tm_sdr34_sdr3_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sdr34 | `rtl/csr/m_vlsit_csr_i3c.sv:325` |
| `o_i3c_tm_fm_high` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_fm | `rtl/csr/m_vlsit_csr_i3c.sv:328` |
| `o_i3c_tm_fm_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_fm | `rtl/csr/m_vlsit_csr_i3c.sv:329` |
| `o_i3c_tm_fmp_high` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_fmp | `rtl/csr/m_vlsit_csr_i3c.sv:332` |
| `o_i3c_tm_fmp_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_fmp | `rtl/csr/m_vlsit_csr_i3c.sv:333` |
| `o_i3c_tm_sm_high` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sm | `rtl/csr/m_vlsit_csr_i3c.sv:336` |
| `o_i3c_tm_sm_low` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_sm | `rtl/csr/m_vlsit_csr_i3c.sv:337` |
| `o_i3c_tm_start_cbp` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_tm_start | `rtl/csr/m_vlsit_csr_i3c.sv:340` |
| `o_i3c_tm_start_cas` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_tm_start | `rtl/csr/m_vlsit_csr_i3c.sv:341` |
| `o_i3c_tm_data_i2c_hold` | output | [11:0] | CLK-CORE | bus | custom | Register i3c_tm_data | `rtl/csr/m_vlsit_csr_i3c.sv:344` |
| `o_i3c_tm_data_smp_dly` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_tm_data | `rtl/csr/m_vlsit_csr_i3c.sv:345` |
| `o_i3c_tm_data_pp_hold` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_tm_data | `rtl/csr/m_vlsit_csr_i3c.sv:346` |
| `o_i3c_tm_free_aval` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_free | `rtl/csr/m_vlsit_csr_i3c.sv:349` |
| `o_i3c_tm_free_free` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_free | `rtl/csr/m_vlsit_csr_i3c.sv:350` |
| `o_i3c_tm_idle_idle` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_idle | `rtl/csr/m_vlsit_csr_i3c.sv:353` |
| `o_i3c_tm_str_limit` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_str | `rtl/csr/m_vlsit_csr_i3c.sv:356` |
| `o_i3c_tm_hand_lock` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_hand | `rtl/csr/m_vlsit_csr_i3c.sv:359` |
| `o_i3c_tm_hand_ovl` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_hand | `rtl/csr/m_vlsit_csr_i3c.sv:360` |
| `o_i3c_tm_test_wait` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_tm_test | `rtl/csr/m_vlsit_csr_i3c.sv:363` |
| `o_i3c_tm_tick_tick` | output | [9:0] | CLK-CORE | bus | custom | Register i3c_tm_tick | `rtl/csr/m_vlsit_csr_i3c.sv:366` |
| `o_i3c_tm_stall_limit` | output | [13:0] | CLK-CORE | bus | custom | Register i3c_tm_stall | `rtl/csr/m_vlsit_csr_i3c.sv:369` |
| `o_i3c_bt_ctrl_tid` | output | [3:0] | CLK-CORE | bus | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:372` |
| `o_i3c_bt_ctrl_addr` | output | [6:0] | CLK-CORE | bus | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:373` |
| `o_i3c_bt_ctrl_rate` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:374` |
| `o_i3c_bt_ctrl_old_frm` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:375` |
| `o_i3c_bt_ctrl_dly_off` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:376` |
| `o_i3c_bt_ctrl_crc32` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:377` |
| `o_i3c_bt_ctrl_rnw` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:378` |
| `o_i3c_bt_ctrl_keep` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:379` |
| `o_i3c_bt_ctrl_abort` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:380` |
| `i_hw_clr_i3c_bt_ctrl_abort` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:381` |
| `o_i3c_bt_ctrl_start` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:382` |
| `i_hw_clr_i3c_bt_ctrl_start` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:383` |
| `o_i3c_bt_cmd_byte3` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_bt_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:386` |
| `o_i3c_bt_cmd_byte2` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_bt_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:387` |
| `o_i3c_bt_cmd_byte1` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_bt_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:388` |
| `o_i3c_bt_cmd_byte0` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_bt_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:389` |
| `o_i3c_bt_len_len` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_bt_len | `rtl/csr/m_vlsit_csr_i3c.sv:392` |
| `i_i3c_bt_sts_tid` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_bt_sts | `rtl/csr/m_vlsit_csr_i3c.sv:395` |
| `i_i3c_bt_sts_err` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_bt_sts | `rtl/csr/m_vlsit_csr_i3c.sv:396` |
| `i_i3c_bt_sts_busy` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_bt_sts | `rtl/csr/m_vlsit_csr_i3c.sv:397` |
| `i_i3c_bt_sts_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_bt_sts | `rtl/csr/m_vlsit_csr_i3c.sv:398` |
| `i_i3c_hci_ver_ver` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_hci_ver | `rtl/csr/m_vlsit_csr_i3c.sv:401` |
| `o_i3c_hc_ctrl_bus_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:404` |
| `i_hw_wdata_i3c_hc_ctrl_bus_en` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:405` |
| `i_hw_we_i3c_hc_ctrl_bus_en` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:406` |
| `o_i3c_hc_ctrl_resume` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:407` |
| `i_hw_wdata_i3c_hc_ctrl_resume` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:408` |
| `i_hw_we_i3c_hc_ctrl_resume` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:409` |
| `o_i3c_hc_ctrl_abort` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:410` |
| `o_i3c_hc_ctrl_halt_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:411` |
| `o_i3c_hc_ctrl_hj_nack` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:412` |
| `o_i3c_hc_ctrl_i2c_dev` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:413` |
| `i_i3c_hc_ctrl_mode_sel` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:414` |
| `i_i3c_hc_ctrl_big_end` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:415` |
| `o_i3c_hc_ctrl_iba_inc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:416` |
| `o_i3c_hc_addr_valid` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:419` |
| `i_hw_wdata_i3c_hc_addr_valid` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:420` |
| `i_hw_we_i3c_hc_addr_valid` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:421` |
| `o_i3c_hc_addr_addr` | output | [6:0] | CLK-CORE | bus | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:422` |
| `i_hw_wdata_i3c_hc_addr_addr` | input | [6:0] | CLK-CORE | bus | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:423` |
| `i_hw_we_i3c_hc_addr_addr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:424` |
| `i_i3c_hc_cap_ccc_def` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:427` |
| `i_i3c_hc_cap_hdr_ddr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:428` |
| `i_i3c_hc_cap_standby` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:429` |
| `o_i3c_hc_rst_ibi` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:432` |
| `i_hw_wdata_i3c_hc_rst_ibi` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:433` |
| `i_hw_we_i3c_hc_rst_ibi` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:434` |
| `o_i3c_hc_rst_rx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:435` |
| `i_hw_wdata_i3c_hc_rst_rx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:436` |
| `i_hw_we_i3c_hc_rst_rx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:437` |
| `o_i3c_hc_rst_tx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:438` |
| `i_hw_wdata_i3c_hc_rst_tx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:439` |
| `i_hw_we_i3c_hc_rst_tx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:440` |
| `o_i3c_hc_rst_resp` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:441` |
| `i_hw_wdata_i3c_hc_rst_resp` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:442` |
| `i_hw_we_i3c_hc_rst_resp` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:443` |
| `o_i3c_hc_rst_cmd` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:444` |
| `i_hw_wdata_i3c_hc_rst_cmd` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:445` |
| `i_hw_we_i3c_hc_rst_cmd` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:446` |
| `o_i3c_hc_rst_soft` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:447` |
| `i_hw_wdata_i3c_hc_rst_soft` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:448` |
| `i_hw_we_i3c_hc_rst_soft` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_rst | `rtl/csr/m_vlsit_csr_i3c.sv:449` |
| `i_i3c_hc_state_own` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hc_state | `rtl/csr/m_vlsit_csr_i3c.sv:452` |
| `o_i3c_hci_sts_seq_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:455` |
| `i_hw_wdata_i3c_hci_sts_seq_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:456` |
| `i_hw_we_i3c_hci_sts_seq_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:457` |
| `o_i3c_hci_sts_seq_stl` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:458` |
| `i_hw_wdata_i3c_hci_sts_seq_stl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:459` |
| `i_hw_we_i3c_hci_sts_seq_stl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:460` |
| `o_i3c_hci_sts_seq_can` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:461` |
| `i_hw_wdata_i3c_hci_sts_seq_can` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:462` |
| `i_hw_we_i3c_hci_sts_seq_can` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:463` |
| `o_i3c_hci_sts_int_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:464` |
| `i_hw_wdata_i3c_hci_sts_int_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:465` |
| `i_hw_we_i3c_hci_sts_int_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts | `rtl/csr/m_vlsit_csr_i3c.sv:466` |
| `o_i3c_hci_sts_en_seq_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:469` |
| `o_i3c_hci_sts_en_seq_stl` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:470` |
| `o_i3c_hci_sts_en_seq_can` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:471` |
| `o_i3c_hci_sts_en_int_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:472` |
| `o_i3c_hci_sig_en_seq_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:475` |
| `o_i3c_hci_sig_en_seq_stl` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:476` |
| `o_i3c_hci_sig_en_seq_can` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:477` |
| `o_i3c_hci_sig_en_int_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:478` |
| `o_i3c_hci_frc_seq_to` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:481` |
| `i_hw_clr_i3c_hci_frc_seq_to` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:482` |
| `o_i3c_hci_frc_seq_stl` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:483` |
| `i_hw_clr_i3c_hci_frc_seq_stl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:484` |
| `o_i3c_hci_frc_seq_can` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:485` |
| `i_hw_clr_i3c_hci_frc_seq_can` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:486` |
| `o_i3c_hci_frc_int_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:487` |
| `i_hw_clr_i3c_hci_frc_int_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_hci_frc | `rtl/csr/m_vlsit_csr_i3c.sv:488` |
| `i_i3c_dat_ofs_ent_size` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_dat_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:491` |
| `i_i3c_dat_ofs_size` | input | [6:0] | CLK-CORE | bus | custom | Register i3c_dat_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:492` |
| `i_i3c_dat_ofs_ofs` | input | [11:0] | CLK-CORE | bus | custom | Register i3c_dat_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:493` |
| `i_i3c_dct_ofs_ent_size` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:496` |
| `o_i3c_dct_ofs_tbl_idx` | output | [4:0] | CLK-CORE | bus | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:497` |
| `i_hw_wdata_i3c_dct_ofs_tbl_idx` | input | [4:0] | CLK-CORE | bus | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:498` |
| `i_hw_we_i3c_dct_ofs_tbl_idx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:499` |
| `i_i3c_dct_ofs_size` | input | [6:0] | CLK-CORE | bus | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:500` |
| `i_i3c_dct_ofs_ofs` | input | [11:0] | CLK-CORE | bus | custom | Register i3c_dct_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:501` |
| `i_i3c_ring_ofs_ofs` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_ring_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:504` |
| `i_i3c_pio_ofs_ofs` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_pio_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:507` |
| `i_i3c_ext_ofs_ofs` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_ext_ofs | `rtl/csr/m_vlsit_csr_i3c.sv:510` |
| `i_i3c_ctl_cmds_mipi` | input | [14:0] | CLK-CORE | bus | custom | Register i3c_ctl_cmds | `rtl/csr/m_vlsit_csr_i3c.sv:513` |
| `i_i3c_ctl_cmds_icc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_ctl_cmds | `rtl/csr/m_vlsit_csr_i3c.sv:514` |
| `o_i3c_ibi_ntf_ibi_rej` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_ibi_ntf | `rtl/csr/m_vlsit_csr_i3c.sv:517` |
| `o_i3c_ibi_ntf_crr_rej` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_ibi_ntf | `rtl/csr/m_vlsit_csr_i3c.sv:518` |
| `o_i3c_ibi_ntf_hj_rej` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_ibi_ntf | `rtl/csr/m_vlsit_csr_i3c.sv:519` |
| `o_i3c_cmd_port_data` | output | [31:0] | CLK-CORE | bus | custom | Register i3c_cmd_port | `rtl/csr/m_vlsit_csr_i3c.sv:522` |
| `i_hw_clr_i3c_cmd_port_data` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_cmd_port | `rtl/csr/m_vlsit_csr_i3c.sv:523` |
| `i_i3c_resp_port_data` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_resp_port | `rtl/csr/m_vlsit_csr_i3c.sv:526` |
| `o_i3c_data_port_data` | output | [31:0] | CLK-CORE | bus | custom | Register i3c_data_port | `rtl/csr/m_vlsit_csr_i3c.sv:529` |
| `i_hw_wdata_i3c_data_port_data` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_data_port | `rtl/csr/m_vlsit_csr_i3c.sv:530` |
| `i_hw_we_i3c_data_port_data` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_data_port | `rtl/csr/m_vlsit_csr_i3c.sv:531` |
| `i_i3c_ibi_port_data` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_ibi_port | `rtl/csr/m_vlsit_csr_i3c.sv:534` |
| `o_i3c_que_thr_ibi_sts` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_que_thr | `rtl/csr/m_vlsit_csr_i3c.sv:537` |
| `o_i3c_que_thr_ibi_seg` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_que_thr | `rtl/csr/m_vlsit_csr_i3c.sv:538` |
| `o_i3c_que_thr_resp` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_que_thr | `rtl/csr/m_vlsit_csr_i3c.sv:539` |
| `o_i3c_que_thr_cmd` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_que_thr | `rtl/csr/m_vlsit_csr_i3c.sv:540` |
| `o_i3c_buf_thr_rx_start` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_buf_thr | `rtl/csr/m_vlsit_csr_i3c.sv:543` |
| `o_i3c_buf_thr_tx_start` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_buf_thr | `rtl/csr/m_vlsit_csr_i3c.sv:544` |
| `o_i3c_buf_thr_rx` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_buf_thr | `rtl/csr/m_vlsit_csr_i3c.sv:545` |
| `o_i3c_buf_thr_tx` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_buf_thr | `rtl/csr/m_vlsit_csr_i3c.sv:546` |
| `i_i3c_que_size_tx` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_que_size | `rtl/csr/m_vlsit_csr_i3c.sv:549` |
| `i_i3c_que_size_rx` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_que_size | `rtl/csr/m_vlsit_csr_i3c.sv:550` |
| `i_i3c_que_size_ibi` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_que_size | `rtl/csr/m_vlsit_csr_i3c.sv:551` |
| `i_i3c_que_size_cmd_resp` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_que_size | `rtl/csr/m_vlsit_csr_i3c.sv:552` |
| `i_i3c_alt_size_resp_en` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_alt_size | `rtl/csr/m_vlsit_csr_i3c.sv:555` |
| `i_i3c_alt_size_resp` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_alt_size | `rtl/csr/m_vlsit_csr_i3c.sv:556` |
| `o_i3c_pio_sts_xfr_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:559` |
| `i_hw_wdata_i3c_pio_sts_xfr_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:560` |
| `i_hw_we_i3c_pio_sts_xfr_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:561` |
| `o_i3c_pio_sts_xfr_abt` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:562` |
| `i_hw_wdata_i3c_pio_sts_xfr_abt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:563` |
| `i_hw_we_i3c_pio_sts_xfr_abt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:564` |
| `i_i3c_pio_sts_resp` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:565` |
| `i_i3c_pio_sts_cmd` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:566` |
| `i_i3c_pio_sts_ibi` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:567` |
| `i_i3c_pio_sts_rx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:568` |
| `i_i3c_pio_sts_tx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts | `rtl/csr/m_vlsit_csr_i3c.sv:569` |
| `o_i3c_pio_sts_en_xfr_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:572` |
| `o_i3c_pio_sts_en_xfr_abt` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:573` |
| `o_i3c_pio_sts_en_resp` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:574` |
| `o_i3c_pio_sts_en_cmd` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:575` |
| `o_i3c_pio_sts_en_ibi` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:576` |
| `o_i3c_pio_sts_en_rx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:577` |
| `o_i3c_pio_sts_en_tx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sts_en | `rtl/csr/m_vlsit_csr_i3c.sv:578` |
| `o_i3c_pio_sig_en_xfr_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:581` |
| `o_i3c_pio_sig_en_xfr_abt` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:582` |
| `o_i3c_pio_sig_en_resp` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:583` |
| `o_i3c_pio_sig_en_cmd` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:584` |
| `o_i3c_pio_sig_en_ibi` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:585` |
| `o_i3c_pio_sig_en_rx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:586` |
| `o_i3c_pio_sig_en_tx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_sig_en | `rtl/csr/m_vlsit_csr_i3c.sv:587` |
| `o_i3c_pio_frc_xfr_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:590` |
| `i_hw_clr_i3c_pio_frc_xfr_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:591` |
| `o_i3c_pio_frc_xfr_abt` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:592` |
| `i_hw_clr_i3c_pio_frc_xfr_abt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:593` |
| `o_i3c_pio_frc_resp` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:594` |
| `i_hw_clr_i3c_pio_frc_resp` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:595` |
| `o_i3c_pio_frc_cmd` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:596` |
| `i_hw_clr_i3c_pio_frc_cmd` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:597` |
| `o_i3c_pio_frc_ibi` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:598` |
| `i_hw_clr_i3c_pio_frc_ibi` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:599` |
| `o_i3c_pio_frc_rx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:600` |
| `i_hw_clr_i3c_pio_frc_rx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:601` |
| `o_i3c_pio_frc_tx` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:602` |
| `i_hw_clr_i3c_pio_frc_tx` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_frc | `rtl/csr/m_vlsit_csr_i3c.sv:603` |
| `o_i3c_pio_ctrl_abort` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:606` |
| `o_i3c_pio_ctrl_run` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:607` |
| `o_i3c_pio_ctrl_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_pio_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:608` |
| `o_i3c_dat_i2c` | output | [PARA_I3C_DAT_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:611` |
| `o_i3c_dat_retry` | output | [PARA_I3C_DAT_COUNT-1:0][1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:612` |
| `o_i3c_dat_da_par` | output | [PARA_I3C_DAT_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:613` |
| `o_i3c_dat_da` | output | [PARA_I3C_DAT_COUNT-1:0][6:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:614` |
| `o_i3c_dat_crr_rej` | output | [PARA_I3C_DAT_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:615` |
| `o_i3c_dat_ibi_rej` | output | [PARA_I3C_DAT_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:616` |
| `o_i3c_dat_ibi_pl` | output | [PARA_I3C_DAT_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:617` |
| `o_i3c_dat_sa` | output | [PARA_I3C_DAT_COUNT-1:0][6:0] | CLK-CORE | bus | custom | Register bank i3c_dat | `rtl/csr/m_vlsit_csr_i3c.sv:618` |
| `i_i3c_dct_ph_pid` | input | [PARA_I3C_DCT_PH_COUNT-1:0][31:0] | CLK-CORE | bus | custom | Register bank i3c_dct_ph | `rtl/csr/m_vlsit_csr_i3c.sv:621` |
| `i_i3c_dct_pl_pid` | input | [PARA_I3C_DCT_PL_COUNT-1:0][15:0] | CLK-CORE | bus | custom | Register bank i3c_dct_pl | `rtl/csr/m_vlsit_csr_i3c.sv:624` |
| `i_i3c_dct_ch_bcr` | input | [PARA_I3C_DCT_CH_COUNT-1:0][7:0] | CLK-CORE | bus | custom | Register bank i3c_dct_ch | `rtl/csr/m_vlsit_csr_i3c.sv:627` |
| `i_i3c_dct_ch_dcr` | input | [PARA_I3C_DCT_CH_COUNT-1:0][7:0] | CLK-CORE | bus | custom | Register bank i3c_dct_ch | `rtl/csr/m_vlsit_csr_i3c.sv:628` |
| `i_i3c_dct_da_da` | input | [PARA_I3C_DCT_DA_COUNT-1:0][7:0] | CLK-CORE | bus | custom | Register bank i3c_dct_da | `rtl/csr/m_vlsit_csr_i3c.sv:631` |
| `i_i3c_t_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_t_ext | `rtl/csr/m_vlsit_csr_i3c.sv:634` |
| `i_i3c_t_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_ext | `rtl/csr/m_vlsit_csr_i3c.sv:635` |
| `i_i3c_t_cap_sts_size` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cap | `rtl/csr/m_vlsit_csr_i3c.sv:638` |
| `i_i3c_t_cap_tx_size` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cap | `rtl/csr/m_vlsit_csr_i3c.sv:639` |
| `i_i3c_t_cap_rx_size` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cap | `rtl/csr/m_vlsit_csr_i3c.sv:640` |
| `o_i3c_t_ctrl_rx_rst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:643` |
| `i_hw_wdata_i3c_t_ctrl_rx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:644` |
| `i_hw_we_i3c_t_ctrl_rx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:645` |
| `o_i3c_t_ctrl_tx_rst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:646` |
| `i_hw_wdata_i3c_t_ctrl_tx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:647` |
| `i_hw_we_i3c_t_ctrl_tx_rst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:648` |
| `o_i3c_t_ctrl_rx_dma` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:649` |
| `o_i3c_t_ctrl_tx_dma` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:650` |
| `o_i3c_t_ctrl_nack_all` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:651` |
| `o_i3c_t_ctrl_sts_max` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:652` |
| `o_i3c_t_ctrl_hj_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:653` |
| `o_i3c_t_ctrl_bt_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:654` |
| `o_i3c_t_ctrl_ddr_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:655` |
| `o_i3c_t_ctrl_i2c_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:656` |
| `o_i3c_t_ctrl_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:657` |
| `i_i3c_t_sts_rst_act` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:660` |
| `i_i3c_t_sts_act_sts` | input | [1:0] | CLK-CORE | bus | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:661` |
| `i_i3c_t_sts_hdr_mode` | input | [1:0] | CLK-CORE | bus | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:662` |
| `i_i3c_t_sts_hj_on` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:663` |
| `i_i3c_t_sts_crr_on` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:664` |
| `i_i3c_t_sts_ibi_on` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:665` |
| `i_i3c_t_sts_act` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:666` |
| `i_i3c_t_sts_busy` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_sts | `rtl/csr/m_vlsit_csr_i3c.sv:667` |
| `o_i3c_t_max_mrl` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:670` |
| `i_hw_wdata_i3c_t_max_mrl` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:671` |
| `i_hw_we_i3c_t_max_mrl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:672` |
| `o_i3c_t_max_mwl` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:673` |
| `i_hw_wdata_i3c_t_max_mwl` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:674` |
| `i_hw_we_i3c_t_max_mwl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_max | `rtl/csr/m_vlsit_csr_i3c.sv:675` |
| `o_i3c_t_speed_ibi_len` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_t_speed | `rtl/csr/m_vlsit_csr_i3c.sv:678` |
| `o_i3c_t_speed_turn` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_t_speed | `rtl/csr/m_vlsit_csr_i3c.sv:679` |
| `o_i3c_t_speed_rd_max` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_t_speed | `rtl/csr/m_vlsit_csr_i3c.sv:680` |
| `o_i3c_t_speed_wr_max` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_t_speed | `rtl/csr/m_vlsit_csr_i3c.sv:681` |
| `o_i3c_t_gsts_vendor` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_t_gsts | `rtl/csr/m_vlsit_csr_i3c.sv:684` |
| `o_i3c_t_gsts_act_mode` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_t_gsts | `rtl/csr/m_vlsit_csr_i3c.sv:685` |
| `o_i3c_t_gsts_pend` | output | [3:0] | CLK-CORE | bus | custom | Register i3c_t_gsts | `rtl/csr/m_vlsit_csr_i3c.sv:686` |
| `o_i3c_t_rst_per_req` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_rst | `rtl/csr/m_vlsit_csr_i3c.sv:689` |
| `i_hw_wdata_i3c_t_rst_per_req` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_rst | `rtl/csr/m_vlsit_csr_i3c.sv:690` |
| `i_hw_we_i3c_t_rst_per_req` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_rst | `rtl/csr/m_vlsit_csr_i3c.sv:691` |
| `o_i3c_t_rst_chip_time` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_t_rst | `rtl/csr/m_vlsit_csr_i3c.sv:692` |
| `o_i3c_t_rst_per_time` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_t_rst | `rtl/csr/m_vlsit_csr_i3c.sv:693` |
| `i_i3c_t_addr_da_vld` | input | [PARA_I3C_T_ADDR_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_t_addr | `rtl/csr/m_vlsit_csr_i3c.sv:696` |
| `i_i3c_t_addr_da` | input | [PARA_I3C_T_ADDR_COUNT-1:0][6:0] | CLK-CORE | bus | custom | Register bank i3c_t_addr | `rtl/csr/m_vlsit_csr_i3c.sv:697` |
| `o_i3c_t_addr_vt_en` | output | [PARA_I3C_T_ADDR_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_t_addr | `rtl/csr/m_vlsit_csr_i3c.sv:698` |
| `o_i3c_t_addr_sa_vld` | output | [PARA_I3C_T_ADDR_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_t_addr | `rtl/csr/m_vlsit_csr_i3c.sv:699` |
| `o_i3c_t_addr_sa` | output | [PARA_I3C_T_ADDR_COUNT-1:0][6:0] | CLK-CORE | bus | custom | Register bank i3c_t_addr | `rtl/csr/m_vlsit_csr_i3c.sv:700` |
| `o_i3c_t_char_bcr` | output | [PARA_I3C_T_CHAR_COUNT-1:0][7:0] | CLK-CORE | bus | custom | Register bank i3c_t_char | `rtl/csr/m_vlsit_csr_i3c.sv:703` |
| `o_i3c_t_char_dcr` | output | [PARA_I3C_T_CHAR_COUNT-1:0][7:0] | CLK-CORE | bus | custom | Register bank i3c_t_char | `rtl/csr/m_vlsit_csr_i3c.sv:704` |
| `o_i3c_t_pidh_pid` | output | [PARA_I3C_T_PIDH_COUNT-1:0][15:0] | CLK-CORE | bus | custom | Register bank i3c_t_pidh | `rtl/csr/m_vlsit_csr_i3c.sv:707` |
| `o_i3c_t_pidl_pid` | output | [PARA_I3C_T_PIDL_COUNT-1:0][31:0] | CLK-CORE | bus | custom | Register bank i3c_t_pidl | `rtl/csr/m_vlsit_csr_i3c.sv:710` |
| `o_i3c_t_req_mdb` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:713` |
| `o_i3c_t_req_plen` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:714` |
| `o_i3c_t_req_vt` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:715` |
| `o_i3c_t_req_type` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:716` |
| `o_i3c_t_req_cancel` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:717` |
| `i_hw_clr_i3c_t_req_cancel` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:718` |
| `o_i3c_t_req_start` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:719` |
| `i_hw_clr_i3c_t_req_start` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req | `rtl/csr/m_vlsit_csr_i3c.sv:720` |
| `o_i3c_t_req_dat_data` | output | [31:0] | CLK-CORE | bus | custom | Register i3c_t_req_dat | `rtl/csr/m_vlsit_csr_i3c.sv:723` |
| `i_i3c_t_req_sts_result` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_t_req_sts | `rtl/csr/m_vlsit_csr_i3c.sv:726` |
| `i_i3c_t_req_sts_pend` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_req_sts | `rtl/csr/m_vlsit_csr_i3c.sv:727` |
| `o_i3c_t_tx_msg_vt` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_t_tx_msg | `rtl/csr/m_vlsit_csr_i3c.sv:730` |
| `i_hw_clr_i3c_t_tx_msg_vt` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_tx_msg | `rtl/csr/m_vlsit_csr_i3c.sv:731` |
| `o_i3c_t_tx_msg_len` | output | [15:0] | CLK-CORE | bus | custom | Register i3c_t_tx_msg | `rtl/csr/m_vlsit_csr_i3c.sv:732` |
| `i_hw_clr_i3c_t_tx_msg_len` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_tx_msg | `rtl/csr/m_vlsit_csr_i3c.sv:733` |
| `o_i3c_t_tx_port_data` | output | [31:0] | CLK-CORE | bus | custom | Register i3c_t_tx_port | `rtl/csr/m_vlsit_csr_i3c.sv:736` |
| `i_hw_clr_i3c_t_tx_port_data` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_tx_port | `rtl/csr/m_vlsit_csr_i3c.sv:737` |
| `i_i3c_t_rx_port_data` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_t_rx_port | `rtl/csr/m_vlsit_csr_i3c.sv:740` |
| `i_i3c_t_msg_valid` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_msg | `rtl/csr/m_vlsit_csr_i3c.sv:743` |
| `i_i3c_t_msg_err` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_t_msg | `rtl/csr/m_vlsit_csr_i3c.sv:744` |
| `i_i3c_t_msg_type` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_t_msg | `rtl/csr/m_vlsit_csr_i3c.sv:745` |
| `i_i3c_t_msg_vt` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_t_msg | `rtl/csr/m_vlsit_csr_i3c.sv:746` |
| `i_i3c_t_msg_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_t_msg | `rtl/csr/m_vlsit_csr_i3c.sv:747` |
| `i_i3c_t_cmd_byte3` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:750` |
| `i_i3c_t_cmd_byte2` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:751` |
| `i_i3c_t_cmd_byte1` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:752` |
| `i_i3c_t_cmd_byte0` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_cmd | `rtl/csr/m_vlsit_csr_i3c.sv:753` |
| `o_i3c_t_thr_rx` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_t_thr | `rtl/csr/m_vlsit_csr_i3c.sv:756` |
| `o_i3c_t_thr_tx` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_t_thr | `rtl/csr/m_vlsit_csr_i3c.sv:757` |
| `i_i3c_t_lvl_msg` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_t_lvl | `rtl/csr/m_vlsit_csr_i3c.sv:760` |
| `i_i3c_t_lvl_tx_free` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_lvl | `rtl/csr/m_vlsit_csr_i3c.sv:761` |
| `i_i3c_t_lvl_rx` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_t_lvl | `rtl/csr/m_vlsit_csr_i3c.sv:762` |
| `o_i3c_t_irq_raw_crc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:765` |
| `i_hw_wdata_i3c_t_irq_raw_crc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:766` |
| `i_hw_we_i3c_t_irq_raw_crc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:767` |
| `o_i3c_t_irq_raw_par` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:768` |
| `i_hw_wdata_i3c_t_irq_raw_par` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:769` |
| `i_hw_we_i3c_t_irq_raw_par` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:770` |
| `o_i3c_t_irq_raw_unf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:771` |
| `i_hw_wdata_i3c_t_irq_raw_unf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:772` |
| `i_hw_we_i3c_t_irq_raw_unf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:773` |
| `o_i3c_t_irq_raw_ovf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:774` |
| `i_hw_wdata_i3c_t_irq_raw_ovf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:775` |
| `i_hw_we_i3c_t_irq_raw_ovf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:776` |
| `o_i3c_t_irq_raw_crst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:777` |
| `i_hw_wdata_i3c_t_irq_raw_crst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:778` |
| `i_hw_we_i3c_t_irq_raw_crst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:779` |
| `o_i3c_t_irq_raw_prst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:780` |
| `i_hw_wdata_i3c_t_irq_raw_prst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:781` |
| `i_hw_we_i3c_t_irq_raw_prst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:782` |
| `o_i3c_t_irq_raw_ccc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:783` |
| `i_hw_wdata_i3c_t_irq_raw_ccc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:784` |
| `i_hw_we_i3c_t_irq_raw_ccc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:785` |
| `o_i3c_t_irq_raw_group` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:786` |
| `i_hw_wdata_i3c_t_irq_raw_group` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:787` |
| `i_hw_we_i3c_t_irq_raw_group` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:788` |
| `o_i3c_t_irq_raw_addr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:789` |
| `i_hw_wdata_i3c_t_irq_raw_addr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:790` |
| `i_hw_we_i3c_t_irq_raw_addr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:791` |
| `o_i3c_t_irq_raw_hj` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:792` |
| `i_hw_wdata_i3c_t_irq_raw_hj` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:793` |
| `i_hw_we_i3c_t_irq_raw_hj` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:794` |
| `o_i3c_t_irq_raw_req` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:795` |
| `i_hw_wdata_i3c_t_irq_raw_req` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:796` |
| `i_hw_we_i3c_t_irq_raw_req` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:797` |
| `o_i3c_t_irq_raw_msg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:798` |
| `i_hw_wdata_i3c_t_irq_raw_msg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:799` |
| `i_hw_we_i3c_t_irq_raw_msg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:800` |
| `o_i3c_t_irq_raw_txthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:801` |
| `i_hw_wdata_i3c_t_irq_raw_txthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:802` |
| `i_hw_we_i3c_t_irq_raw_txthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:803` |
| `o_i3c_t_irq_raw_rxthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:804` |
| `i_hw_wdata_i3c_t_irq_raw_rxthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:805` |
| `i_hw_we_i3c_t_irq_raw_rxthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_raw | `rtl/csr/m_vlsit_csr_i3c.sv:806` |
| `o_i3c_t_irq_en_crc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:809` |
| `o_i3c_t_irq_en_par` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:810` |
| `o_i3c_t_irq_en_unf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:811` |
| `o_i3c_t_irq_en_ovf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:812` |
| `o_i3c_t_irq_en_crst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:813` |
| `o_i3c_t_irq_en_prst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:814` |
| `o_i3c_t_irq_en_ccc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:815` |
| `o_i3c_t_irq_en_group` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:816` |
| `o_i3c_t_irq_en_addr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:817` |
| `o_i3c_t_irq_en_hj` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:818` |
| `o_i3c_t_irq_en_req` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:819` |
| `o_i3c_t_irq_en_msg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:820` |
| `o_i3c_t_irq_en_txthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:821` |
| `o_i3c_t_irq_en_rxthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_en | `rtl/csr/m_vlsit_csr_i3c.sv:822` |
| `o_i3c_t_irq_inj_crc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:825` |
| `o_i3c_t_irq_inj_par` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:826` |
| `o_i3c_t_irq_inj_unf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:827` |
| `o_i3c_t_irq_inj_ovf` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:828` |
| `o_i3c_t_irq_inj_crst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:829` |
| `o_i3c_t_irq_inj_prst` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:830` |
| `o_i3c_t_irq_inj_ccc` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:831` |
| `o_i3c_t_irq_inj_group` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:832` |
| `o_i3c_t_irq_inj_addr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:833` |
| `o_i3c_t_irq_inj_hj` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:834` |
| `o_i3c_t_irq_inj_req` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:835` |
| `o_i3c_t_irq_inj_msg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:836` |
| `o_i3c_t_irq_inj_txthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:837` |
| `o_i3c_t_irq_inj_rxthr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_inj | `rtl/csr/m_vlsit_csr_i3c.sv:838` |
| `i_i3c_t_irq_sts_crc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:841` |
| `i_i3c_t_irq_sts_par` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:842` |
| `i_i3c_t_irq_sts_unf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:843` |
| `i_i3c_t_irq_sts_ovf` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:844` |
| `i_i3c_t_irq_sts_crst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:845` |
| `i_i3c_t_irq_sts_prst` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:846` |
| `i_i3c_t_irq_sts_ccc` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:847` |
| `i_i3c_t_irq_sts_group` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:848` |
| `i_i3c_t_irq_sts_addr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:849` |
| `i_i3c_t_irq_sts_hj` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:850` |
| `i_i3c_t_irq_sts_req` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:851` |
| `i_i3c_t_irq_sts_msg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:852` |
| `i_i3c_t_irq_sts_txthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:853` |
| `i_i3c_t_irq_sts_rxthr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_t_irq_sts | `rtl/csr/m_vlsit_csr_i3c.sv:854` |
| `i_i3c_t_grp_valid` | input | [PARA_I3C_T_GRP_COUNT-1:0] | CLK-CORE | bus | custom | Register bank i3c_t_grp | `rtl/csr/m_vlsit_csr_i3c.sv:857` |
| `i_i3c_t_grp_addr` | input | [PARA_I3C_T_GRP_COUNT-1:0][6:0] | CLK-CORE | bus | custom | Register bank i3c_t_grp | `rtl/csr/m_vlsit_csr_i3c.sv:858` |
| `i_i3c_id_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_id_ext | `rtl/csr/m_vlsit_csr_i3c.sv:861` |
| `i_i3c_id_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_id_ext | `rtl/csr/m_vlsit_csr_i3c.sv:862` |
| `i_i3c_id_vendor_vendor` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_id_vendor | `rtl/csr/m_vlsit_csr_i3c.sv:865` |
| `i_i3c_id_ver_ver` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_id_ver | `rtl/csr/m_vlsit_csr_i3c.sv:868` |
| `i_i3c_id_type_type` | input | [31:0] | CLK-CORE | bus | custom | Register i3c_id_type | `rtl/csr/m_vlsit_csr_i3c.sv:871` |
| `i_i3c_mode_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_mode_ext | `rtl/csr/m_vlsit_csr_i3c.sv:874` |
| `i_i3c_mode_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_mode_ext | `rtl/csr/m_vlsit_csr_i3c.sv:875` |
| `i_i3c_mode_cap_mode` | input | [1:0] | CLK-CORE | bus | custom | Register i3c_mode_cap | `rtl/csr/m_vlsit_csr_i3c.sv:878` |
| `i_i3c_dbg_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_dbg_ext | `rtl/csr/m_vlsit_csr_i3c.sv:881` |
| `i_i3c_dbg_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_ext | `rtl/csr/m_vlsit_csr_i3c.sv:882` |
| `i_i3c_dbg_que_ibi_cnt` | input | [4:0] | CLK-CORE | bus | custom | Register i3c_dbg_que | `rtl/csr/m_vlsit_csr_i3c.sv:885` |
| `i_i3c_dbg_que_ibi` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_que | `rtl/csr/m_vlsit_csr_i3c.sv:886` |
| `i_i3c_dbg_que_resp` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_que | `rtl/csr/m_vlsit_csr_i3c.sv:887` |
| `i_i3c_dbg_que_cmd_free` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_que | `rtl/csr/m_vlsit_csr_i3c.sv:888` |
| `i_i3c_dbg_buf_rx` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_buf | `rtl/csr/m_vlsit_csr_i3c.sv:891` |
| `i_i3c_dbg_buf_tx_free` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_buf | `rtl/csr/m_vlsit_csr_i3c.sv:892` |
| `i_i3c_dbg_state_tid` | input | [3:0] | CLK-CORE | bus | custom | Register i3c_dbg_state | `rtl/csr/m_vlsit_csr_i3c.sv:895` |
| `i_i3c_dbg_state_state` | input | [5:0] | CLK-CORE | bus | custom | Register i3c_dbg_state | `rtl/csr/m_vlsit_csr_i3c.sv:896` |
| `i_i3c_dbg_state_xfer` | input | [5:0] | CLK-CORE | bus | custom | Register i3c_dbg_state | `rtl/csr/m_vlsit_csr_i3c.sv:897` |
| `i_i3c_dbg_state_sda` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_dbg_state | `rtl/csr/m_vlsit_csr_i3c.sv:898` |
| `i_i3c_dbg_state_scl` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_dbg_state | `rtl/csr/m_vlsit_csr_i3c.sv:899` |
| `i_i3c_dbg_err_ce2` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_dbg_err | `rtl/csr/m_vlsit_csr_i3c.sv:902` |
| `i_i3c_sc_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_sc_ext | `rtl/csr/m_vlsit_csr_i3c.sv:905` |
| `i_i3c_sc_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_sc_ext | `rtl/csr/m_vlsit_csr_i3c.sv:906` |
| `o_i3c_sc_ctrl_en` | output | [1:0] | CLK-CORE | bus | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:909` |
| `o_i3c_sc_ctrl_rst_chip` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:910` |
| `o_i3c_sc_ctrl_daa_ent` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:911` |
| `o_i3c_sc_ctrl_daa_dasa` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:912` |
| `o_i3c_sc_ctrl_daa_aasa` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:913` |
| `o_i3c_sc_ctrl_xact_en` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:914` |
| `o_i3c_sc_ctrl_crr_send` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:915` |
| `i_hw_clr_i3c_sc_ctrl_crr_send` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:916` |
| `o_i3c_sc_ctrl_slept` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:917` |
| `i_hw_wdata_i3c_sc_ctrl_slept` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:918` |
| `i_hw_we_i3c_sc_ctrl_slept` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:919` |
| `o_i3c_sc_ctrl_prime` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:920` |
| `o_i3c_sc_ctrl_acr_op` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:921` |
| `i_hw_wdata_i3c_sc_ctrl_acr_op` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:922` |
| `i_hw_we_i3c_sc_ctrl_acr_op` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:923` |
| `o_i3c_sc_ctrl_dly_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:924` |
| `i_hw_wdata_i3c_sc_ctrl_dly_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:925` |
| `i_hw_we_i3c_sc_ctrl_dly_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:926` |
| `o_i3c_sc_ctrl_rx_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:927` |
| `i_hw_wdata_i3c_sc_ctrl_rx_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:928` |
| `i_hw_we_i3c_sc_ctrl_rx_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_ctrl | `rtl/csr/m_vlsit_csr_i3c.sv:929` |
| `i_i3c_sc_addr_da_vld` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:932` |
| `i_i3c_sc_addr_da` | input | [6:0] | CLK-CORE | bus | custom | Register i3c_sc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:933` |
| `o_i3c_sc_addr_sa_vld` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:934` |
| `o_i3c_sc_addr_sa` | output | [6:0] | CLK-CORE | bus | custom | Register i3c_sc_addr | `rtl/csr/m_vlsit_csr_i3c.sv:935` |
| `i_i3c_sc_cap_ent` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:938` |
| `i_i3c_sc_cap_dasa` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:939` |
| `i_i3c_sc_cap_aasa` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:940` |
| `i_i3c_sc_cap_xact` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:941` |
| `i_i3c_sc_cap_crr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_cap | `rtl/csr/m_vlsit_csr_i3c.sv:942` |
| `i_i3c_sc_sts_hj_done` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_sts | `rtl/csr/m_vlsit_csr_i3c.sv:945` |
| `i_i3c_sc_sts_crr` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_sc_sts | `rtl/csr/m_vlsit_csr_i3c.sv:946` |
| `i_i3c_sc_sts_own` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_sts | `rtl/csr/m_vlsit_csr_i3c.sv:947` |
| `i_i3c_sc_char_bcr_fix` | input | [2:0] | CLK-CORE | bus | custom | Register i3c_sc_char | `rtl/csr/m_vlsit_csr_i3c.sv:950` |
| `o_i3c_sc_char_bcr_var` | output | [4:0] | CLK-CORE | bus | custom | Register i3c_sc_char | `rtl/csr/m_vlsit_csr_i3c.sv:951` |
| `o_i3c_sc_char_dcr` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_sc_char | `rtl/csr/m_vlsit_csr_i3c.sv:952` |
| `o_i3c_sc_char_pid_hi` | output | [14:0] | CLK-CORE | bus | custom | Register i3c_sc_char | `rtl/csr/m_vlsit_csr_i3c.sv:953` |
| `o_i3c_sc_pid_pid` | output | [31:0] | CLK-CORE | bus | custom | Register i3c_sc_pid | `rtl/csr/m_vlsit_csr_i3c.sv:956` |
| `o_i3c_sc_int_da_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:959` |
| `i_hw_wdata_i3c_sc_int_da_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:960` |
| `i_hw_we_i3c_sc_int_da_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:961` |
| `o_i3c_sc_int_ccc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:962` |
| `i_hw_wdata_i3c_sc_int_ccc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:963` |
| `i_hw_we_i3c_sc_int_ccc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:964` |
| `o_i3c_sc_int_ccc_mod` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:965` |
| `i_hw_wdata_i3c_sc_int_ccc_mod` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:966` |
| `i_hw_we_i3c_sc_int_ccc_mod` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:967` |
| `o_i3c_sc_int_rst_act` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:968` |
| `i_hw_wdata_i3c_sc_int_rst_act` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:969` |
| `i_hw_we_i3c_sc_int_rst_act` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:970` |
| `o_i3c_sc_int_acc_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:971` |
| `i_hw_wdata_i3c_sc_int_acc_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:972` |
| `i_hw_we_i3c_sc_int_acc_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:973` |
| `o_i3c_sc_int_acc_ok` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:974` |
| `i_hw_wdata_i3c_sc_int_acc_ok` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:975` |
| `i_hw_we_i3c_sc_int_acc_ok` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:976` |
| `o_i3c_sc_int_acc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:977` |
| `i_hw_wdata_i3c_sc_int_acc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:978` |
| `i_hw_we_i3c_sc_int_acc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:979` |
| `o_i3c_sc_int_da_chg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:980` |
| `i_hw_wdata_i3c_sc_int_da_chg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:981` |
| `i_hw_we_i3c_sc_int_da_chg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:982` |
| `o_i3c_sc_int_crr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:983` |
| `i_hw_wdata_i3c_sc_int_crr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:984` |
| `i_hw_we_i3c_sc_int_crr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:985` |
| `o_i3c_sc_int_ho_ce3` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:986` |
| `i_hw_wdata_i3c_sc_int_ho_ce3` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:987` |
| `i_hw_we_i3c_sc_int_ho_ce3` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:988` |
| `o_i3c_sc_int_ho_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:989` |
| `i_hw_wdata_i3c_sc_int_ho_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:990` |
| `i_hw_we_i3c_sc_int_ho_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:991` |
| `o_i3c_sc_int_ho_prim` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:992` |
| `i_hw_wdata_i3c_sc_int_ho_prim` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:993` |
| `i_hw_we_i3c_sc_int_ho_prim` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:994` |
| `o_i3c_sc_int_ho_rem` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:995` |
| `i_hw_wdata_i3c_sc_int_ho_rem` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:996` |
| `i_hw_we_i3c_sc_int_ho_rem` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int | `rtl/csr/m_vlsit_csr_i3c.sv:997` |
| `o_i3c_sc_int_en_da_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1000` |
| `o_i3c_sc_int_en_ccc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1001` |
| `o_i3c_sc_int_en_ccc_mod` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1002` |
| `o_i3c_sc_int_en_rst_act` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1003` |
| `o_i3c_sc_int_en_acc_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1004` |
| `o_i3c_sc_int_en_acc_ok` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1005` |
| `o_i3c_sc_int_en_acc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1006` |
| `o_i3c_sc_int_en_da_chg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1007` |
| `o_i3c_sc_int_en_crr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1008` |
| `o_i3c_sc_int_en_ho_ce3` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1009` |
| `o_i3c_sc_int_en_ho_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1010` |
| `o_i3c_sc_int_en_ho_prim` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1011` |
| `o_i3c_sc_int_en_ho_rem` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_int_en | `rtl/csr/m_vlsit_csr_i3c.sv:1012` |
| `o_i3c_sc_frc_da_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1015` |
| `i_hw_clr_i3c_sc_frc_da_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1016` |
| `o_i3c_sc_frc_ccc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1017` |
| `i_hw_clr_i3c_sc_frc_ccc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1018` |
| `o_i3c_sc_frc_ccc_mod` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1019` |
| `i_hw_clr_i3c_sc_frc_ccc_mod` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1020` |
| `o_i3c_sc_frc_rst_act` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1021` |
| `i_hw_clr_i3c_sc_frc_rst_act` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1022` |
| `o_i3c_sc_frc_acc_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1023` |
| `i_hw_clr_i3c_sc_frc_acc_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1024` |
| `o_i3c_sc_frc_acc_ok` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1025` |
| `i_hw_clr_i3c_sc_frc_acc_ok` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1026` |
| `o_i3c_sc_frc_acc_nak` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1027` |
| `i_hw_clr_i3c_sc_frc_acc_nak` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1028` |
| `o_i3c_sc_frc_da_chg` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1029` |
| `i_hw_clr_i3c_sc_frc_da_chg` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1030` |
| `o_i3c_sc_frc_crr` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1031` |
| `i_hw_clr_i3c_sc_frc_crr` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1032` |
| `o_i3c_sc_frc_ho_ce3` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1033` |
| `i_hw_clr_i3c_sc_frc_ho_ce3` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1034` |
| `o_i3c_sc_frc_ho_err` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1035` |
| `i_hw_clr_i3c_sc_frc_ho_err` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1036` |
| `o_i3c_sc_frc_ho_prim` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1037` |
| `i_hw_clr_i3c_sc_frc_ho_prim` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1038` |
| `o_i3c_sc_frc_ho_rem` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1039` |
| `i_hw_clr_i3c_sc_frc_ho_rem` | input | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_frc | `rtl/csr/m_vlsit_csr_i3c.sv:1040` |
| `o_i3c_sc_gcap_byte2` | output | [3:0] | CLK-CORE | bus | custom | Register i3c_sc_gcap | `rtl/csr/m_vlsit_csr_i3c.sv:1043` |
| `o_i3c_sc_gcap_byte1` | output | [2:0] | CLK-CORE | bus | custom | Register i3c_sc_gcap | `rtl/csr/m_vlsit_csr_i3c.sv:1044` |
| `o_i3c_sc_rsta_clr_da` | output | 1 | CLK-CORE | level or pulse | custom | Register i3c_sc_rsta | `rtl/csr/m_vlsit_csr_i3c.sv:1047` |
| `o_i3c_sc_rsta_chip_time` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_sc_rsta | `rtl/csr/m_vlsit_csr_i3c.sv:1048` |
| `o_i3c_sc_rsta_per_time` | output | [7:0] | CLK-CORE | bus | custom | Register i3c_sc_rsta | `rtl/csr/m_vlsit_csr_i3c.sv:1049` |
| `i_i3c_sc_rsta_action` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_sc_rsta | `rtl/csr/m_vlsit_csr_i3c.sv:1050` |
| `i_i3c_end_ext_len` | input | [15:0] | CLK-CORE | bus | custom | Register i3c_end_ext | `rtl/csr/m_vlsit_csr_i3c.sv:1053` |
| `i_i3c_end_ext_id` | input | [7:0] | CLK-CORE | bus | custom | Register i3c_end_ext | `rtl/csr/m_vlsit_csr_i3c.sv:1054` |

Parameters: `PARA_ASYNCHRONOUS` = 32'd1, `PARA_I3C_DAT_COUNT` = 32'd16, `PARA_I3C_DCT_PH_COUNT` = 32'd16, `PARA_I3C_DCT_PL_COUNT` = 32'd16, `PARA_I3C_DCT_CH_COUNT` = 32'd16, `PARA_I3C_DCT_DA_COUNT` = 32'd16, `PARA_I3C_T_ADDR_COUNT` = 32'd2, `PARA_I3C_T_CHAR_COUNT` = 32'd2, `PARA_I3C_T_PIDH_COUNT` = 32'd2, `PARA_I3C_T_PIDL_COUNT` = 32'd2, `PARA_I3C_T_GRP_COUNT` = 32'd4.

### 5.14 `m_vlsit_csr_sync`

| Port | Direction | Width | Clock / reset domain | Kind (level / pulse / bus) | Standard or custom protocol | Function | Evidence |
|---|---|---|---|---|---|---|---|
| `i_clk_dst` | input | 1 | CLK-CORE | clock/reset | custom | Destination clock and reset | `rtl/csr/m_vlsit_csr_sync.sv:24` |
| `i_rst_n_dst` | input | 1 | CLK-CORE | clock/reset | custom | Destination clock and reset | `rtl/csr/m_vlsit_csr_sync.sv:25` |
| `i_d` | input | 1 | CLK-CORE | level or pulse | custom | Synchronized bit | `rtl/csr/m_vlsit_csr_sync.sv:28` |
| `o_q` | output | 1 | CLK-CORE | level or pulse | custom | Synchronized bit | `rtl/csr/m_vlsit_csr_sync.sv:29` |

Parameters: `PARA_LEVELS` = 2.

## 6. CSR map

Source: [VLSIT_I3C_CONTROLLER_CSR.xlsx](spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_CSR.xlsx), sheet `ASYNC_CSR`. Reserved fields are left out.

| Offset | Register | Field | Bits | Access | Reset | Function | Evidence |
|---|---|---|---|---|---|---|---|
| 0x0 | `i3c_version` | `ver_major` | [31:16] | ro | 0x1 | Major version number of the IP. It increments when a software-visible behavior changes incompatibly. | workbook |
| 0x0 | `i3c_version` | `ver_minor` | [15:0] | ro | 0x0 | Minor version number of the IP. It increments for a backward-compatible change of the map or behavior. | workbook |
| 0x4 | `i3c_cap` | `vtgt_num` | [18:16] | ro | 0x2 | Number of target addresses. Tells how many virtual targets the target role can answer. | workbook |
| 0x4 | `i3c_cap` | `grp_num` | [14:12] | ro | 0x2 | Number of group addresses for each target. Tells how many group addresses can be assigned. | workbook |
| 0x4 | `i3c_cap` | `mem_type` | [11] | ro | 0x0 | Storage type of the data queues. Tells whether the queues use flops or a memory macro. | workbook |
| 0x4 | `i3c_cap` | `hdr_bt` | [10] | ro | 0x1 | HDR-BT support. Tells whether bulk transport transfers are built in. | workbook |
| 0x4 | `i3c_cap` | `hdr_ddr` | [9] | ro | 0x1 | HDR-DDR support. Tells whether double data rate transfers are built in. | workbook |
| 0x4 | `i3c_cap` | `hot_join` | [8] | ro | 0x1 | Hot-Join support. Tells whether the target role can send a Hot-Join request. | workbook |
| 0x4 | `i3c_cap` | `handoff` | [7] | ro | 0x1 | Controller role handoff support. Tells whether the role can move between two controllers. | workbook |
| 0x4 | `i3c_cap` | `tgt` | [6] | ro | 0x1 | Target role support. Tells whether the target engines are built in. | workbook |
| 0x4 | `i3c_cap` | `ctrl` | [5] | ro | 0x1 | Controller role support. Tells whether the controller engines are built in. | workbook |
| 0x4 | `i3c_cap` | `max_ver` | [1:0] | ro | 0x2 | Highest I3C Basic version of the build. The software version setting cannot exceed it. | workbook |
| 0x8 | `i3c_config` | `slow_hdr` | [13:12] | rw | 0x0 | Slow header select. Sends the broadcast address with I2C timing, so that a target with its 50 ns filter on can see it. | workbook |
| 0x8 | `i3c_config` | `ver_eff` | [9:8] | ro | 0x2 | Effective I3C Basic version. The lower of the build version and the software setting. | workbook |
| 0x8 | `i3c_config` | `bus_type` | [5:4] | rw | 0x0 | Bus type. Selects open-drain I2C operation or one of the I3C bus kinds. | workbook |
| 0x8 | `i3c_config` | `ver_sel` | [1:0] | rw | 0x2 | Requested I3C Basic version. Lowers the version below the build version for old devices. | workbook |
| 0xC | `i3c_pad_ctrl` | `fmp_drv` | [6] | rw | 0x0 | Fast-mode Plus drive. Selects the 20 mA pad drive on a pure I2C bus. | workbook |
| 0xC | `i3c_pad_ctrl` | `flt_keep` | [5] | rw | 0x0 | Spike filter override. Keeps the 50 ns analog filter in the path on every bus type. | workbook |
| 0xC | `i3c_pad_ctrl` | `hk_off` | [4] | rw | 0x0 | High-Keeper disable. Turns off the weak keeper that holds SDA high on an I3C bus. | workbook |
| 0xC | `i3c_pad_ctrl` | `idle_pu_off` | [3] | rw | 0x0 | Idle pull-up disable. Turns off the open-drain pull-up while the I3C bus is free. | workbook |
| 0xC | `i3c_pad_ctrl` | `i2c_sda_pu` | [1] | rw | 0x0 | SDA pull-up on an I2C bus. Turns on the pull-up inside the SDA pad. | workbook |
| 0xC | `i3c_pad_ctrl` | `i2c_scl_pu` | [0] | rw | 0x0 | SCL pull-up on an I2C bus. Turns on the pull-up inside the SCL pad. | workbook |
| 0x10 | `i3c_pad_sts` | `flt_dis` | [6] | ro | 0x0 | Spike filter bypass state. Shows the value that drives the filter bypass of the pads. | workbook |
| 0x10 | `i3c_pad_sts` | `drv_sel` | [5:4] | ro | 0x0 | Pad drive select state. Shows the value on the drive select output. | workbook |
| 0x10 | `i3c_pad_sts` | `sda_oe` | [3] | ro | 0x0 | SDA output enable state. Shows whether this IP drives SDA now. | workbook |
| 0x10 | `i3c_pad_sts` | `scl_oe` | [2] | ro | 0x0 | SCL output enable state. Shows whether this IP drives SCL now. | workbook |
| 0x10 | `i3c_pad_sts` | `sda_in` | [1] | ro | 0x1 | SDA line level after the two-flop synchronizer of the core clock. | workbook |
| 0x10 | `i3c_pad_sts` | `scl_in` | [0] | ro | 0x1 | SCL line level after the two-flop synchronizer of the core clock. | workbook |
| 0x14 | `i3c_dma_ctrl` | `rx_en` | [1] | rw | 0x0 | Receive DMA enable. Lets the receive queue raise its DMA request at the receive threshold. | workbook |
| 0x14 | `i3c_dma_ctrl` | `tx_en` | [0] | rw | 0x0 | Transmit DMA enable. Lets the transmit queue raise its DMA request at the transmit threshold. | workbook |
| 0x20 | `i3c_irq_raw` | `ver_err` | [4] | w1c | 0x0 | Version setting error, raw event bit. The event is: a command needs a feature that the effective version does not have. | workbook |
| 0x20 | `i3c_irq_raw` | `str_to` | [3] | w1c | 0x0 | SCL stretch time-out, raw event bit. The event is: SCL was held low by another device for longer than the limit. | workbook |
| 0x20 | `i3c_irq_raw` | `arb_los` | [2] | w1c | 0x0 | I2C arbitration lost, raw event bit. The event is: another I2C controller won the bus. | workbook |
| 0x20 | `i3c_irq_raw` | `bt_err` | [1] | w1c | 0x0 | HDR-BT transfer error, raw event bit. The event is: an HDR-BT transfer ended with the error in the HDR-BT status. | workbook |
| 0x20 | `i3c_irq_raw` | `bt_done` | [0] | w1c | 0x0 | HDR-BT transfer done, raw event bit. The event is: an HDR-BT transfer ended without an error. | workbook |
| 0x24 | `i3c_irq_en` | `ver_err` | [4] | rw | 0x0 | Version setting error, enable bit. The event is: a command needs a feature that the effective version does not have. | workbook |
| 0x24 | `i3c_irq_en` | `str_to` | [3] | rw | 0x0 | SCL stretch time-out, enable bit. The event is: SCL was held low by another device for longer than the limit. | workbook |
| 0x24 | `i3c_irq_en` | `arb_los` | [2] | rw | 0x0 | I2C arbitration lost, enable bit. The event is: another I2C controller won the bus. | workbook |
| 0x24 | `i3c_irq_en` | `bt_err` | [1] | rw | 0x0 | HDR-BT transfer error, enable bit. The event is: an HDR-BT transfer ended with the error in the HDR-BT status. | workbook |
| 0x24 | `i3c_irq_en` | `bt_done` | [0] | rw | 0x0 | HDR-BT transfer done, enable bit. The event is: an HDR-BT transfer ended without an error. | workbook |
| 0x28 | `i3c_irq_inj` | `ver_err` | [4] | rw | 0x0 | Version setting error, injection bit. The event is: a command needs a feature that the effective version does not have. | workbook |
| 0x28 | `i3c_irq_inj` | `str_to` | [3] | rw | 0x0 | SCL stretch time-out, injection bit. The event is: SCL was held low by another device for longer than the limit. | workbook |
| 0x28 | `i3c_irq_inj` | `arb_los` | [2] | rw | 0x0 | I2C arbitration lost, injection bit. The event is: another I2C controller won the bus. | workbook |
| 0x28 | `i3c_irq_inj` | `bt_err` | [1] | rw | 0x0 | HDR-BT transfer error, injection bit. The event is: an HDR-BT transfer ended with the error in the HDR-BT status. | workbook |
| 0x28 | `i3c_irq_inj` | `bt_done` | [0] | rw | 0x0 | HDR-BT transfer done, injection bit. The event is: an HDR-BT transfer ended without an error. | workbook |
| 0x2C | `i3c_irq_sts` | `ver_err` | [4] | ro | 0x0 | Version setting error, enabled status bit. The event is: a command needs a feature that the effective version does not have. | workbook |
| 0x2C | `i3c_irq_sts` | `str_to` | [3] | ro | 0x0 | SCL stretch time-out, enabled status bit. The event is: SCL was held low by another device for longer than the limit. | workbook |
| 0x2C | `i3c_irq_sts` | `arb_los` | [2] | ro | 0x0 | I2C arbitration lost, enabled status bit. The event is: another I2C controller won the bus. | workbook |
| 0x2C | `i3c_irq_sts` | `bt_err` | [1] | ro | 0x0 | HDR-BT transfer error, enabled status bit. The event is: an HDR-BT transfer ended with the error in the HDR-BT status. | workbook |
| 0x2C | `i3c_irq_sts` | `bt_done` | [0] | ro | 0x0 | HDR-BT transfer done, enabled status bit. The event is: an HDR-BT transfer ended without an error. | workbook |
| 0x40 | `i3c_tm_od` | `high` | [27:16] | rw | 0x18 | SCL high time of an open-drain bit on an I3C bus, for example in the address after a START. | workbook |
| 0x40 | `i3c_tm_od` | `low` | [11:0] | rw | 0x78 | SCL low time of an open-drain bit on an I3C bus. SDA must rise through the pull-up in this time. | workbook |
| 0x44 | `i3c_tm_pp` | `high` | [27:16] | rw | 0x18 | SCL high time of a push-pull bit in every I3C data rate, also used for HDR. | workbook |
| 0x44 | `i3c_tm_pp` | `low` | [11:0] | rw | 0x18 | SCL low time of a push-pull bit at the fastest data rate SDR0, also used for HDR. | workbook |
| 0x48 | `i3c_tm_sdr12` | `sdr2_low` | [27:16] | rw | 0x4c | SCL low time of data rate SDR2, 6 MHz. The high time is the push-pull high time. | workbook |
| 0x48 | `i3c_tm_sdr12` | `sdr1_low` | [11:0] | rw | 0x33 | SCL low time of data rate SDR1, 8 MHz. The high time is the push-pull high time. | workbook |
| 0x4C | `i3c_tm_sdr34` | `sdr4_low` | [27:16] | rw | 0x114 | SCL low time of data rate SDR4, 2 MHz. The high time is the push-pull high time. | workbook |
| 0x4C | `i3c_tm_sdr34` | `sdr3_low` | [11:0] | rw | 0x7e | SCL low time of data rate SDR3, 4 MHz. The high time is the push-pull high time. | workbook |
| 0x50 | `i3c_tm_fm` | `high` | [27:16] | rw | 0x258 | SCL high time of an I2C Fast-mode bit. It is also the START hold and STOP setup time. | workbook |
| 0x50 | `i3c_tm_fm` | `low` | [11:0] | rw | 0x384 | SCL low time of an I2C Fast-mode bit. It is also the repeated START setup and the bus free time. | workbook |
| 0x54 | `i3c_tm_fmp` | `high` | [27:16] | rw | 0xf0 | SCL high time of an I2C Fast-mode Plus bit. It is also the START hold and STOP setup time. | workbook |
| 0x54 | `i3c_tm_fmp` | `low` | [11:0] | rw | 0x168 | SCL low time of an I2C Fast-mode Plus bit. It is also the repeated START setup and the bus free time. | workbook |
| 0x58 | `i3c_tm_sm` | `high` | [27:16] | rw | 0xaf0 | SCL high time of an I2C Standard-mode bit. It is also the START hold and STOP setup time. | workbook |
| 0x58 | `i3c_tm_sm` | `low` | [11:0] | rw | 0xc80 | SCL low time of an I2C Standard-mode bit. It is also the repeated START setup and the bus free time. | workbook |
| 0x5C | `i3c_tm_start` | `cbp` | [15:8] | rw | 0xd | Clock high time before a STOP. Time from the SCL rising edge to the SDA rising edge on an I3C bus. | workbook |
| 0x5C | `i3c_tm_start` | `cas` | [7:0] | rw | 0x18 | Clock low delay after a START. Time from the SDA falling edge to the SCL falling edge on an I3C bus. | workbook |
| 0x60 | `i3c_tm_data` | `i2c_hold` | [27:16] | rw | 0xb4 | SDA hold time in I2C mode. Time from the SCL falling edge to the next SDA change. | workbook |
| 0x60 | `i3c_tm_data` | `smp_dly` | [15:8] | rw | 0x0 | Read sample delay. Extra time from the SCL rising edge at the pad output to the sample of SDA. | workbook |
| 0x60 | `i3c_tm_data` | `pp_hold` | [7:0] | rw | 0x8 | SDA hold time in push-pull mode. Time from the SCL falling edge to the next SDA change. | workbook |
| 0x64 | `i3c_tm_free` | `aval` | [31:16] | rw | 0x258 | Bus available time. A target may send a START request after both lines were high for this time. | workbook |
| 0x64 | `i3c_tm_free` | `free` | [15:0] | rw | 0x12c | Bus free time on an I3C bus. Shortest time from a STOP to the next START of this controller. | workbook |
| 0x68 | `i3c_tm_idle` | `idle` | [15:0] | rw | 0xc8 | Bus idle time. A target without an address may send a Hot-Join request after this time. | workbook |
| 0x6C | `i3c_tm_str` | `limit` | [15:0] | rw | 0x61a8 | SCL stretch limit. A transfer ends with an error when another device holds SCL low for longer. | workbook |
| 0x70 | `i3c_tm_hand` | `lock` | [31:16] | rw | 0x258 | New controller lock time. The new controller sends no START before this time ends. | workbook |
| 0x70 | `i3c_tm_hand` | `ovl` | [15:0] | rw | 0x78 | SCL overlap time. The old controller keeps SCL high for this time after the STOP. | workbook |
| 0x74 | `i3c_tm_test` | `wait` | [15:0] | rw | 0x64 | New controller activity time. Without a START in this time the old controller tests the bus. | workbook |
| 0x78 | `i3c_tm_tick` | `tick` | [9:0] | rw | 0x258 | Core clock cycles in one microsecond. The idle, stretch and handoff test timers count this tick. | workbook |
| 0x7C | `i3c_tm_stall` | `limit` | [13:0] | rw | 0x64 | Clock stall limit. A transfer ends with an error when a queue stays empty or full for longer. | workbook |
| 0x80 | `i3c_bt_ctrl` | `tid` | [31:28] | rw | 0x0 | Transaction number of the transfer. It is copied to the status register at the end. | workbook |
| 0x80 | `i3c_bt_ctrl` | `addr` | [22:16] | rw | 0x0 | Dynamic or group address of the target. It forms the first byte of the HDR-BT header. | workbook |
| 0x80 | `i3c_bt_ctrl` | `rate` | [10:8] | rw | 0x0 | Data rate of the transfer. Selects the SCL low time in the same way as an SDR command. | workbook |
| 0x80 | `i3c_bt_ctrl` | `old_frm` | [6] | rw | 0x0 | Old header framing. Selects the header of version 1.1.1 for targets that do not know the new one. | workbook |
| 0x80 | `i3c_bt_ctrl` | `dly_off` | [5] | rw | 0x0 | Block delay disable. Forbids the target to delay the data blocks of a read. | workbook |
| 0x80 | `i3c_bt_ctrl` | `crc32` | [4] | rw | 0x0 | CRC-32 select. Uses the 32-bit checksum in place of the 16-bit checksum. | workbook |
| 0x80 | `i3c_bt_ctrl` | `rnw` | [3] | rw | 0x0 | Transfer direction. Selects whether data goes to or comes from the target. | workbook |
| 0x80 | `i3c_bt_ctrl` | `keep` | [2] | rw | 0x0 | Stay in HDR mode. Ends the transfer with the restart pattern in place of the exit pattern. | workbook |
| 0x80 | `i3c_bt_ctrl` | `abort` | [1] | wo | 0x0 | Transfer abort. Asks the engine to end the running HDR-BT transfer at the next block boundary. | workbook |
| 0x80 | `i3c_bt_ctrl` | `start` | [0] | wo | 0x0 | Transfer start. Asks the engine to run the transfer while the HCI command queue is empty and the bus engine is idle. | workbook |
| 0x84 | `i3c_bt_cmd` | `byte3` | [31:24] | rw | 0x0 | Command byte 3 of the HDR-BT header. Its meaning is agreed between software and the target. | workbook |
| 0x84 | `i3c_bt_cmd` | `byte2` | [23:16] | rw | 0x0 | Command byte 2 of the HDR-BT header. Its meaning is agreed between software and the target. | workbook |
| 0x84 | `i3c_bt_cmd` | `byte1` | [15:8] | rw | 0x0 | Command byte 1 of the HDR-BT header. Its meaning is agreed between software and the target. | workbook |
| 0x84 | `i3c_bt_cmd` | `byte0` | [7:0] | rw | 0x0 | Command byte 0 of the HDR-BT header. Its meaning is agreed between software and the target. | workbook |
| 0x88 | `i3c_bt_len` | `len` | [15:0] | rw | 0x0 | Data length of the transfer without header, control bytes and checksum. | workbook |
| 0x8C | `i3c_bt_sts` | `tid` | [31:28] | ro | 0x0 | Transaction number of the last finished transfer, copied from the control register. | workbook |
| 0x8C | `i3c_bt_sts` | `err` | [27:24] | ro | 0x0 | Result of the last finished transfer. It uses the error numbers of the HCI response. | workbook |
| 0x8C | `i3c_bt_sts` | `busy` | [16] | ro | 0x0 | Transfer busy. Is 1 from the start request to the end of the transfer. | workbook |
| 0x8C | `i3c_bt_sts` | `len` | [15:0] | ro | 0x0 | Number of data bytes that were moved by the last finished transfer. | workbook |
| 0x1000 | `i3c_hci_ver` | `ver` | [31:0] | ro | 0x120 | Version of the host controller interface that this register block follows. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `bus_en` | [31] | rwi | 0x0 | Bus enable. Starts the controller role on the bus and lets the command queue run. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `resume` | [30] | w1c | 0x0 | Halt state and resume. Reads 1 after an error has stopped the command queue. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `abort` | [29] | rw | 0x0 | Controller abort. Ends the running transfer at the next legal point with a STOP. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `halt_to` | [12] | rw | 0x0 | Halt on sequence time-out. Selects whether a command sequence time-out halts the controller. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `hj_nack` | [8] | rw | 0x0 | Hot-Join response. Selects how the controller answers a Hot-Join request. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `i2c_dev` | [7] | rw | 0x0 | I2C device present. Tells the controller that legacy I2C devices share the I3C bus. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `mode_sel` | [6] | ro | 0x1 | Interface mode. Tells that data moves through register ports and not through memory rings. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `big_end` | [4] | ro | 0x0 | Byte order of data words. Tells which byte of a word is sent first. | workbook |
| 0x1004 | `i3c_hc_ctrl` | `iba_inc` | [0] | rw | 0x0 | Broadcast address include. Selects whether private transfers start with the broadcast address. | workbook |
| 0x1008 | `i3c_hc_addr` | `valid` | [31] | rwi | 0x0 | Dynamic address valid. Tells that the controller owns a dynamic address. | workbook |
| 0x1008 | `i3c_hc_addr` | `addr` | [22:16] | rwi | 0x0 | Dynamic address of this controller. It is used when the IP acts as a target after a role handoff. | workbook |
| 0x100C | `i3c_hc_cap` | `ccc_def` | [10] | ro | 0x1 | Defining byte support. Tells that a command descriptor may carry a CCC with a defining byte. | workbook |
| 0x100C | `i3c_hc_cap` | `hdr_ddr` | [6] | ro | 0x1 | HDR-DDR support. Tells that a command descriptor may select HDR-DDR mode. | workbook |
| 0x100C | `i3c_hc_cap` | `standby` | [5] | ro | 0x1 | Standby controller support. Tells that the IP can hand over the controller role. | workbook |
| 0x1010 | `i3c_hc_rst` | `ibi` | [5] | rwi | 0x0 | In-band interrupt queue reset. Empties the queue of received target requests. | workbook |
| 0x1010 | `i3c_hc_rst` | `rx` | [4] | rwi | 0x0 | Receive queue reset. Empties the controller receive data queue. | workbook |
| 0x1010 | `i3c_hc_rst` | `tx` | [3] | rwi | 0x0 | Transmit queue reset. Empties the controller transmit data queue. | workbook |
| 0x1010 | `i3c_hc_rst` | `resp` | [2] | rwi | 0x0 | Response queue reset. Empties the queue of command results. | workbook |
| 0x1010 | `i3c_hc_rst` | `cmd` | [1] | rwi | 0x0 | Command queue reset. Empties the queue of waiting commands. | workbook |
| 0x1010 | `i3c_hc_rst` | `soft` | [0] | rwi | 0x0 | Soft reset. Resets the controller state machines and all controller queues. | workbook |
| 0x1014 | `i3c_hc_state` | `own` | [2] | ro | 0x0 | Active controller state. Tells whether this IP drives SCL now as the active controller. | workbook |
| 0x1020 | `i3c_hci_sts` | `seq_to` | [13] | w1c | 0x0 | Command sequence time-out, status bit. The condition is: software did not supply the next command of a sequence in time. | workbook |
| 0x1020 | `i3c_hci_sts` | `seq_stl` | [12] | w1c | 0x0 | Command sequence stall, status bit. The condition is: a command sequence waits for its next command. | workbook |
| 0x1020 | `i3c_hci_sts` | `seq_can` | [11] | w1c | 0x0 | Command sequence cancelled, status bit. The condition is: a command sequence was dropped after an error. | workbook |
| 0x1020 | `i3c_hci_sts` | `int_err` | [10] | w1c | 0x0 | Internal error, status bit. The condition is: the controller met an internal error. | workbook |
| 0x1024 | `i3c_hci_sts_en` | `seq_to` | [13] | rw | 0x0 | Command sequence time-out, status enable bit. The condition is: software did not supply the next command of a sequence in time. | workbook |
| 0x1024 | `i3c_hci_sts_en` | `seq_stl` | [12] | rw | 0x0 | Command sequence stall, status enable bit. The condition is: a command sequence waits for its next command. | workbook |
| 0x1024 | `i3c_hci_sts_en` | `seq_can` | [11] | rw | 0x0 | Command sequence cancelled, status enable bit. The condition is: a command sequence was dropped after an error. | workbook |
| 0x1024 | `i3c_hci_sts_en` | `int_err` | [10] | rw | 0x0 | Internal error, status enable bit. The condition is: the controller met an internal error. | workbook |
| 0x1028 | `i3c_hci_sig_en` | `seq_to` | [13] | rw | 0x0 | Command sequence time-out, signal enable bit. The condition is: software did not supply the next command of a sequence in time. | workbook |
| 0x1028 | `i3c_hci_sig_en` | `seq_stl` | [12] | rw | 0x0 | Command sequence stall, signal enable bit. The condition is: a command sequence waits for its next command. | workbook |
| 0x1028 | `i3c_hci_sig_en` | `seq_can` | [11] | rw | 0x0 | Command sequence cancelled, signal enable bit. The condition is: a command sequence was dropped after an error. | workbook |
| 0x1028 | `i3c_hci_sig_en` | `int_err` | [10] | rw | 0x0 | Internal error, signal enable bit. The condition is: the controller met an internal error. | workbook |
| 0x102C | `i3c_hci_frc` | `seq_to` | [13] | wo | 0x0 | Command sequence time-out, force bit. The condition is: software did not supply the next command of a sequence in time. | workbook |
| 0x102C | `i3c_hci_frc` | `seq_stl` | [12] | wo | 0x0 | Command sequence stall, force bit. The condition is: a command sequence waits for its next command. | workbook |
| 0x102C | `i3c_hci_frc` | `seq_can` | [11] | wo | 0x0 | Command sequence cancelled, force bit. The condition is: a command sequence was dropped after an error. | workbook |
| 0x102C | `i3c_hci_frc` | `int_err` | [10] | wo | 0x0 | Internal error, force bit. The condition is: the controller met an internal error. | workbook |
| 0x1030 | `i3c_dat_ofs` | `ent_size` | [31:28] | ro | 0x0 | Entry size code of the device address table. Tells the length of one entry. | workbook |
| 0x1030 | `i3c_dat_ofs` | `size` | [18:12] | ro | 0x10 | Number of entries of the device address table in this instance. | workbook |
| 0x1030 | `i3c_dat_ofs` | `ofs` | [11:0] | ro | 0x400 | Offset of the device address table from the start of the HCI block. | workbook |
| 0x1034 | `i3c_dct_ofs` | `ent_size` | [31:28] | ro | 0x0 | Entry size code of the characteristics table. Tells the length of one entry. | workbook |
| 0x1034 | `i3c_dct_ofs` | `tbl_idx` | [23:19] | rwi | 0x0 | Next table entry. Selects the entry that receives the data of the next found device. | workbook |
| 0x1034 | `i3c_dct_ofs` | `size` | [18:12] | ro | 0x10 | Number of entries of the device characteristics table in this instance. | workbook |
| 0x1034 | `i3c_dct_ofs` | `ofs` | [11:0] | ro | 0x500 | Offset of the characteristics table from the start of the HCI block. | workbook |
| 0x1038 | `i3c_ring_ofs` | `ofs` | [15:0] | ro | 0x0 | Offset of the ring header section. Zero means that the section does not exist. | workbook |
| 0x103C | `i3c_pio_ofs` | `ofs` | [15:0] | ro | 0x100 | Offset of the queue port section from the start of the HCI block. | workbook |
| 0x1040 | `i3c_ext_ofs` | `ofs` | [15:0] | ro | 0x800 | Offset of the first extended capability from the start of the HCI block. | workbook |
| 0x104C | `i3c_ctl_cmds` | `mipi` | [15:1] | ro | 0x58 | Supported command numbers. Bit n of the register is 1 when internal command n is supported. | workbook |
| 0x104C | `i3c_ctl_cmds` | `icc` | [0] | ro | 0x1 | Internal control command support. Tells that the command queue accepts these commands. | workbook |
| 0x1058 | `i3c_ibi_ntf` | `ibi_rej` | [3] | rw | 0x0 | Refused interrupt report. Reports an in-band interrupt that the controller refused. | workbook |
| 0x1058 | `i3c_ibi_ntf` | `crr_rej` | [1] | rw | 0x0 | Refused role request report. Reports a controller role request that the controller refused. | workbook |
| 0x1058 | `i3c_ibi_ntf` | `hj_rej` | [0] | rw | 0x0 | Refused Hot-Join report. Reports a Hot-Join request that the controller refused. | workbook |
| 0x1100 | `i3c_cmd_port` | `data` | [31:0] | wo | 0x0 | Command descriptor word. The first write takes word 0 and the second write takes word 1. | workbook |
| 0x1104 | `i3c_resp_port` | `data` | [31:0] | ro | 0x0 | Response descriptor. Holds the error code, the transaction number and the data length. | workbook |
| 0x1108 | `i3c_data_port` | `data` | [31:0] | rwi | 0x0 | Data word. Byte 0 is sent and received first, and the last word of a message may be partly used. | workbook |
| 0x110C | `i3c_ibi_port` | `data` | [31:0] | ro | 0x0 | Request word. A status word comes first and the data words of the request follow it. | workbook |
| 0x1110 | `i3c_que_thr` | `ibi_sts` | [31:24] | rw | 0x1 | In-band interrupt threshold. The interrupt rises when this number of status entries is waiting. | workbook |
| 0x1110 | `i3c_que_thr` | `ibi_seg` | [23:16] | rw | 0x1 | In-band interrupt data segment size. A long payload is split into parts of this size. | workbook |
| 0x1110 | `i3c_que_thr` | `resp` | [15:8] | rw | 0x1 | Response threshold. The interrupt rises when this number of responses is waiting. | workbook |
| 0x1110 | `i3c_que_thr` | `cmd` | [7:0] | rw | 0x1 | Command threshold. The interrupt rises when this number of command entries is free. | workbook |
| 0x1114 | `i3c_buf_thr` | `rx_start` | [26:24] | rw | 0x1 | Receive start level. A read starts only when this much space is free in the receive queue. | workbook |
| 0x1114 | `i3c_buf_thr` | `tx_start` | [18:16] | rw | 0x1 | Transmit start level. A write starts only when this much data is in the transmit queue. | workbook |
| 0x1114 | `i3c_buf_thr` | `rx` | [10:8] | rw | 0x1 | Receive threshold. The interrupt and the DMA request rise when this much data is waiting. | workbook |
| 0x1114 | `i3c_buf_thr` | `tx` | [2:0] | rw | 0x1 | Transmit threshold. The interrupt and the DMA request rise when this much space is free. | workbook |
| 0x1118 | `i3c_que_size` | `tx` | [31:24] | ro | 0x5 | Transmit queue size code. Tells the depth of the controller transmit queue. | workbook |
| 0x1118 | `i3c_que_size` | `rx` | [23:16] | ro | 0x5 | Receive queue size code. Tells the depth of the controller receive queue. | workbook |
| 0x1118 | `i3c_que_size` | `ibi` | [15:8] | ro | 0x10 | In-band interrupt queue size. Tells the depth of the queue of target requests. | workbook |
| 0x1118 | `i3c_que_size` | `cmd_resp` | [7:0] | ro | 0x10 | Command queue size. It is also the response queue size when no other size is reported. | workbook |
| 0x111C | `i3c_alt_size` | `resp_en` | [24] | ro | 0x0 | Separate response size. Tells that the response queue size differs from the command queue size. | workbook |
| 0x111C | `i3c_alt_size` | `resp` | [7:0] | ro | 0x0 | Response queue size. Valid only when the separate response size bit is 1. | workbook |
| 0x1120 | `i3c_pio_sts` | `xfr_err` | [9] | w1c | 0x0 | Transfer error, status bit. The condition is: a transfer ended with an error response. | workbook |
| 0x1120 | `i3c_pio_sts` | `xfr_abt` | [5] | w1c | 0x0 | Transfer abort, status bit. The condition is: a transfer was ended by an abort. | workbook |
| 0x1120 | `i3c_pio_sts` | `resp` | [4] | ro | 0x0 | Response ready, status bit. The condition is: the response queue has reached its threshold. | workbook |
| 0x1120 | `i3c_pio_sts` | `cmd` | [3] | ro | 0x0 | Command queue ready, status bit. The condition is: the free command entries have reached the threshold. | workbook |
| 0x1120 | `i3c_pio_sts` | `ibi` | [2] | ro | 0x0 | In-band interrupt ready, status bit. The condition is: the in-band interrupt queue has reached its threshold. | workbook |
| 0x1120 | `i3c_pio_sts` | `rx` | [1] | ro | 0x0 | Receive data ready, status bit. The condition is: the receive queue has reached its threshold. | workbook |
| 0x1120 | `i3c_pio_sts` | `tx` | [0] | ro | 0x0 | Transmit space ready, status bit. The condition is: the transmit queue has reached its threshold. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `xfr_err` | [9] | rw | 0x0 | Transfer error, status enable bit. The condition is: a transfer ended with an error response. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `xfr_abt` | [5] | rw | 0x0 | Transfer abort, status enable bit. The condition is: a transfer was ended by an abort. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `resp` | [4] | rw | 0x0 | Response ready, status enable bit. The condition is: the response queue has reached its threshold. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `cmd` | [3] | rw | 0x0 | Command queue ready, status enable bit. The condition is: the free command entries have reached the threshold. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `ibi` | [2] | rw | 0x0 | In-band interrupt ready, status enable bit. The condition is: the in-band interrupt queue has reached its threshold. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `rx` | [1] | rw | 0x0 | Receive data ready, status enable bit. The condition is: the receive queue has reached its threshold. | workbook |
| 0x1124 | `i3c_pio_sts_en` | `tx` | [0] | rw | 0x0 | Transmit space ready, status enable bit. The condition is: the transmit queue has reached its threshold. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `xfr_err` | [9] | rw | 0x0 | Transfer error, signal enable bit. The condition is: a transfer ended with an error response. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `xfr_abt` | [5] | rw | 0x0 | Transfer abort, signal enable bit. The condition is: a transfer was ended by an abort. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `resp` | [4] | rw | 0x0 | Response ready, signal enable bit. The condition is: the response queue has reached its threshold. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `cmd` | [3] | rw | 0x0 | Command queue ready, signal enable bit. The condition is: the free command entries have reached the threshold. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `ibi` | [2] | rw | 0x0 | In-band interrupt ready, signal enable bit. The condition is: the in-band interrupt queue has reached its threshold. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `rx` | [1] | rw | 0x0 | Receive data ready, signal enable bit. The condition is: the receive queue has reached its threshold. | workbook |
| 0x1128 | `i3c_pio_sig_en` | `tx` | [0] | rw | 0x0 | Transmit space ready, signal enable bit. The condition is: the transmit queue has reached its threshold. | workbook |
| 0x112C | `i3c_pio_frc` | `xfr_err` | [9] | wo | 0x0 | Transfer error, force bit. The condition is: a transfer ended with an error response. | workbook |
| 0x112C | `i3c_pio_frc` | `xfr_abt` | [5] | wo | 0x0 | Transfer abort, force bit. The condition is: a transfer was ended by an abort. | workbook |
| 0x112C | `i3c_pio_frc` | `resp` | [4] | wo | 0x0 | Response ready, force bit. The condition is: the response queue has reached its threshold. | workbook |
| 0x112C | `i3c_pio_frc` | `cmd` | [3] | wo | 0x0 | Command queue ready, force bit. The condition is: the free command entries have reached the threshold. | workbook |
| 0x112C | `i3c_pio_frc` | `ibi` | [2] | wo | 0x0 | In-band interrupt ready, force bit. The condition is: the in-band interrupt queue has reached its threshold. | workbook |
| 0x112C | `i3c_pio_frc` | `rx` | [1] | wo | 0x0 | Receive data ready, force bit. The condition is: the receive queue has reached its threshold. | workbook |
| 0x112C | `i3c_pio_frc` | `tx` | [0] | wo | 0x0 | Transmit space ready, force bit. The condition is: the transmit queue has reached its threshold. | workbook |
| 0x1130 | `i3c_pio_ctrl` | `abort` | [2] | rw | 0x0 | Queue abort. Ends the running transfer and stops the command queue. | workbook |
| 0x1130 | `i3c_pio_ctrl` | `run` | [1] | rw | 0x0 | Queue run. Lets the controller take commands from the command queue. | workbook |
| 0x1130 | `i3c_pio_ctrl` | `en` | [0] | rw | 0x1 | Queue interface enable. Turns on the queue ports of the controller. | workbook |
| 0x1400 | `i3c_dat` | `i2c` | [31] | rw | 0x0 | Device type. Tells whether the entry describes an I2C device or an I3C device. | workbook |
| 0x1400 | `i3c_dat` | `retry` | [30:29] | rw | 0x0 | Retry number. The controller repeats a transfer this many times when the address is refused. | workbook |
| 0x1400 | `i3c_dat` | `da_par` | [23] | rw | 0x0 | Parity of the dynamic address. It is sent after the address in the assignment procedure. | workbook |
| 0x1400 | `i3c_dat` | `da` | [22:16] | rw | 0x0 | Dynamic address of the device. It is used in private transfers and to match a target request. | workbook |
| 0x1400 | `i3c_dat` | `crr_rej` | [14] | rw | 0x0 | Role request response. Selects how a controller role request of this device is answered. | workbook |
| 0x1400 | `i3c_dat` | `ibi_rej` | [13] | rw | 0x0 | Interrupt response. Selects how an in-band interrupt of this device is answered. | workbook |
| 0x1400 | `i3c_dat` | `ibi_pl` | [12] | rw | 0x0 | Interrupt payload. Tells whether an in-band interrupt of this device carries data. | workbook |
| 0x1400 | `i3c_dat` | `sa` | [6:0] | rw | 0x0 | Static address of the device. It is used for I2C transfers and for assignment from a static address. | workbook |
| 0x1500 | `i3c_dct_ph` | `pid` | [31:0] | ro | 0x0 | Provisioned ID bits 47 to 16 of the device that received an address. | workbook |
| 0x1504 | `i3c_dct_pl` | `pid` | [15:0] | ro | 0x0 | Provisioned ID bits 15 to 0 of the device that received an address. | workbook |
| 0x1508 | `i3c_dct_ch` | `bcr` | [15:8] | ro | 0x0 | Bus characteristics byte of the device that received an address. | workbook |
| 0x1508 | `i3c_dct_ch` | `dcr` | [7:0] | ro | 0x0 | Device characteristics byte of the device that received an address. | workbook |
| 0x150C | `i3c_dct_da` | `da` | [7:0] | ro | 0x0 | Assigned dynamic address in bits 6 to 0, with its parity bit in bit 7. | workbook |
| 0x1800 | `i3c_t_ext` | `len` | [23:8] | ro | 0x40 | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x1800 | `i3c_t_ext` | `id` | [7:0] | ro | 0xc0 | Capability number. It tells software what the registers after this header contain. | workbook |
| 0x1804 | `i3c_t_cap` | `sts_size` | [23:16] | ro | 0x8 | Message status queue size. Tells how many received messages can wait. | workbook |
| 0x1804 | `i3c_t_cap` | `tx_size` | [15:8] | ro | 0x5 | Transmit queue size code. Tells the depth of the target transmit queue. | workbook |
| 0x1804 | `i3c_t_cap` | `rx_size` | [7:0] | ro | 0x5 | Receive queue size code. Tells the depth of the target receive queue. | workbook |
| 0x1808 | `i3c_t_ctrl` | `rx_rst` | [17] | rwi | 0x0 | Receive reset. Empties the target receive queue and the message status queue. | workbook |
| 0x1808 | `i3c_t_ctrl` | `tx_rst` | [16] | rwi | 0x0 | Transmit reset. Empties the target transmit queue and drops the armed message. | workbook |
| 0x1808 | `i3c_t_ctrl` | `rx_dma` | [9] | rw | 0x0 | Receive DMA enable. Lets the target receive queue raise its DMA request. | workbook |
| 0x1808 | `i3c_t_ctrl` | `tx_dma` | [8] | rw | 0x0 | Transmit DMA enable. Lets the target transmit queue raise its DMA request. | workbook |
| 0x1808 | `i3c_t_ctrl` | `nack_all` | [6] | rw | 0x0 | Refuse private transfers. The target still answers the common command codes. | workbook |
| 0x1808 | `i3c_t_ctrl` | `sts_max` | [5] | rw | 0x0 | Speed limit report. Sets the speed limit bit in the bus characteristics of the target. | workbook |
| 0x1808 | `i3c_t_ctrl` | `hj_en` | [4] | rw | 0x0 | Hot-Join enable. Lets the target send a Hot-Join request while it has no address. | workbook |
| 0x1808 | `i3c_t_ctrl` | `bt_en` | [3] | rw | 0x0 | HDR-BT enable of the target. Reports and accepts HDR-BT transfers. | workbook |
| 0x1808 | `i3c_t_ctrl` | `ddr_en` | [2] | rw | 0x0 | HDR-DDR enable of the target. Reports and accepts HDR-DDR transfers. | workbook |
| 0x1808 | `i3c_t_ctrl` | `i2c_en` | [1] | rw | 0x0 | Static address enable. The target answers its static address as an I2C target until it has a dynamic address. | workbook |
| 0x1808 | `i3c_t_ctrl` | `en` | [0] | rw | 0x0 | Target enable. Lets the target follow the bus and answer its addresses. | workbook |
| 0x180C | `i3c_t_sts` | `rst_act` | [15:12] | ro | 0x0 | Armed reset action. Shows the action of the next target reset pattern. | workbook |
| 0x180C | `i3c_t_sts` | `act_sts` | [9:8] | ro | 0x0 | Activity state. Shows the bus activity that the controller has announced. | workbook |
| 0x180C | `i3c_t_sts` | `hdr_mode` | [7:6] | ro | 0x0 | HDR mode of the bus. Shows whether the bus is in an HDR mode now. | workbook |
| 0x180C | `i3c_t_sts` | `hj_on` | [5] | ro | 0x1 | Hot-Join permission. Shows whether the controller allows Hot-Join requests. | workbook |
| 0x180C | `i3c_t_sts` | `crr_on` | [4] | ro | 0x1 | Role request permission. Shows whether the controller allows role requests. | workbook |
| 0x180C | `i3c_t_sts` | `ibi_on` | [3] | ro | 0x1 | Interrupt permission. Shows whether the controller allows in-band interrupts. | workbook |
| 0x180C | `i3c_t_sts` | `act` | [1] | ro | 0x0 | Target active. Shows that the target has seen a STOP or the idle time after its enable. | workbook |
| 0x180C | `i3c_t_sts` | `busy` | [0] | ro | 0x0 | Target busy. Shows that the target is addressed in the running frame. | workbook |
| 0x1810 | `i3c_t_max` | `mrl` | [31:16] | rwi | 0x100 | Longest read length. The controller can change it with a common command code. | workbook |
| 0x1810 | `i3c_t_max` | `mwl` | [15:0] | rwi | 0x100 | Longest write length. The controller can change it with a common command code. | workbook |
| 0x1814 | `i3c_t_speed` | `ibi_len` | [31:24] | rw | 0x0 | Longest interrupt payload. The target reports it with the longest read length. | workbook |
| 0x1814 | `i3c_t_speed` | `turn` | [23:8] | rw | 0x0 | Longest read turnaround time. Reported when the target needs time between a write and a read. | workbook |
| 0x1814 | `i3c_t_speed` | `rd_max` | [6:4] | rw | 0x0 | Highest sustained read data rate that the target reports. | workbook |
| 0x1814 | `i3c_t_speed` | `wr_max` | [2:0] | rw | 0x0 | Highest sustained write data rate that the target reports. | workbook |
| 0x1818 | `i3c_t_gsts` | `vendor` | [15:8] | rw | 0x0 | Vendor status byte. It is sent unchanged in the device status answer. | workbook |
| 0x1818 | `i3c_t_gsts` | `act_mode` | [7:6] | rw | 0x0 | Activity mode. Tells the controller how fast the target can respond. | workbook |
| 0x1818 | `i3c_t_gsts` | `pend` | [3:0] | rw | 0x0 | Pending interrupt number. Tells the controller which interrupt of the target is waiting. | workbook |
| 0x181C | `i3c_t_rst` | `per_req` | [31] | w1c | 0x0 | Peripheral reset request. Shows that the bus asked for a reset of the I3C peripheral. | workbook |
| 0x181C | `i3c_t_rst` | `chip_time` | [23:16] | rw | 0x0 | Chip reset time. Reported to the controller as the time of a whole-chip reset. | workbook |
| 0x181C | `i3c_t_rst` | `per_time` | [15:8] | rw | 0x0 | Peripheral reset time. Reported to the controller as the time of a peripheral reset. | workbook |
| 0x1820 | `i3c_t_addr` | `da_vld` | [23] | ro | 0x0 | Dynamic address valid. Tells that the controller has assigned a dynamic address. | workbook |
| 0x1820 | `i3c_t_addr` | `da` | [22:16] | ro | 0x0 | Dynamic address that the active controller has assigned to this target. | workbook |
| 0x1820 | `i3c_t_addr` | `vt_en` | [8] | rw | 0x0 | Virtual target enable. Turns on this target address. | workbook |
| 0x1820 | `i3c_t_addr` | `sa_vld` | [7] | rw | 0x0 | Static address valid. Lets the target use its static address. | workbook |
| 0x1820 | `i3c_t_addr` | `sa` | [6:0] | rw | 0x0 | Static address of this target. It is used for I2C operation and for assignment from a static address. | workbook |
| 0x1830 | `i3c_t_char` | `bcr` | [15:8] | rw | 0x26 | Bus characteristics byte. Tells the controller which features the target has. | workbook |
| 0x1830 | `i3c_t_char` | `dcr` | [7:0] | rw | 0x0 | Device characteristics byte. Tells the controller the kind of device. | workbook |
| 0x1840 | `i3c_t_pidh` | `pid` | [15:0] | rw | 0x0 | Provisioned ID bits 47 to 32. They hold the manufacturer number and the ID type. | workbook |
| 0x1850 | `i3c_t_pidl` | `pid` | [31:0] | rw | 0x0 | Provisioned ID bits 31 to 0. They hold the part, instance and vendor numbers. | workbook |
| 0x1860 | `i3c_t_req` | `mdb` | [31:24] | rw | 0x0 | Mandatory data byte. The first data byte of the in-band interrupt. | workbook |
| 0x1860 | `i3c_t_req` | `plen` | [18:16] | rw | 0x0 | Extra payload length. Number of bytes that follow the mandatory data byte. | workbook |
| 0x1860 | `i3c_t_req` | `vt` | [9:8] | rw | 0x0 | Virtual target of the request. Selects the address that is sent. | workbook |
| 0x1860 | `i3c_t_req` | `type` | [4] | rw | 0x0 | Request type. Selects an in-band interrupt or a controller role request. | workbook |
| 0x1860 | `i3c_t_req` | `cancel` | [1] | wo | 0x0 | Request cancel. Drops a request that has not been sent yet. | workbook |
| 0x1860 | `i3c_t_req` | `start` | [0] | wo | 0x0 | Request start. Sends the request at the next chance on the bus. | workbook |
| 0x1864 | `i3c_t_req_dat` | `data` | [31:0] | rw | 0x0 | Extra payload bytes. Byte 0 is sent first after the mandatory data byte. | workbook |
| 0x1868 | `i3c_t_req_sts` | `result` | [6:4] | ro | 0x0 | Result of the last request. Tells how the active controller answered. | workbook |
| 0x1868 | `i3c_t_req_sts` | `pend` | [0] | ro | 0x0 | Request pending. Is 1 from the start until the request has a result. | workbook |
| 0x1870 | `i3c_t_tx_msg` | `vt` | [17:16] | wo | 0x0 | Virtual target of the message. Selects the address that may read the data. | workbook |
| 0x1870 | `i3c_t_tx_msg` | `len` | [15:0] | wo | 0x0 | Message length. The target ends the read after this number of bytes. | workbook |
| 0x1874 | `i3c_t_tx_port` | `data` | [31:0] | wo | 0x0 | Transmit data word. Byte 0 is sent first and the last word may be partly used. | workbook |
| 0x1878 | `i3c_t_rx_port` | `data` | [31:0] | ro | 0x0 | Receive data word. Byte 0 was received first and the last word may be partly used. | workbook |
| 0x187C | `i3c_t_msg` | `valid` | [31] | ro | 0x0 | Entry valid. Tells that the read returned a message entry. | workbook |
| 0x187C | `i3c_t_msg` | `err` | [30:28] | ro | 0x0 | Message result. Tells whether the message was received or sent without an error. | workbook |
| 0x187C | `i3c_t_msg` | `type` | [27:24] | ro | 0x0 | Message type. Tells which kind of transfer the entry describes. | workbook |
| 0x187C | `i3c_t_msg` | `vt` | [22:20] | ro | 0x0 | Target number of the message. For a group write it is the first member target. | workbook |
| 0x187C | `i3c_t_msg` | `len` | [15:0] | ro | 0x0 | Message length. Number of data bytes that were moved. | workbook |
| 0x1880 | `i3c_t_cmd` | `byte3` | [31:24] | ro | 0x0 | Command byte 3. For a common command code, byte 0 is the code and byte 1 is the defining byte. | workbook |
| 0x1880 | `i3c_t_cmd` | `byte2` | [23:16] | ro | 0x0 | Command byte 2. For a common command code, byte 0 is the code and byte 1 is the defining byte. | workbook |
| 0x1880 | `i3c_t_cmd` | `byte1` | [15:8] | ro | 0x0 | Command byte 1. For a common command code, byte 0 is the code and byte 1 is the defining byte. | workbook |
| 0x1880 | `i3c_t_cmd` | `byte0` | [7:0] | ro | 0x0 | Command byte 0. For a common command code, byte 0 is the code and byte 1 is the defining byte. | workbook |
| 0x1884 | `i3c_t_thr` | `rx` | [10:8] | rw | 0x1 | Receive threshold. The interrupt and the DMA request rise when this much data is waiting. | workbook |
| 0x1884 | `i3c_t_thr` | `tx` | [2:0] | rw | 0x1 | Transmit threshold. The interrupt and the DMA request rise when this much space is free. | workbook |
| 0x1888 | `i3c_t_lvl` | `msg` | [19:16] | ro | 0x0 | Number of message status entries that are waiting for software. | workbook |
| 0x1888 | `i3c_t_lvl` | `tx_free` | [15:8] | ro | 0x40 | Free space of the target transmit queue. | workbook |
| 0x1888 | `i3c_t_lvl` | `rx` | [7:0] | ro | 0x0 | Number of words that are waiting in the target receive queue. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `crc` | [13] | w1c | 0x0 | Checksum error, raw event bit. The event is: a checksum error was found in an HDR write. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `par` | [12] | w1c | 0x0 | Parity error, raw event bit. The event is: a parity error was found in a write or a command code. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `unf` | [11] | w1c | 0x0 | Transmit underflow, raw event bit. The event is: a read ended early because the transmit queue was empty. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `ovf` | [10] | w1c | 0x0 | Receive overflow, raw event bit. The event is: a byte was lost because the receive queue was full. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `crst` | [9] | w1c | 0x0 | Chip reset, raw event bit. The event is: the bus asked for a reset of the whole chip. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `prst` | [8] | w1c | 0x0 | Peripheral reset, raw event bit. The event is: the bus asked for a reset of the I3C peripheral. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `ccc` | [7] | w1c | 0x0 | Setting change, raw event bit. The event is: a common command code changed a target setting. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `group` | [6] | w1c | 0x0 | Group change, raw event bit. The event is: a group address was assigned or removed. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `addr` | [5] | w1c | 0x0 | Address change, raw event bit. The event is: a dynamic address was assigned, changed or removed. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `hj` | [4] | w1c | 0x0 | Hot-Join done, raw event bit. The event is: a Hot-Join request was acknowledged. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `req` | [3] | w1c | 0x0 | Request done, raw event bit. The event is: an in-band interrupt or role request has a result. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `msg` | [2] | w1c | 0x0 | Message done, raw event bit. The event is: a message status entry was written. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `txthr` | [1] | w1c | 0x0 | Transmit threshold, raw event bit. The event is: the transmit queue has at least the threshold of free space; set again while this is true. | workbook |
| 0x1890 | `i3c_t_irq_raw` | `rxthr` | [0] | w1c | 0x0 | Receive threshold, raw event bit. The event is: the receive queue holds at least the threshold; set again while this is true. | workbook |
| 0x1894 | `i3c_t_irq_en` | `crc` | [13] | rw | 0x0 | Checksum error, enable bit. The event is: a checksum error was found in an HDR write. | workbook |
| 0x1894 | `i3c_t_irq_en` | `par` | [12] | rw | 0x0 | Parity error, enable bit. The event is: a parity error was found in a write or a command code. | workbook |
| 0x1894 | `i3c_t_irq_en` | `unf` | [11] | rw | 0x0 | Transmit underflow, enable bit. The event is: a read ended early because the transmit queue was empty. | workbook |
| 0x1894 | `i3c_t_irq_en` | `ovf` | [10] | rw | 0x0 | Receive overflow, enable bit. The event is: a byte was lost because the receive queue was full. | workbook |
| 0x1894 | `i3c_t_irq_en` | `crst` | [9] | rw | 0x0 | Chip reset, enable bit. The event is: the bus asked for a reset of the whole chip. | workbook |
| 0x1894 | `i3c_t_irq_en` | `prst` | [8] | rw | 0x0 | Peripheral reset, enable bit. The event is: the bus asked for a reset of the I3C peripheral. | workbook |
| 0x1894 | `i3c_t_irq_en` | `ccc` | [7] | rw | 0x0 | Setting change, enable bit. The event is: a common command code changed a target setting. | workbook |
| 0x1894 | `i3c_t_irq_en` | `group` | [6] | rw | 0x0 | Group change, enable bit. The event is: a group address was assigned or removed. | workbook |
| 0x1894 | `i3c_t_irq_en` | `addr` | [5] | rw | 0x0 | Address change, enable bit. The event is: a dynamic address was assigned, changed or removed. | workbook |
| 0x1894 | `i3c_t_irq_en` | `hj` | [4] | rw | 0x0 | Hot-Join done, enable bit. The event is: a Hot-Join request was acknowledged. | workbook |
| 0x1894 | `i3c_t_irq_en` | `req` | [3] | rw | 0x0 | Request done, enable bit. The event is: an in-band interrupt or role request has a result. | workbook |
| 0x1894 | `i3c_t_irq_en` | `msg` | [2] | rw | 0x0 | Message done, enable bit. The event is: a message status entry was written. | workbook |
| 0x1894 | `i3c_t_irq_en` | `txthr` | [1] | rw | 0x0 | Transmit threshold, enable bit. The event is: the transmit queue has at least the threshold of free space; set again while this is true. | workbook |
| 0x1894 | `i3c_t_irq_en` | `rxthr` | [0] | rw | 0x0 | Receive threshold, enable bit. The event is: the receive queue holds at least the threshold; set again while this is true. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `crc` | [13] | rw | 0x0 | Checksum error, injection bit. The event is: a checksum error was found in an HDR write. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `par` | [12] | rw | 0x0 | Parity error, injection bit. The event is: a parity error was found in a write or a command code. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `unf` | [11] | rw | 0x0 | Transmit underflow, injection bit. The event is: a read ended early because the transmit queue was empty. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `ovf` | [10] | rw | 0x0 | Receive overflow, injection bit. The event is: a byte was lost because the receive queue was full. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `crst` | [9] | rw | 0x0 | Chip reset, injection bit. The event is: the bus asked for a reset of the whole chip. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `prst` | [8] | rw | 0x0 | Peripheral reset, injection bit. The event is: the bus asked for a reset of the I3C peripheral. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `ccc` | [7] | rw | 0x0 | Setting change, injection bit. The event is: a common command code changed a target setting. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `group` | [6] | rw | 0x0 | Group change, injection bit. The event is: a group address was assigned or removed. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `addr` | [5] | rw | 0x0 | Address change, injection bit. The event is: a dynamic address was assigned, changed or removed. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `hj` | [4] | rw | 0x0 | Hot-Join done, injection bit. The event is: a Hot-Join request was acknowledged. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `req` | [3] | rw | 0x0 | Request done, injection bit. The event is: an in-band interrupt or role request has a result. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `msg` | [2] | rw | 0x0 | Message done, injection bit. The event is: a message status entry was written. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `txthr` | [1] | rw | 0x0 | Transmit threshold, injection bit. The event is: the transmit queue has at least the threshold of free space; set again while this is true. | workbook |
| 0x1898 | `i3c_t_irq_inj` | `rxthr` | [0] | rw | 0x0 | Receive threshold, injection bit. The event is: the receive queue holds at least the threshold; set again while this is true. | workbook |
| 0x189C | `i3c_t_irq_sts` | `crc` | [13] | ro | 0x0 | Checksum error, enabled status bit. The event is: a checksum error was found in an HDR write. | workbook |
| 0x189C | `i3c_t_irq_sts` | `par` | [12] | ro | 0x0 | Parity error, enabled status bit. The event is: a parity error was found in a write or a command code. | workbook |
| 0x189C | `i3c_t_irq_sts` | `unf` | [11] | ro | 0x0 | Transmit underflow, enabled status bit. The event is: a read ended early because the transmit queue was empty. | workbook |
| 0x189C | `i3c_t_irq_sts` | `ovf` | [10] | ro | 0x0 | Receive overflow, enabled status bit. The event is: a byte was lost because the receive queue was full. | workbook |
| 0x189C | `i3c_t_irq_sts` | `crst` | [9] | ro | 0x0 | Chip reset, enabled status bit. The event is: the bus asked for a reset of the whole chip. | workbook |
| 0x189C | `i3c_t_irq_sts` | `prst` | [8] | ro | 0x0 | Peripheral reset, enabled status bit. The event is: the bus asked for a reset of the I3C peripheral. | workbook |
| 0x189C | `i3c_t_irq_sts` | `ccc` | [7] | ro | 0x0 | Setting change, enabled status bit. The event is: a common command code changed a target setting. | workbook |
| 0x189C | `i3c_t_irq_sts` | `group` | [6] | ro | 0x0 | Group change, enabled status bit. The event is: a group address was assigned or removed. | workbook |
| 0x189C | `i3c_t_irq_sts` | `addr` | [5] | ro | 0x0 | Address change, enabled status bit. The event is: a dynamic address was assigned, changed or removed. | workbook |
| 0x189C | `i3c_t_irq_sts` | `hj` | [4] | ro | 0x0 | Hot-Join done, enabled status bit. The event is: a Hot-Join request was acknowledged. | workbook |
| 0x189C | `i3c_t_irq_sts` | `req` | [3] | ro | 0x0 | Request done, enabled status bit. The event is: an in-band interrupt or role request has a result. | workbook |
| 0x189C | `i3c_t_irq_sts` | `msg` | [2] | ro | 0x0 | Message done, enabled status bit. The event is: a message status entry was written. | workbook |
| 0x189C | `i3c_t_irq_sts` | `txthr` | [1] | ro | 0x0 | Transmit threshold, enabled status bit. The event is: the transmit queue has at least the threshold of free space; set again while this is true. | workbook |
| 0x189C | `i3c_t_irq_sts` | `rxthr` | [0] | ro | 0x0 | Receive threshold, enabled status bit. The event is: the receive queue holds at least the threshold; set again while this is true. | workbook |
| 0x18C0 | `i3c_t_grp` | `valid` | [7] | ro | 0x0 | Group address valid. Tells that the controller has assigned this group address. | workbook |
| 0x18C0 | `i3c_t_grp` | `addr` | [6:0] | ro | 0x0 | Group address that the active controller has assigned. Entry number is target number times group number per target plus index. | workbook |
| 0x1900 | `i3c_id_ext` | `len` | [23:8] | ro | 0x4 | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x1900 | `i3c_id_ext` | `id` | [7:0] | ro | 0x1 | Capability number. It tells software what the registers after this header contain. | workbook |
| 0x1904 | `i3c_id_vendor` | `vendor` | [31:0] | ro | 0x0 | Vendor number given by MIPI. This IP has no assigned number and reports zero. | workbook |
| 0x1908 | `i3c_id_ver` | `ver` | [31:0] | ro | 0x10000 | Component version. Holds the major number in the upper half and the minor number in the lower half. | workbook |
| 0x190C | `i3c_id_type` | `type` | [31:0] | ro | 0x1f | Component type. Holds the number of this IP in the VLSIT collection. | workbook |
| 0x1910 | `i3c_mode_ext` | `len` | [23:8] | ro | 0x2 | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x1910 | `i3c_mode_ext` | `id` | [7:0] | ro | 0x2 | Capability number. It tells software what the registers after this header contain. | workbook |
| 0x1914 | `i3c_mode_cap` | `mode` | [5:4] | ro | 0x3 | Supported bus roles of the instance. Follows the build parameters. | workbook |
| 0x1918 | `i3c_dbg_ext` | `len` | [23:8] | ro | 0x5 | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x1918 | `i3c_dbg_ext` | `id` | [7:0] | ro | 0xc | Capability number. It tells software what the registers after this header contain. | workbook |
| 0x191C | `i3c_dbg_que` | `ibi_cnt` | [28:24] | ro | 0x0 | Number of status entries in the in-band interrupt queue. | workbook |
| 0x191C | `i3c_dbg_que` | `ibi` | [23:16] | ro | 0x0 | Number of words in the in-band interrupt queue. | workbook |
| 0x191C | `i3c_dbg_que` | `resp` | [15:8] | ro | 0x0 | Number of responses that are waiting in the response queue. | workbook |
| 0x191C | `i3c_dbg_que` | `cmd_free` | [7:0] | ro | 0x10 | Number of free entries in the command queue. | workbook |
| 0x1920 | `i3c_dbg_buf` | `rx` | [15:8] | ro | 0x0 | Number of words that are waiting in the controller receive queue. | workbook |
| 0x1920 | `i3c_dbg_buf` | `tx_free` | [7:0] | ro | 0x40 | Free space of the controller transmit queue. | workbook |
| 0x1924 | `i3c_dbg_state` | `tid` | [27:24] | ro | 0x0 | Transaction number of the command that is running now. | workbook |
| 0x1924 | `i3c_dbg_state` | `state` | [21:16] | ro | 0x0 | Transfer state of the controller. Uses the state numbers of the HCI debug capability. | workbook |
| 0x1924 | `i3c_dbg_state` | `xfer` | [13:8] | ro | 0x0 | Transfer type of the controller. Uses the type numbers of the HCI debug capability. | workbook |
| 0x1924 | `i3c_dbg_state` | `sda` | [1] | ro | 0x1 | SDA line level after the synchronizer. It repeats the pad status for HCI drivers. | workbook |
| 0x1924 | `i3c_dbg_state` | `scl` | [0] | ro | 0x1 | SCL line level after the synchronizer. It repeats the pad status for HCI drivers. | workbook |
| 0x1928 | `i3c_dbg_err` | `ce2` | [7:0] | ro | 0x0 | Number of missing broadcast acknowledges. Counts the error type CE2. | workbook |
| 0x192C | `i3c_sc_ext` | `len` | [23:8] | ro | 0xe | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x192C | `i3c_sc_ext` | `id` | [7:0] | ro | 0x12 | Capability number. It tells software what the registers after this header contain. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `en` | [31:30] | rw | 0x0 | Standby role enable. Selects how the IP joins the bus when it can hand over the role. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `rst_chip` | [20] | rw | 0x0 | Chip reset report. Lets the standby role accept the whole-chip reset action. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `daa_ent` | [15] | rw | 0x0 | Address by ENTDAA. Lets the standby role take an address in the arbitrated procedure. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `daa_dasa` | [14] | rw | 0x0 | Address by SETDASA. Lets the standby role take an address from its static address. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `daa_aasa` | [13] | rw | 0x0 | Address by SETAASA. Lets the standby role use its static address as dynamic address. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `xact_en` | [12] | rw | 0x1 | Target transfer enable. Lets the standby role pass private transfers to the target block. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `crr_send` | [5] | wo | 0x0 | Role request. Asks the active controller for the controller role. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `slept` | [4] | rwi | 0x0 | Return from deep sleep. Tells the active controller that this device has lost bus traffic. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `prime` | [3] | rw | 0x1 | Automatic accept. After it has given the role away, the IP can take it back without software. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `acr_op` | [2] | rwi | 0x1 | Role target state. Selects whether the IP keeps, gives or accepts the controller role. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `dly_nak` | [1] | w1c | 0x0 | Handoff delay. The role is refused until software has read the new device lists. | workbook |
| 0x1930 | `i3c_sc_ctrl` | `rx_nak` | [0] | w1c | 0x0 | Pending receive data. The role is refused until software has read the received messages. | workbook |
| 0x1934 | `i3c_sc_addr` | `da_vld` | [31] | ro | 0x0 | Dynamic address valid. Tells that the standby role has a dynamic address. | workbook |
| 0x1934 | `i3c_sc_addr` | `da` | [22:16] | ro | 0x0 | Dynamic address of the standby role, assigned by the active controller. | workbook |
| 0x1934 | `i3c_sc_addr` | `sa_vld` | [15] | rw | 0x0 | Static address valid. Lets the standby role use its static address. | workbook |
| 0x1934 | `i3c_sc_addr` | `sa` | [6:0] | rw | 0x0 | Static address of the standby role for assignment from a static address. | workbook |
| 0x1938 | `i3c_sc_cap` | `ent` | [15] | ro | 0x1 | ENTDAA support. Tells that the standby role can take an address in the arbitrated procedure. | workbook |
| 0x1938 | `i3c_sc_cap` | `dasa` | [14] | ro | 0x1 | SETDASA support. Tells that the standby role can take an address from its static address. | workbook |
| 0x1938 | `i3c_sc_cap` | `aasa` | [13] | ro | 0x1 | SETAASA support. Tells that the static address can become the dynamic address. | workbook |
| 0x1938 | `i3c_sc_cap` | `xact` | [12] | ro | 0x1 | Target transfer support. Tells that the target block serves private transfers. | workbook |
| 0x1938 | `i3c_sc_cap` | `crr` | [5] | ro | 0x1 | Role request support. Tells that the standby role can ask for the controller role. | workbook |
| 0x1940 | `i3c_sc_sts` | `hj_done` | [8] | ro | 0x0 | Hot-Join sent. Tells that the standby role has sent a Hot-Join request at least once. | workbook |
| 0x1940 | `i3c_sc_sts` | `crr` | [7:5] | ro | 0x0 | Role request result. Tells how the active controller answered the role request. | workbook |
| 0x1940 | `i3c_sc_sts` | `own` | [2] | ro | 0x0 | Active controller state. Repeats the state of the HCI present state register. | workbook |
| 0x1944 | `i3c_sc_char` | `bcr_fix` | [31:29] | ro | 0x3 | Fixed bus characteristics bits 7 to 5. They announce a device that can be a controller. | workbook |
| 0x1944 | `i3c_sc_char` | `bcr_var` | [28:24] | rw | 0x0 | Bus characteristics bits 4 to 0. They announce the interrupt and speed features. | workbook |
| 0x1944 | `i3c_sc_char` | `dcr` | [23:16] | rw | 0x0 | Device characteristics byte of the standby role. | workbook |
| 0x1944 | `i3c_sc_char` | `pid_hi` | [15:1] | rw | 0x0 | Provisioned ID bits 47 to 33. They hold the manufacturer number. | workbook |
| 0x1948 | `i3c_sc_pid` | `pid` | [31:0] | rw | 0x0 | Provisioned ID bits 31 to 0 of the standby role. | workbook |
| 0x194C | `i3c_sc_int` | `da_err` | [19] | w1c | 0x0 | Address reset error, status bit. The condition is: the address could not be reset or assigned again. | workbook |
| 0x194C | `i3c_sc_int` | `ccc_nak` | [18] | w1c | 0x0 | Command refused, status bit. The condition is: a direct command code was refused because it is not supported. | workbook |
| 0x194C | `i3c_sc_int` | `ccc_mod` | [17] | w1c | 0x0 | Setting change, status bit. The condition is: a common command code changed a setting. | workbook |
| 0x194C | `i3c_sc_int` | `rst_act` | [16] | w1c | 0x0 | Reset action, status bit. The condition is: a reset action was followed by the target reset pattern. | workbook |
| 0x194C | `i3c_sc_int` | `acc_err` | [14] | w1c | 0x0 | Accept error, status bit. The condition is: the controller role could not be taken because of an error. | workbook |
| 0x194C | `i3c_sc_int` | `acc_ok` | [13] | w1c | 0x0 | Accept done, status bit. The condition is: the IP is now the active controller. | workbook |
| 0x194C | `i3c_sc_int` | `acc_nak` | [12] | w1c | 0x0 | Accept refused, status bit. The condition is: the IP refused the controller role. | workbook |
| 0x194C | `i3c_sc_int` | `da_chg` | [11] | w1c | 0x0 | Address change, status bit. The condition is: the dynamic address was changed by the active controller. | workbook |
| 0x194C | `i3c_sc_int` | `crr` | [10] | w1c | 0x0 | Role request answered, status bit. The condition is: the active controller answered the role request. | workbook |
| 0x194C | `i3c_sc_int` | `ho_ce3` | [3] | w1c | 0x0 | Role returned, status bit. The condition is: the new controller was not active and this IP took the role back. | workbook |
| 0x194C | `i3c_sc_int` | `ho_err` | [2] | w1c | 0x0 | Handoff failed, status bit. The condition is: the role handoff was cancelled because of an error. | workbook |
| 0x194C | `i3c_sc_int` | `ho_prim` | [1] | w1c | 0x0 | Handoff done, accept allowed, status bit. The condition is: the role was given away and may be accepted again without software. | workbook |
| 0x194C | `i3c_sc_int` | `ho_rem` | [0] | w1c | 0x0 | Handoff done, stays standby, status bit. The condition is: the role was given away and software must allow a new accept. | workbook |
| 0x1954 | `i3c_sc_int_en` | `da_err` | [19] | rw | 0x1 | Address reset error, signal enable bit. The condition is: the address could not be reset or assigned again. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ccc_nak` | [18] | rw | 0x1 | Command refused, signal enable bit. The condition is: a direct command code was refused because it is not supported. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ccc_mod` | [17] | rw | 0x0 | Setting change, signal enable bit. The condition is: a common command code changed a setting. | workbook |
| 0x1954 | `i3c_sc_int_en` | `rst_act` | [16] | rw | 0x0 | Reset action, signal enable bit. The condition is: a reset action was followed by the target reset pattern. | workbook |
| 0x1954 | `i3c_sc_int_en` | `acc_err` | [14] | rw | 0x0 | Accept error, signal enable bit. The condition is: the controller role could not be taken because of an error. | workbook |
| 0x1954 | `i3c_sc_int_en` | `acc_ok` | [13] | rw | 0x0 | Accept done, signal enable bit. The condition is: the IP is now the active controller. | workbook |
| 0x1954 | `i3c_sc_int_en` | `acc_nak` | [12] | rw | 0x0 | Accept refused, signal enable bit. The condition is: the IP refused the controller role. | workbook |
| 0x1954 | `i3c_sc_int_en` | `da_chg` | [11] | rw | 0x0 | Address change, signal enable bit. The condition is: the dynamic address was changed by the active controller. | workbook |
| 0x1954 | `i3c_sc_int_en` | `crr` | [10] | rw | 0x0 | Role request answered, signal enable bit. The condition is: the active controller answered the role request. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ho_ce3` | [3] | rw | 0x0 | Role returned, signal enable bit. The condition is: the new controller was not active and this IP took the role back. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ho_err` | [2] | rw | 0x0 | Handoff failed, signal enable bit. The condition is: the role handoff was cancelled because of an error. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ho_prim` | [1] | rw | 0x0 | Handoff done, accept allowed, signal enable bit. The condition is: the role was given away and may be accepted again without software. | workbook |
| 0x1954 | `i3c_sc_int_en` | `ho_rem` | [0] | rw | 0x0 | Handoff done, stays standby, signal enable bit. The condition is: the role was given away and software must allow a new accept. | workbook |
| 0x1958 | `i3c_sc_frc` | `da_err` | [19] | wo | 0x0 | Address reset error, force bit. The condition is: the address could not be reset or assigned again. | workbook |
| 0x1958 | `i3c_sc_frc` | `ccc_nak` | [18] | wo | 0x0 | Command refused, force bit. The condition is: a direct command code was refused because it is not supported. | workbook |
| 0x1958 | `i3c_sc_frc` | `ccc_mod` | [17] | wo | 0x0 | Setting change, force bit. The condition is: a common command code changed a setting. | workbook |
| 0x1958 | `i3c_sc_frc` | `rst_act` | [16] | wo | 0x0 | Reset action, force bit. The condition is: a reset action was followed by the target reset pattern. | workbook |
| 0x1958 | `i3c_sc_frc` | `acc_err` | [14] | wo | 0x0 | Accept error, force bit. The condition is: the controller role could not be taken because of an error. | workbook |
| 0x1958 | `i3c_sc_frc` | `acc_ok` | [13] | wo | 0x0 | Accept done, force bit. The condition is: the IP is now the active controller. | workbook |
| 0x1958 | `i3c_sc_frc` | `acc_nak` | [12] | wo | 0x0 | Accept refused, force bit. The condition is: the IP refused the controller role. | workbook |
| 0x1958 | `i3c_sc_frc` | `da_chg` | [11] | wo | 0x0 | Address change, force bit. The condition is: the dynamic address was changed by the active controller. | workbook |
| 0x1958 | `i3c_sc_frc` | `crr` | [10] | wo | 0x0 | Role request answered, force bit. The condition is: the active controller answered the role request. | workbook |
| 0x1958 | `i3c_sc_frc` | `ho_ce3` | [3] | wo | 0x0 | Role returned, force bit. The condition is: the new controller was not active and this IP took the role back. | workbook |
| 0x1958 | `i3c_sc_frc` | `ho_err` | [2] | wo | 0x0 | Handoff failed, force bit. The condition is: the role handoff was cancelled because of an error. | workbook |
| 0x1958 | `i3c_sc_frc` | `ho_prim` | [1] | wo | 0x0 | Handoff done, accept allowed, force bit. The condition is: the role was given away and may be accepted again without software. | workbook |
| 0x1958 | `i3c_sc_frc` | `ho_rem` | [0] | wo | 0x0 | Handoff done, stays standby, force bit. The condition is: the role was given away and software must allow a new accept. | workbook |
| 0x195C | `i3c_sc_gcap` | `byte2` | [11:8] | rw | 0x0 | Device interaction bits. Tells other controllers how this IP works as active controller. | workbook |
| 0x195C | `i3c_sc_gcap` | `byte1` | [2:0] | rw | 0x0 | Bus configuration bits. Tells other controllers which bus features this IP supports. | workbook |
| 0x1960 | `i3c_sc_rsta` | `clr_da` | [31] | rw | 0x1 | Address clear. Removes the dynamic address after a target reset pattern with a reset action. | workbook |
| 0x1960 | `i3c_sc_rsta` | `chip_time` | [23:16] | rw | 0x0 | Chip reset time. Reported to the controller as the time of a whole-chip reset. | workbook |
| 0x1960 | `i3c_sc_rsta` | `per_time` | [15:8] | rw | 0x0 | Peripheral reset time. Reported to the controller as the time of a peripheral reset. | workbook |
| 0x1960 | `i3c_sc_rsta` | `action` | [7:0] | ro | 0x0 | Last reset action. Shows the defining byte of the last reset action command. | workbook |
| 0x1964 | `i3c_end_ext` | `len` | [23:8] | ro | 0x1 | Length of this capability with its header. It leads to the next capability in the list. | workbook |
| 0x1964 | `i3c_end_ext` | `id` | [7:0] | ro | 0x0 | Capability number. It tells software what the registers after this header contain. | workbook |

## 7. Software sequence (basic configuration)

| Step | Action | Register / offset | Value | Wait or condition | Purpose | Evidence |
|---|---|---|---|---|---|---|
| 1 | read | `i3c_version` (0x0), `i3c_cap` (0x4) | - | none | check the build | design specification 11.2 |
| 2 | write | `i3c_config` (0x8) | bus type, version | both roles off | select the bus | design specification 11.2 |
| 3 | write | `i3c_tm_*` (0x40 to 0x7C) | times for the core clock | both roles off | bus timing | design specification 11.2 |
| 4 | write | `i3c_dat` (0x1400) | one entry for each device | none | device table | design specification 11.2 |
| 5 | write | `i3c_hci_sts_en`, `i3c_hci_sig_en`, `i3c_pio_*_en` | needed events | none | interrupts | design specification 11.2 |
| 6 | write | `i3c_hc_ctrl.bus_en` (0x1004) | 1 | none | controller on | design specification 11.2 |
| 7 | write | `i3c_cmd_port` (0x1100) | two words of a command | command queue not full | first command | design specification 11.2 |
| 8 | read | `i3c_resp_port` (0x1104) | - | response interrupt | result | design specification 11.2 |

## 8. Requirement and modification analysis

### 8.1 Requirement

Add the approved safety mechanisms to the IP, selected by a parameter. With the parameter at 0, the function of the IP stays as it is today, except for the additional registers and tied ports. Lockstep covers one clock only, has no synchronizer inside, and has all inputs and outputs in the same domain. No latches. m_i3c_top holds instances only.

| Parameter | Value | Content |
|---|---|---|
| `PARA_ASIL_TARGET` | 0 (default) | no safety hardware |
| `PARA_ASIL_TARGET` | 1 | ASIL B set: SM-03, SM-04B, SM-05, SM-06, SM-08A, SM-09, SM-10, SM-11 |
| `PARA_ASIL_TARGET` | 2 | ASIL D set: as 1, with SM-07 added and SM-08B in place of SM-08A |

REC-11 needs no second parameter: a product that uses the target role at ASIL B selects value 2.

**Difference from the approved mechanism list.** SM-04B, the register copy, replaces the register signature SM-04A in the ASIL B set. The generated register block has one read multiplexer, so the signature leaves a wrong read selection undetected, and the coverage of SM-03 in the FMEDA assumes a separate read path. The copy supplies that second read path and is already needed for ASIL D. From the block estimates of the safety analysis, the added area of the ASIL B set rises from about 51 % to about 70 % at the default depth; the ASIL D set stays at about 78 %.

### 8.2 Mapping to the RTL

| Requirement item | Module | Code region | Why this location | Evidence |
|---|---|---|---|---|
| REC-01, SM-03 | m_i3c_sfty_mon (new), m_i3c_top | APB code check at the slave port; read data code made from the read data of the register copy | the generated register block must not be edited | `rtl/csr/m_vlsit_csr_i3c.sv:5835` |
| REC-02, SM-04B | m_i3c_top, m_i3c_sfty_dcls (new) | second instance of m_vlsit_csr_i3c with its own request crossing; compare of all settings | reuses the generator | `rtl/csr/m_vlsit_csr_i3c.sv:2111` |
| REC-03, SM-05 | m_i3c_fifo, m_i3c_sfty_ecc (new) | code bits and word index beside each stored word; the check sits at the output of the queue | one place serves 8 queues, flops and RAM | `rtl/m_i3c_fifo.sv:238` |
| REC-04, SM-06 | m_i3c_sfty_dcls (new), m_i3c_host, m_i3c_fifo | delayed second instances of m_i3c_host, m_i3c_ctrl_cmd, m_i3c_ctrl_bit and m_i3c_ctrl_hdr; the queue memories are shared | these modules use only CLK-CORE | `rtl/m_i3c_host.sv:645` |
| REC-05, SM-07 | m_i3c_tgt_core, m_i3c_tgt_cdc (new), m_i3c_sfty_dcls | crossing FIFOs, live status flops and synchronizers move out of m_i3c_tgt_core | the rest then has one clock and can run in lockstep | `rtl/m_i3c_tgt_core.sv:554`, `rtl/m_i3c_tgt_core.sv:906`, `rtl/m_i3c_tgt_core.sv:1502` |
| REC-06, REC-11, SM-08A, SM-08B | m_i3c_sfty_tgt (new) | second decoder of the bus on CLK-CORE with its own synchronizers | the target engines have no core clock | `rtl/m_i3c_tgt_sdr.sv:603` |
| REC-07, SM-09 | m_i3c_sfty_mon, m_i3c_pad | compare of driven and seen levels; the release enters the existing scan gate of the enables, so the SCL to SDA path gets no further gate | last point before the pins | `rtl/m_i3c_pad.sv:424` |
| REC-08, SM-10, OI-04 | m_i3c_sfty_mon | progress timers for a transfer, a request, a handoff and a held line; limit at most 4 ms, held by a lock | independent of the timers in the engines | `rtl/m_i3c_ctrl_bit.sv:876` |
| REC-09, SM-11 | m_i3c_sfty_mon | alarm status, two-rail alarm output, stop of new commands, bus release | common reaction point | `rtl/m_i3c_host.sv:1031` |
| REC-10 | m_i3c_tgt_sdr, m_i3c_tgt_hdr, m_i3c_ctrl_hdr | inversion of one received check bit in front of each checker | tests SM-01 in silicon | `rtl/m_i3c_tgt_sdr.sv:603` |
| OI-03 | m_i3c_fifo, m_i3c_host, m_i3c_sfty_mon | status bit for a push into a full queue and a read of an empty queue | the word is lost without a trace today | `rtl/m_i3c_fifo.sv:83` |

### 8.3 Strategies (at most three, ranked, one recommended)

| Strategy | Functional coverage | RTL change size | Software-flow impact | New module | Interface and compatibility | Risk |
|---|---|---|---|---|---|---|
| A (recommended): register copy in both sets | all recommendations | up to 13 files edited, 5 new | additional start-up steps, only with the parameter above 0 | 5 | new ports, tied off when unused | about 19 points more area for ASIL B than the approved estimate |
| B: signature for ASIL B, copy for ASIL D | read path of the ASIL B set needs a second read multiplexer from a new generator script | as A plus a generated file | as A | 6 | as A | two register mechanisms to verify, a second generator to maintain |
| C: only the ASIL D set | all recommendations | slightly less than A | as A | 5 | one safety value only | no lighter build for ASIL B |

### 8.4 Affected files

| Module | File | Code region | Proposed change | Reason |
|---|---|---|---|---|
| m_i3c_top | `rtl/m_i3c_top.sv` | ports, parameters, instances | new parameter, ports and instances | integration |
| m_vlsit_csr_i3c, m_vlsit_csr_sync | `rtl/csr/` | whole folder | regenerated from the workbook | new registers |
| m_i3c_host | `rtl/m_i3c_host.sv` | queue instances, status | memory data ports for the second copy, overflow events | SM-05, SM-06, OI-03 |
| m_i3c_fifo | `rtl/m_i3c_fifo.sv` | storage path | code bits, option without memory for the copy | SM-05, SM-06 |
| m_i3c_ctrl_cmd | `rtl/m_i3c_ctrl_cmd.sv` | command start | stop of new commands after an alarm | SM-11 |
| m_i3c_ctrl_hdr | `rtl/m_i3c_ctrl_hdr.sv` | CRC and parity check | error injection | REC-10 |
| m_i3c_tgt_sdr, m_i3c_tgt_hdr | `rtl/m_i3c_tgt_sdr.sv`, `rtl/m_i3c_tgt_hdr.sv` | parity and CRC check | error injection | REC-10 |
| m_i3c_tgt_core | `rtl/m_i3c_tgt_core.sv` | crossings | moved to m_i3c_tgt_cdc without a change of function | REC-05 |
| m_i3c_pad | `rtl/m_i3c_pad.sv` | output enables | release input in the existing gate | SM-09, SM-11 |
| new modules | `rtl/m_i3c_tgt_cdc.sv`, `rtl/m_i3c_sfty_ecc.sv`, `rtl/m_i3c_sfty_dcls.sv`, `rtl/m_i3c_sfty_tgt.sv`, `rtl/m_i3c_sfty_mon.sv` | all | new | section 8.11 |
| file list | `rtl/filelist.f` | order | new files | build |
| supporting files | design specification, 11 module specifications plus 5 new ones, CSR workbook, `sdc/`, `safety/`, `README.md` | related sections | update | the user asked for the specification first |

### 8.5 Style profile

| Convention | Current RTL evidence | Rule applied to the change |
|---|---|---|
| Module and file naming | `rtl/m_i3c_fifo.sv:13` | keep the existing form |
| Reset and clock enable | `rtl/m_i3c_fifo.sv:92` | keep: asynchronous active-low reset, one clock for each process |
| FSM encoding and comments | `rtl/m_i3c_tgt_core.sv:268` | keep |
| Header and indentation | `rtl/m_i3c_fifo.sv:1` | keep |

Format change requested by the user: none.

### 8.6 Minimal-change rationale

- The engines are reused as second instances, not rewritten. m_i3c_ctrl_bit and m_i3c_tgt_ccc keep their source unchanged.
- The register block changes only through the workbook.
- The split of m_i3c_tgt_core applies to every build, because one source with two hierarchies would have to be verified twice. Its function does not change.
- The safety modules build nothing at `PARA_ASIL_TARGET` = 0.

### 8.7 CSR delta

| Register | Baseline state | New state | Offset | Free-range evidence | Policy | Approval |
|---|---|---|---|---|---|---|
| `i3c_version` | 1.0 | 1.1 | 0x0 | not applicable | approved-change | user, 2026-12-27 |
| `i3c_sfty_cap` | absent | safety target and mechanisms of the build | 0x90 | the map has no register from 0x90 to 0xFFF | added-free | user, 2026-12-27 |
| `i3c_sfty_ctrl` | absent | lock, watchdog limit | 0x94 | as above | added-free | user, 2026-12-27 |
| `i3c_sfty_en` | absent | alarm enable for each mechanism, held by the lock | 0x98 | as above | added-free | user, 2026-12-27 |
| `i3c_sfty_sts` | absent | alarm and overflow status, write 1 to clear | 0x9C | as above | added-free | user, 2026-12-27 |
| `i3c_sfty_inj` | absent | injection key, mechanism, signal group, arm | 0xA0 | as above | added-free | user, 2026-12-27 |
| `i3c_sfty_inj_sts` | absent | armed and done | 0xA4 | as above | added-free | user, 2026-12-27 |
| `i3c_sfty_cnt` | absent | number of corrected queue words | 0xA8 | as above | added-free | user, 2026-12-27 |

New ports of m_i3c_top: code of APB address and control, code of write data, code of read data, and `o_sfty_alarm[1:0]`. They exist in every build; with the parameter at 0 the inputs are ignored and the outputs are constant.

### 8.8 Software-sequence delta

Unchanged for `PARA_ASIL_TARGET` = 0. For 1 and 2, three steps come before the role is switched on: test each mechanism with `i3c_sfty_inj`, set the watchdog limit and the enables, set the lock. After an alarm, software reads and clears `i3c_sfty_sts`, resets the queues and restarts the role.

### 8.9 Pre-existing defects

| ID | RTL evidence | Observed behavior | Required behavior | Evidence | Status | Decision date |
|---|---|---|---|---|---|---|
| PD-001 | `rtl/m_i3c_fifo.sv:83` | a push into a full queue is lost without a status | a lost word is indicated; proposed: status bit and alarm in a safety build, status bit only otherwise | OI-03 of the safety specification; the design specification documents the loss | CONFIRMED | 2026-12-27 |
| PD-002 | `rtl/m_i3c_ctrl_bit.sv:876` | limit 0 switches the stretch time-out off, and its reset value of 25 ms is longer than the FTTI of 10 ms | bounded detection time; proposed: keep register and reset value, the watchdog SM-10 covers it | OI-04 of the safety specification | CONFIRMED | 2026-12-27 |

### 8.10 Test plan

These tests run after the specification and RTL are complete, as the user decided.

| Test | Kind | What it checks | Requirement item | Expected on baseline | Expected on modified | Source of the expected value |
|---|---|---|---|---|---|---|
| existing regression, parameter 0 | basic | all functional tests of the verification specification v0.5 | existing behavior | pass | pass | verification specification |
| reset values and register access | basic | default values of all existing registers | existing behavior | pass | pass | CSR workbook |
| start-up test of each mechanism | feature | injection gives the status bit and both alarm rails | REC-01 to REC-10 | fail | pass | safety specification, section 6 |
| queue overflow status | feature | lost word is indicated | PD-001 | fail | pass | section 8.9 |
| fault injection campaign | feature | bit flips and stuck-at faults for each block, coverage against the FMEDA | SM-03 to SM-11 | fail | pass | safety specification, section 10 |
| no false alarm | feature | full regression with parameter 1 and 2 ends without an alarm | SM-03 to SM-11 | fail | pass | safety goals |

Validation commands during the RTL work: rule check, lint against the snapshot (`vlsit_ip_verify.py lint-diff`), elaboration of all parameter sets, logic depth, and an equivalence check of the split target core. Afterwards the simulation matrix.

### 8.11 Budget and approval

| Item | Value |
|---|---|
| Change budget | 50 % of the baseline RTL code lines, regenerated register block included |
| Baseline RTL code lines | about 16700; the exact count comes from the metric script after the change |
| Maximum files changed | 13 existing (file list and generated files included) and 5 new RTL files |
| New modules | m_i3c_tgt_cdc (lockstep needs one clock), m_i3c_sfty_ecc (used by 8 queues), m_i3c_sfty_dcls (second copies must stay apart in layout), m_i3c_sfty_tgt (independent decoder), m_i3c_sfty_mon (APB code, pad monitor, watchdog, alarm, injection) |
| Register policy | existing registers unchanged except the minor version; new registers at free addresses |

Do you approve plan version 1, including the listed RTL files, the defect decisions, the proposed behavior, the tests and
the validation commands? Reply APPROVE, REVISE, or STOP.

## 9. Implementation results

### 9.1 Traceability and changed files

| Requirement item | Module | `file:line` | Summary of the change |
|---|---|---|---|
| REC-01, SM-03 | m_i3c_sfty_mon, m_i3c_sfty_ecc | `rtl/m_i3c_sfty_mon.sv:359` | check of the APB codes, code of the read data from the register copy |
| REC-02, SM-04B | m_i3c_sfty_dcls, m_i3c_sfty_mon | `rtl/m_i3c_sfty_dcls.sv:940`, `rtl/m_i3c_sfty_mon.sv:540` | register copy with replayed accesses; a settings difference of 32 cycles is an error |
| REC-03, SM-05 | m_i3c_fifo, m_i3c_sfty_ecc | `rtl/m_i3c_fifo.sv:285` | code over data and word index, corrects one bit and detects two |
| REC-04, SM-06 | m_i3c_sfty_dcls | `rtl/m_i3c_sfty_dcls.sv:1633` | second copies of the host and controller engines, 2 cycles behind |
| REC-05, SM-07 | m_i3c_tgt_cdc, m_i3c_tgt_core, m_i3c_sfty_dcls | `rtl/m_i3c_tgt_cdc.sv:19`, `rtl/m_i3c_sfty_dcls.sv:2372` | crossings moved out of the target core; second copy of the core |
| REC-06, REC-11, SM-08A, SM-08B | m_i3c_sfty_tgt | `rtl/m_i3c_sfty_tgt.sv:1293` | independent decoder of the bus on the core clock |
| REC-07, SM-09 | m_i3c_sfty_mon, m_i3c_pad | `rtl/m_i3c_sfty_mon.sv:616`, `rtl/m_i3c_pad.sv:429` | compare of driven and seen levels, release of the lines |
| REC-08, SM-10, PD-002 | m_i3c_sfty_mon | `rtl/m_i3c_sfty_mon.sv:730` | five progress timers |
| REC-09, SM-11 | m_i3c_sfty_mon, m_i3c_ctrl_cmd | `rtl/m_i3c_sfty_mon.sv:895`, `rtl/m_i3c_ctrl_cmd.sv:642` | status, two-rail alarm, stop of new commands |
| REC-10 | m_i3c_tgt_sdr, m_i3c_tgt_hdr, m_i3c_ctrl_hdr | `rtl/m_i3c_tgt_sdr.sv:606`, `rtl/m_i3c_tgt_hdr.sv:423`, `rtl/m_i3c_ctrl_hdr.sv:440` | inversion of one received check bit |
| PD-001 | m_i3c_host, m_i3c_sfty_mon | `rtl/m_i3c_host.sv:830` | status bits `ovf` and `unf` in every build |

### 9.2 Change metrics

| Metric | Value |
|---|---|
| Baseline RTL code lines | 16709 |
| Added code lines | 6840 |
| Deleted code lines | 209 |
| Change percentage | 42.19 % |
| Changed files | `m_i3c_top.sv`, `m_i3c_host.sv`, `m_i3c_fifo.sv`, `m_i3c_ctrl_cmd.sv`, `m_i3c_ctrl_hdr.sv`, `m_i3c_tgt_core.sv`, `m_i3c_tgt_sdr.sv`, `m_i3c_tgt_hdr.sv`, `m_i3c_pad.sv`, `m_i3c_mem.sv` (comment only), `csr/` (generated), `filelist.f` |
| New modules | `m_i3c_tgt_cdc`, `m_i3c_sfty_ecc`, `m_i3c_sfty_dcls`, `m_i3c_sfty_tgt`, `m_i3c_sfty_mon` |

### 9.3 Checks

The logs are in the session work folder and are not part of the repository.

| Check | Command | Result | Log |
|---|---|---|---|
| Lint, diagnostics added by the change | `vlsit_ip_verify.py lint-diff` | PASS: 3 before, 3 after, 0 new. Default parameters | lintdiff |
| Lint of values 0, 1 and 2 | verilator `-Wall` | PASS: no error; the remaining warnings are in library cells, generated registers, and one unused signal each in m_i3c_pad and m_i3c_top that the baseline has too | lint |
| Design rules | `vlsit_rtl_check.py check` | PASS: 0 errors, 1 warning R-027 (simulation-only branch, as before) | rc |
| Parameter elaboration | `vlsit_param_elab_check.py` | PASS: 0 findings; no latch and no register without a load | elab01, elab2 |
| Equivalence of the target core split | yosys | PASS: all points proven; other changed modules in the form of the baseline | split |
| Logic depth, four recipes | yosys, ABC | Value 0: 15 gates or fewer. Value 2: 108 of 29089 register inputs at 16 gates, 10 at 17. **Above the limit of 16**; see 9.4 | dx |
| Fault-free and fault tests of m_i3c_sfty_tgt | block test bench | 20 fault-free runs without alarm; 18 of 18 forced faults found with value 2, 13 of 18 with value 1 | agent_chk |
| Trial of the existing tests T01 to T33, value 0 | regression, seed 1 | 31 of 33 pass; T12, T33 fail | r_a0 |
| Trial, value 1 | regression, seed 1 | 31 of 33 pass; T12, T33 fail | r_a1d |
| Trial, value 2 | regression, seed 1 | 31 of 33 pass; T12, T33 fail | r_a2d |
| Tests, baseline and modified | `vlsit_ip_verify.py matrix` | NOT RUN: the user decided that verification starts after the specification and RTL | none |
| Fault injection, TEST-023 to TEST-029 | none | NOT RUN: same reason | none |
| Static timing, CDC tool | none | NOT RUN: no tool | none |

Notes on the trial runs, which used one seed and only served to bring up the RTL:

- T12 and T33 fail with every value for one reason. The tests and their host model still expect version 1.0 and zero at the seven new register addresses. They have to follow block version 1.1.
- Some runs were stopped by the time limit of the regression script while the computer was overloaded. They were repeated with a longer limit, and the table shows the repeated result.
- The trial bench prints the first alarm of each kind. No alarm came from the lockstep, the register copy, the queue codes, the pad monitor or the progress timers.
- Queue overflow or underflow events (bit 10) appear in T03, T18, T19, T23, T24 and T28 with value 2.
- The target bus checker raised an alarm in T19 with value 2 and in T15 with values 1 and 2. In T19 the bench inverts a data bit that the target sends, so the alarm is correct; the frame is HDR-DDR, which the checker of value 1 does not cover. In T15 the bench stops the core clock of the target during a frame, which the checker cannot follow. The HDS now tells software to switch the checker off before it stops this clock (step SF03).

Test matrix: not run.

### 9.4 Remaining risks and completion

- **The safety mechanisms are built but not verified.** The trial runs show the function without faults. The coverage values of the FMEDA are assumptions until fault injection.
- **Logic depth.** With value 2, nine register inputs in m_i3c_ctrl_bit, m_i3c_ctrl_cmd and m_i3c_tgt_core and in the copies of m_i3c_ctrl_bit are at 17 gates in the best of four mapping recipes. m_i3c_ctrl_bit is unchanged and reaches 15 gates with value 0, so the mapping of the larger design is a likely cause. This is not proven. The value for m_i3c_sfty_mon after its additional register stage was not measured. Value 1 was not measured.
- **Low core clock.** The bus checker loses 20 to 55 messages of its HDR test at 200 to 240 MHz and 3 at 600 MHz.
- **Error injection.** The injection for the HDR target works in writes only and the one for the HDR controller in reads only.
- **Area.** The safety hardware adds 101 % (value 1) and 116 % (value 2) at the default queue sizes, estimated from the RTL text.
- **Deviation from the plan.** `m_i3c_mem.sv` was not in the list of files; only a comment changed. The settings compare waits 32 cycles, not 8 as first noted in the working contract. The value and the reason are in the design specification.
- **Completion.** Specification and RTL are complete. The change is not signed off: verification, synthesis and timing are open.

## 10. Plan version 2: second copy of the pad output flops

Status: solution A1 approved by the engineer on 2026-12-29. The RTL is changed and all checks of section 10.6 passed on 2026-12-30. The engineer chose this direction (option A) on 2026-12-29 and asked for the plan.

### 10.1 Requirement

A wrong value in an output flop of the controller stage of m_i3c_pad shall raise the alarm, also when it lasts one clock only.

**Reason.** Fault 604 of the fault injection campaign inverts `reg_val[1]`, the SDA value, for one core clock while SCL is high. SDA goes low for 3.0 ns. The target takes the falling edge as START and the rising edge as STOP and closes the message. The controller reports 7 bytes sent, the target reports 0 bytes received, and no mechanism reports an error:

- The pad monitor (SM-09) needs a difference of 4 cycles, because its synchronizers have a skew.
- The bus checker (SM-08A, SM-08B) sees the same START and STOP as the target.
- The lockstep (SM-06) compares the requests to the pad stage, not the flops behind them.

Whether a real pad passes a pulse of 3 ns is not known from the simulation.

| Fault | Location | Effect today | Expected with this change |
|---|---|---|---|
| 604 | `rtl/m_i3c_pad.sv:312`, `reg_val[1]`, one clock | target loses the message | alarm |
| 607 | `reg_was_ctrl`, one clock | pad output differs | alarm |
| 612 | `reg_pu[0]` stuck at 1 | pull-up output differs | alarm |
| 613 | `reg_pu_dly2[0]`, one clock | pull-up output differs | alarm |
| 693, 705, 762 | m_i3c_tgt_ccc, m_i3c_tgt_core | dangerous in the ASIL B set | no change; not part of this plan |

The fault runs confirm the four alarms at ASIL B and D (section 10.6).

### 10.2 Solutions

| Solution | Content | Added flops | Advantage | Disadvantage |
|---|---|---|---|---|
| A1 (recommended) | second copy of the stage inside m_i3c_sfty_dcls, two cycles behind, driven by the second copy of the engines | about 64 | a synthesis tool cannot merge the copies; a disturbance hits the copies in different states; the wires between engine and pad stage are covered too; existing status bit and test error | more flops |
| A2 | second set of flops inside m_i3c_pad with the same inputs, compared in the same cycle | about 23 | smallest change | synthesis may merge equal flops, and then the mechanism is gone without a message; needs a constraint at every integrator; one disturbance can hit both sets |

The estimate of 15 to 20 flops given with option A was for A2. The count of A1: 22 flops of the copied stage, 28 to delay the 14 compared bits, 14 to delay 7 quasi-static inputs. This is 0.2 % of the register inputs of the ASIL D build (29089).

### 10.3 Change

| File | Change |
|---|---|
| `rtl/m_i3c_pad.sv` | One new output, `o_sfty_tap[14:0]`: `reg_val`, `reg_oe`, `reg_pu`, `reg_hk`, `reg_drv_sel` (2 bits each), `reg_role_sel`, `reg_i2c`, `reg_flt_dis`, `reg_was_ctrl`, and `w_tgt_oe_core`. No other line changes |
| `rtl/m_i3c_sfty_dcls.sv` | Inputs for the tap and for the settings of the pad stage; second copy of the processes `p_ff_val`, `p_ff_oe`, `p_ff_role`, `p_ff_line`, `p_ff_static` and `p_ff_was_ctrl`; 14 more bits in the lockstep compare |
| `rtl/m_i3c_top.sv` | Connections only |

- **Clock.** All added flops use CLK-CORE. The tap comes from core flops and from the output of an existing synchronizer. The lockstep module still has no synchronizer.
- **Settings.** The copy takes the bus type, `flt_keep`, `hk_off` and the two I2C pull-up bits from the first copy with two cycles of delay. The settings of the second register copy may arrive at another time and would give false alarms. The register copy itself stays checked by SM-04B.
- **Compare.** `LPARA_LCK_W` goes from 282 to 296 bits, so a group has 19 bits instead of 18. The number of groups stays 16. The mapping of signals to `i3c_sfty_inj.grp` moves; the test error still inverts one group.
- **Reaction.** Status bit 3 (`lck`), alarm, stop and release as for the other lockstep errors. The change detects the fault. It does not save the message, so software repeats it.
- **Lasting difference.** A bit flip of `reg_was_ctrl` or `reg_role_sel` can keep the copies apart. DEC-049 applies: hardware reset.
- **`PARA_ASIL_TARGET` = 0.** No added flop. The tap output is not used.

Not changed: registers, ports of m_i3c_top, software sequence, number of modules, timing of the pads.

**Differences between this plan and the RTL.**

| Point | Plan | RTL | Reason |
|---|---|---|---|
| Output of m_i3c_pad | one port `o_sfty_tap[14:0]` | two ports, `o_tap_drv[7:0]` and `o_tap_set[6:0]`, same 15 bits | port alignment rule FIL-05 without a change of the other port lines |
| Verification files | not named | `verification/tb/i3c_x_chk.sv`, check X3: a reset counts from the second clock edge | the build with cell delays reported a false failure when the asynchronous reset began at a clock edge |
| Verification files | not named | `verification/scripts/negative.py`, planted fault 137 | the old fault changed one of two redundant copies and had no visible effect; the new one removes the load of the locked settings |

### 10.4 What stays open after the change

- The multiplexers and gates between these flops and the pins. A fault of 4 cycles or more is found by SM-09, a shorter one is not.
- The SDA drive of the target role. Its flops use SCL and have no second copy.
- Faults 693, 705 and 762.

### 10.5 Documents

HDS sections 18.2 (SM-06), 18.5 and 18.9, module specifications M11 and M14, a new decision DEC-051, `dv_spec.md`, and both safety models with regenerated outputs. The coverage of u_pad in the FMEDA changes only to a value that the fault runs support.

### 10.6 Checks

| Check | Expected | Result, 2026-12-30 |
|---|---|---|
| Faults 604, 607, 612 and 613 at ASIL B and D | no alarm before the change, alarm after it | as expected at ASIL B and D, status bit 3 |
| New fault list: every bit of the pad output stage, one clock, stuck at 0 and stuck at 1 | every fault with an effect is reported | ASIL B: 142 faults, 91 detected, 51 without effect, 0 dangerous |
| T01 to T41 with seeds 1 to 3 at `PARA_ASIL_TARGET` 0, 1 and 2 | pass, no false alarm; T40 and T41 at 0 only | T01 to T39: 351 of 351 runs pass; T40 and T41: 6 of 6. Correction of 2027-01-01: seeds 2 and 3 of these runs repeat seed 1; the runs with real seeds are in verification/logs/regression_seeds.txt |
| T36 | test error of each of the 16 groups is reported | pass. The test of the 16 groups is T38, not T36 |
| Both fault campaigns, same faults as before | new coverage figures | ASIL B: 420 faults, 3 dangerous, 97.4 % (before: 7 dangerous, 93.8 %). ASIL D: 435 faults, 0 dangerous, 100.0 % (95 % interval 98 to 100 %) |
| Rule check, lint against the present RTL, parameter elaboration | no new finding | none |
| Logic depth | no register input deeper than today | largest depth 17 at ASIL D before and after |

### 10.7 Budget and approval

| Item | Value |
|---|---|
| RTL files | 3, no new module |
| Added RTL code lines | about 130 (estimate) |
| Registers and top-level ports | none |

Approved by the engineer on 2026-12-29 with solution A1.
