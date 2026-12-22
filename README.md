# 031_I3C_Controller — MIPI I3C Controller IP

## IP overview and status

MIPI I3C (Improved Inter-Integrated Circuit) controller IP: SDR transfers, dynamic address assignment, Common Command Codes (CCC), In-Band Interrupts (IBI), hot-join and backward compatibility with legacy I²C targets on the same bus. Detailed scope will be fixed by the feature study.

**Status:** Initial structure. No research, specification or RTL yet.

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

**Trạng thái:** Cấu trúc ban đầu. Chưa có nghiên cứu, đặc tả hay RTL.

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
