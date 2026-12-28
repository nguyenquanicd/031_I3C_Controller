# 031_I3C_Controller — MIPI I3C Controller IP

## IP overview and status

MIPI I3C (Improved Inter-Integrated Circuit) controller and target IP: SDR and HDR transfers, dynamic address assignment, Common Command Codes (CCC), In-Band Interrupts (IBI), Hot-Join, controller handoff and backward compatibility with legacy I²C targets on the same bus. Safety mechanisms for ASIL B or ASIL D can be built in with the parameter `PARA_ASIL_TARGET`.

**Status (2026-12-28):**

- Specification: `spec/VLSIT_I3C_CONTROLLER_HDS/`, version 0.6 (draft; the safety parts have not been reviewed), 16 module specifications and the CSR workbook.
- RTL: complete for `PARA_ASIL_TARGET` = 0, 1 and 2. Lint and rule check were run.
- Verification: the regression in `verification/` covers the RTL before the safety mechanisms (commit d2fee53). **The safety mechanisms have not been verified yet**; fault injection and the tests TEST-023 to TEST-029 are open.
- Safety: `safety/asil_b` and `safety/asil_d` hold the FMEDA, computed from the RTL with assumed failure rates. The results are estimates, not a certification.
- Change report of the safety mechanisms: `rtl_ip_report.md`.
- The timing constraints in `sdc/` have not been run through a timing tool.

`PARA_ASIL_TARGET` = 0 is the default and keeps the function of version 1.0. The version register reads 1.1 and seven registers were added at 0x90 to 0xA8.

## Directory layout

| Directory | Content |
|---|---|
| `research/` | Feature, architecture, licence and patent study |
| `spec/` | Design specification (HDS), CSR workbook, diagrams |
| `rtl/` | Synthesizable SystemVerilog RTL |
| `verification/` | Testbench, testcases, regression and coverage |
| `lint/`, `cdc/`, `rdc/` | Lint, CDC and RDC runs and reviews |
| `sdc/`, `syn/` | Timing constraints and synthesis |
| `safety/` | Safety models, FMEDA workbooks, safety specifications and diagrams |
| `review/` | Specification and implementation reviews |
| `archive/` | Superseded material |

## Tổng quan IP và trạng thái

IP controller và target MIPI I3C: truyền SDR và HDR, gán địa chỉ động, Common Command Codes (CCC), ngắt trong băng (IBI), Hot-Join, chuyển quyền controller và tương thích ngược với target I²C cũ trên cùng bus. Có thể dựng kèm các cơ chế an toàn cho ASIL B hoặc ASIL D bằng tham số `PARA_ASIL_TARGET`.

**Trạng thái (2026-12-28):**

- Đặc tả: `spec/VLSIT_I3C_CONTROLLER_HDS/`, phiên bản 0.6 (bản nháp; phần an toàn chưa được review), 16 đặc tả module và workbook CSR.
- RTL: hoàn thành cho `PARA_ASIL_TARGET` = 0, 1 và 2. Đã chạy lint và kiểm tra luật thiết kế.
- Kiểm chứng: regression trong `verification/` chạy trên RTL trước khi có cơ chế an toàn (commit d2fee53). **Các cơ chế an toàn chưa được kiểm chứng**; còn tiêm lỗi và các test TEST-023 đến TEST-029.
- An toàn: `safety/asil_b` và `safety/asil_d` chứa FMEDA tính từ RTL với tỷ lệ hỏng giả định. Kết quả là ước tính, không phải chứng nhận.
- Báo cáo thay đổi của các cơ chế an toàn: `rtl_ip_report.md`.
- Ràng buộc timing trong `sdc/` chưa chạy qua công cụ timing nào.

`PARA_ASIL_TARGET` = 0 là mặc định và giữ chức năng của phiên bản 1.0. Thanh ghi phiên bản đọc ra 1.1 và có thêm bảy thanh ghi ở 0x90 đến 0xA8.

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `research/` | Nghiên cứu tính năng, kiến trúc, bản quyền và sáng chế |
| `spec/` | Đặc tả thiết kế (HDS), workbook CSR, sơ đồ |
| `rtl/` | RTL SystemVerilog tổng hợp được |
| `verification/` | Testbench, testcase, regression và coverage |
| `lint/`, `cdc/`, `rdc/` | Chạy và review lint, CDC, RDC |
| `sdc/`, `syn/` | Ràng buộc timing và tổng hợp |
| `safety/` | Mô hình an toàn, workbook FMEDA, đặc tả an toàn và sơ đồ |
| `review/` | Review đặc tả và review hiện thực |
| `archive/` | Tài liệu đã thay thế |
