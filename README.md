# 031_I3C_Controller — MIPI I3C Controller IP

## IP overview and status

MIPI I3C (Improved Inter-Integrated Circuit) controller IP: SDR transfers, dynamic address assignment, Common Command Codes (CCC), In-Band Interrupts (IBI), hot-join and backward compatibility with legacy I²C targets on the same bus. Detailed scope will be fixed by the feature study.

**Status:** Research stage. Feature study (`full` profile) v2 in `research/vlsit_research_report_v2.md`, status `INCOMPLETE` (product families 10/10, open RTL repositories 6/5, peer-reviewed papers 1/10). No specification or RTL yet.

## Directory layout

| Directory | Content |
|---|---|
| `research/` | Feature, architecture, licence and patent study |
| `spec/` | Design specification (HDS), CSR workbook, diagrams |
| `rtl/` | Synthesizable SystemVerilog RTL |
| `verification/` | Testbench, testcases, regression and coverage |
| `lint/`, `cdc/`, `rdc/` | Lint, CDC and RDC runs and reviews |
| `sdc/`, `syn/` | Timing constraints and synthesis |
| `review/` | Specification and implementation reviews |
| `archive/` | Superseded material |

## Tổng quan IP và trạng thái

IP controller MIPI I3C: truyền SDR, gán địa chỉ động, Common Command Codes (CCC), ngắt trong băng (IBI), hot-join và tương thích ngược với target I²C cũ trên cùng bus. Phạm vi chi tiết sẽ được chốt sau nghiên cứu tính năng.

**Trạng thái:** Giai đoạn nghiên cứu. Báo cáo tính năng (profile `full`) v2 ở `research/vlsit_research_report_v2.md`, trạng thái `INCOMPLETE` (10/10 họ sản phẩm, 6/5 repo RTL mở, 1/10 paper peer-review). Chưa có đặc tả hay RTL.

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `research/` | Nghiên cứu tính năng, kiến trúc, bản quyền và sáng chế |
| `spec/` | Đặc tả thiết kế (HDS), workbook CSR, sơ đồ |
| `rtl/` | RTL SystemVerilog tổng hợp được |
| `verification/` | Testbench, testcase, regression và coverage |
| `lint/`, `cdc/`, `rdc/` | Chạy và review lint, CDC, RDC |
| `sdc/`, `syn/` | Ràng buộc timing và tổng hợp |
| `review/` | Review đặc tả và review hiện thực |
| `archive/` | Tài liệu đã thay thế |
