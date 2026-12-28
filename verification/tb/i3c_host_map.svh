// Generated from the CSR workbook by scripts/gen_host_map.py; do not edit
typedef struct packed {logic hit; logic [31:0] rw, zero, cst, rst;} map_t;
function automatic map_t host_map(input logic [15:0] a);
  case (a)
    16'h0000: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h00010001};   // i3c_version
    16'h0004: return {1'b1, 32'h00000000, 32'hFFF8801C, 32'h00077FE3, 32'h000227E2};   // i3c_cap
    16'h0008: return {1'b1, 32'h00003033, 32'hFFFFCCCC, 32'h00000000, 32'h00000202};   // i3c_config
    16'h000C: return {1'b1, 32'h0000007B, 32'hFFFFFF84, 32'h00000000, 32'h00000000};   // i3c_pad_ctrl
    16'h0010: return {1'b1, 32'h00000000, 32'hFFFFFF80, 32'h00000000, 32'h00000003};   // i3c_pad_sts
    16'h0014: return {1'b1, 32'h00000003, 32'hFFFFFFFC, 32'h00000000, 32'h00000000};   // i3c_dma_ctrl
    16'h0020: return {1'b1, 32'h00000000, 32'hFFFFFFE0, 32'h00000000, 32'h00000000};   // i3c_irq_raw
    16'h0024: return {1'b1, 32'h0000001F, 32'hFFFFFFE0, 32'h00000000, 32'h00000000};   // i3c_irq_en
    16'h0028: return {1'b1, 32'h0000001F, 32'hFFFFFFE0, 32'h00000000, 32'h00000000};   // i3c_irq_inj
    16'h002C: return {1'b1, 32'h00000000, 32'hFFFFFFE0, 32'h00000000, 32'h00000000};   // i3c_irq_sts
    16'h0040: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h00180078};   // i3c_tm_od
    16'h0044: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h00180018};   // i3c_tm_pp
    16'h0048: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h004C0033};   // i3c_tm_sdr12
    16'h004C: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h0114007E};   // i3c_tm_sdr34
    16'h0050: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h02580384};   // i3c_tm_fm
    16'h0054: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h00F00168};   // i3c_tm_fmp
    16'h0058: return {1'b1, 32'h0FFF0FFF, 32'hF000F000, 32'h00000000, 32'h0AF00C80};   // i3c_tm_sm
    16'h005C: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h00000D18};   // i3c_tm_start
    16'h0060: return {1'b1, 32'h0FFFFFFF, 32'hF0000000, 32'h00000000, 32'h00B40008};   // i3c_tm_data
    16'h0064: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h0258012C};   // i3c_tm_free
    16'h0068: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h000000C8};   // i3c_tm_idle
    16'h006C: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h000061A8};   // i3c_tm_str
    16'h0070: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h02580078};   // i3c_tm_hand
    16'h0074: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h00000064};   // i3c_tm_test
    16'h0078: return {1'b1, 32'h000003FF, 32'hFFFFFC00, 32'h00000000, 32'h00000258};   // i3c_tm_tick
    16'h007C: return {1'b1, 32'h00003FFF, 32'hFFFFC000, 32'h00000000, 32'h00000064};   // i3c_tm_stall
    16'h0080: return {1'b1, 32'hF07F077C, 32'h0F80F883, 32'h00000000, 32'h00000000};   // i3c_bt_ctrl
    16'h0084: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_bt_cmd
    16'h0088: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h00000000};   // i3c_bt_len
    16'h008C: return {1'b1, 32'h00000000, 32'h00FE0000, 32'h00000000, 32'h00000000};   // i3c_bt_sts
    16'h0090: return {1'b1, 32'h00000000, 32'hFFFF00FC, 32'h00000000, 32'h00000000};   // i3c_sfty_cap
    16'h0094: return {1'b1, 32'h00000000, 32'hFFF000FE, 32'h00000000, 32'h00030D00};   // i3c_sfty_ctrl
    16'h0098: return {1'b1, 32'h00000000, 32'hFFFFFE00, 32'h00000000, 32'h00000000};   // i3c_sfty_en
    16'h009C: return {1'b1, 32'h00000000, 32'hFFFFF800, 32'h00000000, 32'h00000000};   // i3c_sfty_sts
    16'h00A0: return {1'b1, 32'h00001F0F, 32'hFFFFE0F0, 32'h00000000, 32'h00000000};   // i3c_sfty_inj
    16'h00A4: return {1'b1, 32'h00000000, 32'hFFFFFFF8, 32'h00000000, 32'h00000000};   // i3c_sfty_inj_sts
    16'h00A8: return {1'b1, 32'h00000000, 32'hFFFFFF00, 32'h00000000, 32'h00000000};   // i3c_sfty_cnt
    16'h1000: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h00000120};   // i3c_hci_ver
    16'h1004: return {1'b1, 32'h20001181, 32'h1FFFEE2E, 32'h00000050, 32'h00000040};   // i3c_hc_ctrl
    16'h1008: return {1'b1, 32'h00000000, 32'h7F80FFFF, 32'h00000000, 32'h00000000};   // i3c_hc_addr
    16'h100C: return {1'b1, 32'h00000000, 32'hFFFFFB9F, 32'h00000420, 32'h00000460};   // i3c_hc_cap
    16'h1010: return {1'b1, 32'h00000000, 32'hFFFFFFC0, 32'h00000000, 32'h00000000};   // i3c_hc_rst
    16'h1014: return {1'b1, 32'h00000000, 32'hFFFFFFFB, 32'h00000000, 32'h00000000};   // i3c_hc_state
    16'h1020: return {1'b1, 32'h00000000, 32'hFFFFC3FF, 32'h00000000, 32'h00000000};   // i3c_hci_sts
    16'h1024: return {1'b1, 32'h00003C00, 32'hFFFFC3FF, 32'h00000000, 32'h00000000};   // i3c_hci_sts_en
    16'h1028: return {1'b1, 32'h00003C00, 32'hFFFFC3FF, 32'h00000000, 32'h00000000};   // i3c_hci_sig_en
    16'h102C: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_hci_frc
    16'h1030: return {1'b1, 32'h00000000, 32'h0FF80000, 32'hF007FFFF, 32'h00010400};   // i3c_dat_ofs
    16'h1034: return {1'b1, 32'h00000000, 32'h0F000000, 32'hF007FFFF, 32'h00010500};   // i3c_dct_ofs
    16'h1038: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h0000FFFF, 32'h00000000};   // i3c_ring_ofs
    16'h103C: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h0000FFFF, 32'h00000100};   // i3c_pio_ofs
    16'h1040: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h0000FFFF, 32'h00000800};   // i3c_ext_ofs
    16'h104C: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h0000FFFF, 32'h000000B1};   // i3c_ctl_cmds
    16'h1058: return {1'b1, 32'h0000000B, 32'hFFFFFFF4, 32'h00000000, 32'h00000000};   // i3c_ibi_ntf
    16'h1100: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_cmd_port
    16'h1104: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_resp_port
    16'h1108: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_data_port
    16'h110C: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_ibi_port
    16'h1110: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h01010101};   // i3c_que_thr
    16'h1114: return {1'b1, 32'h07070707, 32'hF8F8F8F8, 32'h00000000, 32'h01010101};   // i3c_buf_thr
    16'h1118: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h05051010};   // i3c_que_size
    16'h111C: return {1'b1, 32'h00000000, 32'hFEFFFF00, 32'h010000FF, 32'h00000000};   // i3c_alt_size
    16'h1120: return {1'b1, 32'h00000000, 32'hFFFFFDC0, 32'h00000000, 32'h00000000};   // i3c_pio_sts
    16'h1124: return {1'b1, 32'h0000023F, 32'hFFFFFDC0, 32'h00000000, 32'h00000000};   // i3c_pio_sts_en
    16'h1128: return {1'b1, 32'h0000023F, 32'hFFFFFDC0, 32'h00000000, 32'h00000000};   // i3c_pio_sig_en
    16'h112C: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_pio_frc
    16'h1130: return {1'b1, 32'h00000007, 32'hFFFFFFF8, 32'h00000000, 32'h00000001};   // i3c_pio_ctrl
    16'h1400, 16'h1408, 16'h1410, 16'h1418, 16'h1420, 16'h1428, 16'h1430, 16'h1438, 16'h1440, 16'h1448, 16'h1450, 16'h1458, 16'h1460, 16'h1468, 16'h1470, 16'h1478: return {1'b1, 32'hE0FF707F, 32'h1F008F80, 32'h00000000, 32'h00000000};   // i3c_dat
    16'h1500, 16'h1510, 16'h1520, 16'h1530, 16'h1540, 16'h1550, 16'h1560, 16'h1570, 16'h1580, 16'h1590, 16'h15A0, 16'h15B0, 16'h15C0, 16'h15D0, 16'h15E0, 16'h15F0: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_dct_ph
    16'h1504, 16'h1514, 16'h1524, 16'h1534, 16'h1544, 16'h1554, 16'h1564, 16'h1574, 16'h1584, 16'h1594, 16'h15A4, 16'h15B4, 16'h15C4, 16'h15D4, 16'h15E4, 16'h15F4: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h00000000, 32'h00000000};   // i3c_dct_pl
    16'h1508, 16'h1518, 16'h1528, 16'h1538, 16'h1548, 16'h1558, 16'h1568, 16'h1578, 16'h1588, 16'h1598, 16'h15A8, 16'h15B8, 16'h15C8, 16'h15D8, 16'h15E8, 16'h15F8: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h00000000, 32'h00000000};   // i3c_dct_ch
    16'h150C, 16'h151C, 16'h152C, 16'h153C, 16'h154C, 16'h155C, 16'h156C, 16'h157C, 16'h158C, 16'h159C, 16'h15AC, 16'h15BC, 16'h15CC, 16'h15DC, 16'h15EC, 16'h15FC: return {1'b1, 32'h00000000, 32'hFFFFFF00, 32'h00000000, 32'h00000000};   // i3c_dct_da
    16'h1800: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h000040C0};   // i3c_t_ext
    16'h1804: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h00080505};   // i3c_t_cap
    16'h1808: return {1'b1, 32'h0000037F, 32'hFFFCFC80, 32'h00000000, 32'h00000000};   // i3c_t_ctrl
    16'h180C: return {1'b1, 32'h00000000, 32'hFFFF0C04, 32'h00000000, 32'h00000038};   // i3c_t_sts
    16'h1810: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h01000100};   // i3c_t_max
    16'h1814: return {1'b1, 32'hFFFFFF77, 32'h00000088, 32'h00000000, 32'h00000000};   // i3c_t_speed
    16'h1818: return {1'b1, 32'h0000FFCF, 32'hFFFF0030, 32'h00000000, 32'h00000000};   // i3c_t_gsts
    16'h181C: return {1'b1, 32'h00FFFF00, 32'h7F0000FF, 32'h00000000, 32'h00000000};   // i3c_t_rst
    16'h1820, 16'h1824: return {1'b1, 32'h000001FF, 32'hFF00FE00, 32'h00000000, 32'h00000000};   // i3c_t_addr
    16'h1830, 16'h1834: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h00002600};   // i3c_t_char
    16'h1840, 16'h1844: return {1'b1, 32'h0000FFFF, 32'hFFFF0000, 32'h00000000, 32'h00000000};   // i3c_t_pidh
    16'h1850, 16'h1854: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_t_pidl
    16'h1860: return {1'b1, 32'hFF070310, 32'h00F8FCEF, 32'h00000000, 32'h00000000};   // i3c_t_req
    16'h1864: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_t_req_dat
    16'h1868: return {1'b1, 32'h00000000, 32'hFFFFFF8E, 32'h00000000, 32'h00000000};   // i3c_t_req_sts
    16'h1870: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_t_tx_msg
    16'h1874: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_t_tx_port
    16'h1878: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_t_rx_port
    16'h187C: return {1'b1, 32'h00000000, 32'h008F0000, 32'h00000000, 32'h00000000};   // i3c_t_msg
    16'h1880: return {1'b1, 32'h00000000, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_t_cmd
    16'h1884: return {1'b1, 32'h00000707, 32'hFFFFF8F8, 32'h00000000, 32'h00000101};   // i3c_t_thr
    16'h1888: return {1'b1, 32'h00000000, 32'hFFF00000, 32'h00000000, 32'h00004000};   // i3c_t_lvl
    16'h1890: return {1'b1, 32'h00000000, 32'hFFFFC000, 32'h00000000, 32'h00000000};   // i3c_t_irq_raw
    16'h1894: return {1'b1, 32'h00003FFF, 32'hFFFFC000, 32'h00000000, 32'h00000000};   // i3c_t_irq_en
    16'h1898: return {1'b1, 32'h00003FFF, 32'hFFFFC000, 32'h00000000, 32'h00000000};   // i3c_t_irq_inj
    16'h189C: return {1'b1, 32'h00000000, 32'hFFFFC000, 32'h00000000, 32'h00000000};   // i3c_t_irq_sts
    16'h18C0, 16'h18C4, 16'h18C8, 16'h18CC: return {1'b1, 32'h00000000, 32'hFFFFFF00, 32'h00000000, 32'h00000000};   // i3c_t_grp
    16'h1900: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h00000401};   // i3c_id_ext
    16'h1904: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h00000000};   // i3c_id_vendor
    16'h1908: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h00010001};   // i3c_id_ver
    16'h190C: return {1'b1, 32'h00000000, 32'h00000000, 32'hFFFFFFFF, 32'h0000001F};   // i3c_id_type
    16'h1910: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h00000202};   // i3c_mode_ext
    16'h1914: return {1'b1, 32'h00000000, 32'hFFFFFFCF, 32'h00000030, 32'h00000030};   // i3c_mode_cap
    16'h1918: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h0000050C};   // i3c_dbg_ext
    16'h191C: return {1'b1, 32'h00000000, 32'hE0000000, 32'h00000000, 32'h00000010};   // i3c_dbg_que
    16'h1920: return {1'b1, 32'h00000000, 32'hFFFF0000, 32'h00000000, 32'h00000040};   // i3c_dbg_buf
    16'h1924: return {1'b1, 32'h00000000, 32'hF0C0C0FC, 32'h00000000, 32'h00000003};   // i3c_dbg_state
    16'h1928: return {1'b1, 32'h00000000, 32'hFFFFFF00, 32'h00000000, 32'h00000000};   // i3c_dbg_err
    16'h192C: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h00000E12};   // i3c_sc_ext
    16'h1930: return {1'b1, 32'hC010F008, 32'h3FEF0FE0, 32'h00000000, 32'h0000100C};   // i3c_sc_ctrl
    16'h1934: return {1'b1, 32'h0000807F, 32'h7F807F80, 32'h00000000, 32'h00000000};   // i3c_sc_addr
    16'h1938: return {1'b1, 32'h00000000, 32'hFFFF0FDF, 32'h0000F020, 32'h0000F020};   // i3c_sc_cap
    16'h1940: return {1'b1, 32'h00000000, 32'hFFFFFE1B, 32'h00000000, 32'h00000000};   // i3c_sc_sts
    16'h1944: return {1'b1, 32'h1FFFFFFE, 32'h00000001, 32'hE0000000, 32'h60000000};   // i3c_sc_char
    16'h1948: return {1'b1, 32'hFFFFFFFF, 32'h00000000, 32'h00000000, 32'h00000000};   // i3c_sc_pid
    16'h194C: return {1'b1, 32'h00000000, 32'hFFF083F0, 32'h00000000, 32'h00000000};   // i3c_sc_int
    16'h1954: return {1'b1, 32'h000F7C0F, 32'hFFF083F0, 32'h00000000, 32'h000C0000};   // i3c_sc_int_en
    16'h1958: return {1'b1, 32'h00000000, 32'hFFFFFFFF, 32'h00000000, 32'h00000000};   // i3c_sc_frc
    16'h195C: return {1'b1, 32'h00000F07, 32'hFFFFF0F8, 32'h00000000, 32'h00000000};   // i3c_sc_gcap
    16'h1960: return {1'b1, 32'h80FFFF00, 32'h7F000000, 32'h00000000, 32'h80000000};   // i3c_sc_rsta
    16'h1964: return {1'b1, 32'h00000000, 32'hFF000000, 32'h00FFFFFF, 32'h00000100};   // i3c_end_ext
    default: return '0;
  endcase
endfunction
