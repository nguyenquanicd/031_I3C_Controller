# I3C Controller

## Contents / Mục lục

- [1. Overview / Tổng quan](#1-overview--tổng-quan)
- [2. Features / Tính năng](#2-features--tính-năng)
- [3. Parameters / Tham số](#3-parameters--tham-số)
- [4. Block diagram / Sơ đồ khối](#4-block-diagram--sơ-đồ-khối)
- [5. Directory structure / Cấu trúc thư mục](#5-directory-structure--cấu-trúc-thư-mục)
- [6. Verification status / Trạng thái kiểm tra](#6-verification-status--trạng-thái-kiểm-tra)
- [7. Documents / Tài liệu](#7-documents--tài-liệu)
- [8. Author and revision / Tác giả và phiên bản](#8-author-and-revision--tác-giả-và-phiên-bản)

## 1. Overview / Tổng quan

**EN:** Controller and target for the MIPI I3C bus with an APB4 register interface. It runs single data rate (SDR) and high data rate (HDR) transfers, assigns dynamic addresses, takes interrupts over the two bus wires and works with older I2C devices on the same bus. It follows I3C Basic v1.0, v1.1.1 or v1.2, chosen by parameter and by software. The controller role uses the register and queue model of the MIPI I3C host controller interface (HCI) v1.2. Safety mechanisms for ASIL B or ASIL D can be built in.

Status: the specification is version 0.6, still a draft. The RTL is complete for the three values of `PARA_ASIL_TARGET`, and all 36 recorded bugs are closed. Simulation passes; toggle coverage is below its target (section 6.4). The timing constraints have not been run through a timing tool, there is no synthesis with a target library, and the safety figures use assumed failure rates. They are estimates, not a certification.

**VI:** Controller và target cho bus MIPI I3C với giao diện thanh ghi APB4. IP truyền dữ liệu ở chế độ SDR và HDR, gán địa chỉ động, nhận ngắt qua chính hai dây bus và chạy chung với thiết bị I2C cũ. IP theo I3C Basic v1.0, v1.1.1 hoặc v1.2, chọn bằng tham số và phần mềm. Vai trò controller dùng mô hình thanh ghi và hàng đợi của MIPI I3C HCI v1.2. Có thể dựng kèm cơ chế an toàn cho ASIL B hoặc ASIL D.

Trạng thái: đặc tả ở phiên bản 0.6, còn là bản nháp. RTL đã hoàn thành cho cả ba giá trị của `PARA_ASIL_TARGET`, và cả 36 bug đã ghi nhận đều đã đóng. Mô phỏng đạt; toggle coverage còn dưới mục tiêu (mục 6.4). Ràng buộc timing chưa chạy qua công cụ timing, chưa tổng hợp với thư viện đích, và số liệu an toàn dùng tỷ lệ hỏng giả định. Đó là ước tính, không phải chứng nhận.

## 2. Features / Tính năng

| Group / Nhóm | Feature / Tính năng | Status / Trạng thái |
|---|---|---|
| Controller | I3C SDR transfers, common command codes (CCC), dynamic address assignment, in-band interrupts (IBI) | Implemented |
| Controller | I2C at 100 kHz, 400 kHz and 1 MHz, 7-bit and 10-bit addresses, clock stretching, several controllers | Implemented |
| Controller | HCI queues with DMA request and acknowledge | Implemented |
| Target | I3C target with IBI, Hot-Join, target reset and I2C static address; SCL is its only clock during a transfer | Implemented |
| Target | Up to 4 virtual target addresses and up to 4 group addresses for each | Implemented |
| Both roles | Handoff of the controller role | Implemented |
| Both roles | HDR-DDR with parity and CRC-5 | Implemented |
| Both roles | HDR-BT on one lane with CRC-16 or CRC-32 | Implemented |
| Both roles | I3C Basic version chosen by parameter and by register | Implemented |
| Pads | One pad control scheme for I2C and I3C: open drain, push-pull, pull-up and spike filter control | Implemented |
| Safety | Error correction of the queues, lockstep engines, APB codes, bus checker, pad monitor, watchdog, error injection by software and a two-rail alarm | Implemented |

## 3. Parameters / Tham số

Top module / Module top: `m_i3c_top`

| Parameter / Tham số | Default / Mặc định | Valid values / Giá trị hợp lệ | Description / Mô tả |
|---|---|---|---|
| `PARA_MAX_VER` | `32'd2` | 0 = v1.0, 1 = v1.1.1, 2 = v1.2 | highest I3C Basic version of the build. |
| `PARA_EN_CTRL` | `32'd1` | 0 or 1 | 1 builds the controller role. |
| `PARA_EN_TGT` | `32'd1` | 0 or 1 | 1 builds the target role. |
| `PARA_EN_HANDOFF` | `32'd1` | 0 or 1 | 1 builds the controller role handoff; needs both roles. |
| `PARA_EN_HOT_JOIN` | `32'd1` | 0 or 1 | 1 builds the Hot-Join request of the target. |
| `PARA_EN_HDR_DDR` | `32'd1` | 0 or 1 | 1 builds HDR-DDR in every enabled role. |
| `PARA_EN_HDR_BT` | `32'd1` | 0 or 1 | 1 builds HDR-BT in every enabled role. |
| `PARA_GRP_NUM` | `32'd2` | 0 to 4 (address) | number of group addresses of each target. |
| `PARA_VTGT_NUM` | `32'd2` | 1 to 4 (address) | number of target addresses (virtual targets). |
| `PARA_DEV_NUM` | `32'd16` | 4, 8, 16 or 32 (entry) | number of entries of the device tables. |
| `PARA_CMD_DEPTH` | `32'd16` | 4 to 128, power of two (entry) | depth of the command queue. |
| `PARA_RESP_DEPTH` | `32'd16` | 4 to 128, power of two (entry) | depth of the response queue. |
| `PARA_IBI_DEPTH` | `32'd16` | 4 to 128, power of two (32-bit word) | depth of the in-band interrupt queue. |
| `PARA_TX_DEPTH` | `32'd64` | 8 to 256, power of two (32-bit word) | depth of the controller transmit queue. |
| `PARA_RX_DEPTH` | `32'd64` | 8 to 256, power of two (32-bit word) | depth of the controller receive queue. |
| `PARA_TGT_TX_DEPTH` | `32'd64` | 8 to 256, power of two (32-bit word) | depth of the target transmit queue. |
| `PARA_TGT_RX_DEPTH` | `32'd64` | 8 to 256, power of two (32-bit word) | depth of the target receive queue. |
| `PARA_MEM_TYPE` | `32'd0` | 0 or 1 | storage type of the data queues, 0 = flops, 1 = SRAM macro. |
| `PARA_ASIL_TARGET` | `32'd0` | 0 to 2 | safety mechanisms, 0 = none, 1 = set for ASIL B, 2 = set for ASIL D. |

## 4. Block diagram / Sơ đồ khối

![I3C Controller block diagram](spec/VLSIT_I3C_CONTROLLER_HDS/figures/i3c_block_diagram.svg)

**EN:** `m_i3c_host` holds the registers and queues. The controller role runs commands (`m_i3c_ctrl_cmd`), makes the bits on the bus (`m_i3c_ctrl_bit`) and the HDR frames (`m_i3c_ctrl_hdr`). The target role works on SCL (`m_i3c_tgt_sdr`, `m_i3c_tgt_ccc`, `m_i3c_tgt_hdr`), and `m_i3c_tgt_core` connects it to the core clock. `m_i3c_pad` drives the pins for both roles. The `m_i3c_sfty_*` modules exist only with `PARA_ASIL_TARGET` above 0.

**VI:** `m_i3c_host` chứa thanh ghi và hàng đợi. Vai trò controller chạy lệnh (`m_i3c_ctrl_cmd`), tạo từng bit trên bus (`m_i3c_ctrl_bit`) và các khung HDR (`m_i3c_ctrl_hdr`). Vai trò target chạy bằng SCL (`m_i3c_tgt_sdr`, `m_i3c_tgt_ccc`, `m_i3c_tgt_hdr`), và `m_i3c_tgt_core` nối nó với clock lõi. `m_i3c_pad` lái chân cho cả hai vai trò. Các module `m_i3c_sfty_*` chỉ có khi `PARA_ASIL_TARGET` lớn hơn 0.

## 5. Directory structure / Cấu trúc thư mục

```text
031_I3C_Controller/
├── archive/       # Superseded material / Tài liệu đã thay thế
├── cdc/           # CDC runs and reviews / Chạy và review CDC
├── lint/          # Lint runs and reviews / Chạy và review lint
├── rdc/           # RDC runs and reviews / Chạy và review RDC
├── research/      # Feature and reference study / Nghiên cứu tính năng và tham khảo
├── review/        # Reviews / Các bản review
├── rtl/           # Synthesizable RTL / RTL tổng hợp được
├── safety/        # Safety models, FMEDA and safety manuals / Mô hình an toàn, FMEDA và sổ tay an toàn
├── sdc/           # Timing constraints / Ràng buộc timing
├── spec/          # Design specification / Đặc tả thiết kế
├── syn/           # Synthesis / Tổng hợp
├── verification/  # Testbench, tests and coverage / Testbench, test và coverage
└── README.md
```

## 6. Verification status / Trạng thái kiểm tra

### 6.1 Verification tools / Công cụ kiểm tra

| Tool / Công cụ | Version / Phiên bản | Used for / Dùng cho |
|---|---|---|
| Verilator | 5.055 | Simulation, coverage, lint |
| g++ (MSYS2 UCRT64) | 16.2.0 | Compiles the simulation |
| Yosys with ABC | 0.72+51 | Elaboration, logic depth, proofs of the coverage exclusions |

### 6.2 Environment and test specification / Môi trường và đặc tả kiểm tra

**EN:** The testbench connects two instances of the IP with pad models, an I2C device and self-written, independent models of an I3C controller, an I3C target and the host side. Checkers on the bus, APB and safety interfaces run in every test. T40 and T41 connect the RTL of other vendors. Run the commands in `verification/` with Verilator, g++ and Python 3; the folder `000_Common` of the parent repository must be beside this one, or `VLSIT_COMMON` must name it.

**VI:** Testbench nối hai instance của IP với mô hình pad, một thiết bị I2C và các mô hình độc lập tự viết của I3C controller, I3C target và phía host. Checker trên bus, APB và giao diện an toàn chạy trong mọi test. T40 và T41 nối với RTL của hãng khác. Chạy các lệnh dưới đây trong `verification/` với Verilator, g++ và Python 3; thư mục `000_Common` của repo cha phải nằm cạnh repo này, hoặc khai báo bằng `VLSIT_COMMON`.

Regression, for example with the ASIL D mechanisms / Regression, ví dụ với cơ chế ASIL D:

```bash
bash scripts/build.sh build_d +define+ASIL=2
python scripts/regress.py build_d out_d --tests 1-39,42-45 --seeds 1,2,3
```

T40 and T41 with the cores of NXP and CHIPS Alliance / T40 và T41 với lõi của NXP và CHIPS Alliance:

```bash
bash scripts/ext_models.sh ../../i3c_ext
export NXP_DIR=<path printed by the script>
export CA_F=<path printed by the script>
bash scripts/build.sh build_ext +define+ASIL=0
python scripts/regress.py build_ext out_ext --tests 40-41 --seeds 1,2,3
```

**EN:** `ext_models.sh` downloads the cores at fixed commits into a new folder outside this repository. Read the license in each folder first. The last command ends with exit code 1, because two tests alone do not reach all coverage points; look at the line `failed runs: 0`.

**VI:** `ext_models.sh` tải các lõi ở commit cố định vào một thư mục mới nằm ngoài repo này. Hãy đọc giấy phép trong từng thư mục trước. Lệnh cuối trả về mã thoát 1, vì chỉ hai test thì không chạm hết các điểm coverage; hãy xem dòng `failed runs: 0`.

Test specification / Đặc tả kiểm tra: [dv_spec.md](verification/dv_spec.md)

### 6.3 Test suite summary / Tóm tắt test suite

| Test group / Nhóm test | Purpose / Mục đích | Tests / Số test | Pass | Fail | Evidence / Bằng chứng |
|---|---|---|---|---|---|
| T01 to T39 | All functions and safety mechanisms, seeds 1 to 3, `PARA_ASIL_TARGET` 0, 1 and 2, RTL of commit 5180a00 | 351 runs | 351 | 0 | [regression_safety.txt](verification/logs/regression_safety.txt), 2026-12-30 |
| T01 to T39, T42 to T45 | Current RTL with the fix of BUG-036: old tests with seed 1, new tests with seeds 1 to 3, the same three values | 153 runs | 153 | 0 | [regression_bug036.txt](verification/logs/regression_bug036.txt), 2026-12-30 |
| T40, T41 | RTL of NXP and CHIPS Alliance as peers, seeds 1 to 3 | 6 runs | 6 | 0 | [regression_bug036.txt](verification/logs/regression_bug036.txt), 2026-12-31 |
| Planted faults | Each test must find a fault placed in the RTL | 56 faults | 56 | 0 | [negative.md](verification/logs/negative.md), 2026-12-30 |

### 6.4 Coverage results / Kết quả coverage

| Metric / Chỉ số | Result / Kết quả | Target / Mục tiêu | Report and date / Báo cáo và ngày |
|---|---|---|---|
| Line, after exclusions | 98.1 % | 98 % | [coverage_report.md](verification/coverage_report.md), 2026-12-30 |
| Toggle, after exclusions | 69.9 % (not reached) | 98 % | [coverage_report.md](verification/coverage_report.md), 2026-12-30 |
| Functional points | 78 of 78 | 98 % | [coverage_report.md](verification/coverage_report.md), 2026-12-30 |
| Assertions exercised | 99 of 99 | 100 % | [coverage_report.md](verification/coverage_report.md), 2026-12-30 |

**EN:** The coverage was measured with T01 to T39 on the RTL of commit 5180a00, before the fix of BUG-036.

**VI:** Coverage được đo với T01 đến T39 trên RTL của commit 5180a00, trước bản sửa BUG-036.

## 7. Documents / Tài liệu

| Document / Tài liệu | Content / Nội dung |
|---|---|
| [VLSIT_I3C_CONTROLLER_HDS.md](spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_HDS.md) | Design specification, with 16 module specifications in `modules/` |
| [VLSIT_I3C_CONTROLLER_CSR.xlsx](spec/VLSIT_I3C_CONTROLLER_HDS/VLSIT_I3C_CONTROLLER_CSR.xlsx) | Register workbook |
| [dv_spec.md](verification/dv_spec.md) | Verification specification |
| [bug_report.md](verification/bug_report.md) | Bugs with cause, fix and decision |
| [coverage_report.md](verification/coverage_report.md) | Coverage results and exclusions |
| [review_ledger.md](verification/review_ledger.md) | Review state of each test |
| [rtl_ip_report.md](rtl_ip_report.md) | Change report of the safety mechanisms |
| [asil_b/vlsit_i3c_safety_manual.md](safety/asil_b/vlsit_i3c_safety_manual.md) | Safety manual for ASIL B |
| [asil_d/vlsit_i3c_safety_manual.md](safety/asil_d/vlsit_i3c_safety_manual.md) | Safety manual for ASIL D |
| [asil_b/vlsit_i3c_fmeda.xlsx](safety/asil_b/vlsit_i3c_fmeda.xlsx) | FMEDA for ASIL B, assumed failure rates |
| [asil_d/vlsit_i3c_fmeda.xlsx](safety/asil_d/vlsit_i3c_fmeda.xlsx) | FMEDA for ASIL D, assumed failure rates |
| [vlsit_i3c.sdc](sdc/vlsit_i3c.sdc) | Timing constraints |
| [vlsit_research_report_v2.md](research/vlsit_research_report_v2.md) | Feature and reference study |
| [LICENSE](LICENSE) | Apache License 2.0 |

## 8. Author and revision / Tác giả và phiên bản

**Author / Tác giả:** VLSI Technology

| Revision / Phiên bản | Date / Ngày | Description / Nội dung |
|---|---|---|
| Commit 47be377 | 2026-12-30 | BUG-036 fixed, tests T42 to T45 |
| Commit 5180a00 | 2026-12-30 | Second copy of the pad output flops, FMEDA correction, fault injection results |
| Commit a3c61a4, block version 1.1 | 2026-12-28 | Safety mechanisms for ASIL B and ASIL D |
| Commit 88b800a, block version 1.0 | 2026-12-24 | First RTL, testbench and as-built specification |