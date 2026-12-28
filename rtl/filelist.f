// filelist.f - RTL files in compile order (leaf modules first, top last).
// Top module: m_i3c_top
// Paths are relative to the folder of this file; run tools from that folder.
// Shared library of the repository (000_Common): synchronizer, RAM and tie wrappers, and the cells
../../000_Common/rtl_cells/VLSIT_CELL_AND2.sv
../../000_Common/rtl_cells/VLSIT_CELL_BUF.sv
../../000_Common/rtl_cells/VLSIT_CELL_CKMUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_MUX2.sv
../../000_Common/rtl_cells/VLSIT_CELL_NAND3.sv
../../000_Common/rtl_cells/VLSIT_CELL_XOR2.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_RN.sv
../../000_Common/rtl_cells/VLSIT_CELL_SYNC_2FF_SN.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEH.sv
../../000_Common/rtl_cells/VLSIT_CELL_TIEL.sv
../../000_Common/rtl_lib/m_vlsit_tie.sv
../../000_Common/rtl_lib/m_vlsit_afifo_cell_sync.sv
../../000_Common/rtl_lib/m_vlsit_sfifo_ram_macro.sv
// Design
m_i3c_ctrl_bit.sv
m_i3c_ctrl_cmd.sv
m_i3c_ctrl_hdr.sv
m_i3c_mem.sv
m_i3c_sfty_ecc.sv
m_i3c_fifo.sv
m_i3c_host.sv
m_i3c_pad.sv
m_i3c_tgt_ccc.sv
m_i3c_tgt_cdc.sv
m_i3c_tgt_core.sv
m_i3c_tgt_hdr.sv
m_i3c_tgt_sdr.sv
csr/m_vlsit_csr_sync.sv
csr/m_vlsit_csr_i3c.sv
m_i3c_sfty_dcls.sv
m_i3c_sfty_tgt.sv
m_i3c_sfty_mon.sv
m_i3c_top.sv
