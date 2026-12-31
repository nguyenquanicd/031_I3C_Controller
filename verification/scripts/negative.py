"""negative.py <rtl folder> <new work folder> [--seed N]: controlled negative run of every testcase.

Copies the RTL, puts one plausible fault for each test behind the bench variable `mut`, builds once and runs each
test twice: fault 0 (baseline, must pass) and its own fault (must fail). Prints one line per test and writes
negative.md (table for the review ledger). Exit code 0 only if every baseline passes and every fault is detected.
A run that reaches the time limit without a failed check proves nothing and is reported as TIME-OUT.
--rerun N,M repeats only these faults with the build that is already in the work folder and takes the other results from its logs.
"""
import argparse, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

# An expression between two @ is replaced inside its context, so the context makes the place unique.
# test, or 100 + test for a second fault: (file, original expression, faulty expression, fault in words, check expected to detect it)
FAULTS = {
    1: ('m_i3c_ctrl_cmd.sv', "~(^w_tx_byte)", "(^w_tx_byte)", 'even parity in place of odd parity of write data', 'write frame, target message'),
    2: ('m_i3c_tgt_ccc.sv', "reg_mwl_vld ? reg_mwl : i_cfg_mwl", "i_cfg_mwl", 'SETMWL accepted but not stored', 'register t_max'),
    3: ('m_i3c_tgt_sdr.sv', "(w_req_type == ENUM_REQ_IBI) & i_req_mdb_en", "1'b0", 'interrupt without its mandatory byte', 'IBI frame or IBI queue'),
    4: ('m_i3c_tgt_ccc.sv', "i_cfg_daa_ent & i_daa_ok", "1'b0", 'device does not take part in ENTDAA', 'assignment after the Hot-Join'),
    5: ('m_i3c_ctrl_bit.sv', "~w_i2c | (reg_fsm_bit_current_state != ENUM_ST_BIT_HIGH) | i_scl_sync", "1'b1", 'SCL high time counted while SCL is stretched', 'I2C high time or stretched transfer'),
    6: ('m_i3c_ctrl_hdr.sv', "w_bt ? (i_hdr_crc32 ? LPARA_CRC32_INIT : LPARA_CRC16_INIT) : LPARA_CRC5_INIT", "w_bt ? (i_hdr_crc32 ? LPARA_CRC32_INIT : LPARA_CRC16_INIT) : 32'h0", 'wrong start value of CRC-5', 'HDR-DDR transfer result'),
    7: ('m_i3c_ctrl_hdr.sv', "{1'b0, w_rx_byte[7:4], 1'b0} + 6'h2", "{1'b0, w_rx_byte[7:4], 1'b0} + 6'h1", 'last HDR-BT block one byte short', 'HDR-BT read data'),
    8: ('m_i3c_tgt_sdr.sv', "(|w_hit_grp) & ~w_new_own & ~w_new_sta", "1'b0", 'group address never matches', 'group write'),
    9: ('m_i3c_ctrl_bit.sv', "~w_role_ctrl | reg_taken", "~w_role_ctrl", 'new controller drops the role without bus_en', 'B is the active controller'),
    10: ('m_i3c_ctrl_cmd.sv', "w_cfg_abort | (reg_bt & i_bt_cmd[63])", "1'b0", 'software abort has no effect on the frame', 'abort 0x8'),
    11: ('m_i3c_tgt_ccc.sv', "w_in_dir ? reg_defb[3:0] : i_ccc_byte[3:0]", "4'h1", 'every RSTACT arms the peripheral reset', 'whole target reset only, no reset event'),
    12: ('m_i3c_host.sv', "9'h1 << ({1'b0, code} + 4'h1)", "9'h1 << ({1'b0, code} + 4'h2)", 'threshold twice too high', 'DMA request'),
    13: ('m_i3c_pad.sv', "(i_cfg_bus_type != LPARA_BUS_I2C[1:0]) & ~i_cfg_flt_keep", "1'b0", 'spike filter never switched off', 'filter off after the first header'),
    14: ('m_i3c_ctrl_cmd.sv', "(reg_fsm_cmd_current_state == ENUM_ST_CMD_RESP) & reg_rnw", "1'b0", 'last, partly filled word of a read is not stored', 'read data of random length'),
    15: ('m_i3c_tgt_core.sv', "(reg_rx_rptr ^ {1'b0, reg_rx_rptr[2:1]}) != i_rx_wsync", "(reg_rx_rptr[1:0] ^ {1'b0, reg_rx_rptr[1]}) != {^i_rx_wsync[2:1], i_rx_wsync[0]}", 'full crossing FIFO looks empty', 'no lost byte with a stopped core clock'),
    16: ('m_i3c_ctrl_bit.sv', "(reg_fsm_role_current_state == ENUM_ST_ROLE_TEST)\n                 & (w_fsm_role_nxt_state == ENUM_ST_ROLE_ACTIVE)", "1'b0", 'silent new controller is not reported', 'ho_ce3'),
    17: ('m_i3c_tgt_sdr.sv', "(|w_hit_sa) & i_cfg_i2c_en & ~w_in_hdr", "1'b0", 'static address never answered in I2C use', 'static address acknowledged'),
    18: ('m_i3c_ctrl_cmd.sv', "(i_ver_eff == 2'd0) & ~reg_bt", "1'b0", 'version 1.0 setting does not refuse new commands', 'HDR-DDR refused in version 1.0'),
    19: ('m_i3c_ctrl_hdr.sv', "reg_word_done & w_rnw & ~reg_crc_ok", "1'b0", 'checksum error of a read is ignored', 'DDR read, wrong checksum bit'),
    20: ('m_i3c_ctrl_bit.sv', "w_low_sel  = @i_cfg_sm_low@;", "i_cfg_fm_low", 'Standard-mode uses the SCL low time of Fast-mode', 'Sm low time and period'),
    21: ('m_i3c_ctrl_cmd.sv', "w_go_cmd ? @reg_len@ : (w_eat", "{4'h0, reg_len[11:0]}", 'length counter with 12 bits', '4096 byte write'),
    22: ('m_i3c_tgt_sdr.sv', "w_oe_now & ~w_rise_oe & w_val_now", "1'b0", 'enable does not wait for a value that is still 1', 'assertion I3C24'),
    23: ('m_i3c_tgt_hdr.sv', "{reg_err_par, LPARA_MARK_LAST[1:0], reg_q[7:0]}", "{1'b0, LPARA_MARK_END[1:0], w_sts}", 'second byte of the last good DDR word dropped', 'entry and data after a framing error'),
    24: ('m_i3c_ctrl_cmd.sv', "({1'b0, reg_seg_cnt} + 7'd1) >= {1'b0, reg_seg_max}", "1'b1", 'one status word for each data word', 'length of the segments'),
    25: ('m_i3c_ctrl_cmd.sv', "LPARA_DAA_ADDR[6:3]: w_data = @{1'b0, reg_sft[7]}@;", "{1'b0, ~reg_sft[7]}", 'inverted address in ENTDAA', 'address seen by the target model'),
    28: ('m_i3c_tgt_ccc.sv', "(reg_daa_sh[0] == ~(^reg_daa_sh[7:1]))", "1'b1", 'parity of the assigned address is not checked', 'wrong parity refused'),
    29: ('m_i3c_tgt_hdr.sv', "(w_bt & w_rx_byte[1])", "1'b0", 'CRC-32 selection of the header ignored', 'HDR-BT with CRC-32 against the controller model'),
    30: ('m_i3c_tgt_sdr.sv', "reg_req_run & w_req_lost", "1'b0", 'lost arbitration is not noticed', 'two requests at once'),
    31: ('m_i3c_tgt_ccc.sv', "~(^w_own_da)", "(^w_own_da)", 'wrong parity in the GETACCCR answer', 'answer seen by the controller model'),
    26: ('m_i3c_ctrl_cmd.sv', "{1'b1, ~reg_acc}", "{~reg_acc, ~reg_acc}", 'acknowledge of a request released only after the hold time (BUG-025)', 'no contention on SDA'),
    27: ('m_i3c_ctrl_bit.sv', "reg_patt_rst <= @(reg_data == LPARA_PATT_RST[1:0])@;", "1'b0", 'SCL pulse between the repeated START and the STOP of the reset pattern (BUG-026)', 'reset seen by both models'),
    32: ('m_i3c_tgt_sdr.sv', "(reg_flt_dis | (@w_in_ack@ & reg_is_ccc & reg_hit_7e))", "w_in_wr", 'filter bypassed one bit after the first acknowledge (BUG-027)', 'ENTDAA in the first frame'),
    33: ('m_i3c_host.sv', "(|(i_cfg_hci_sts & i_cfg_hci_sig_en))", "1'b0", 'an HCI status bit does not reach the interrupt output', 'assertion H9 and the causes of register 1020'),
    133: ('m_i3c_tgt_ccc.sv', "w_pid     = @i_cfg_pid[w_sel_vt]@;", "i_cfg_pid[0]", 'every target address answers GETPID with the identity of address 0', 'GETPID of address 1'),
    233: ('m_i3c_host.sv', "(reg_dma_req | w_dma_flag)", "w_dma_flag", 'a DMA request falls with the queue level, before its acknowledge', 'assertion H15'),
    111: ('m_i3c_ctrl_bit.sv', "reg_data == LPARA_PATT_RST[1:0]", "1'b0", 'the same fault as T27', 'SCL falls once'),
    107: ('m_i3c_tgt_sdr.sv', "(w_oe_now & ~w_rise_oe) ? ~reg_one_fall : reg_one_rise", "reg_one_rise", 'first-bit mark survives the release of SDA', 'assertion X8'),
    110: ('m_i3c_ctrl_bit.sv', "(reg_mode == ENUM_MODE_RX) & reg_data[1] & w_sda_smp & ~reg_patt_high", "(reg_mode == ENUM_MODE_RX) & (&reg_data) & w_sda_smp & ~reg_patt_high", 'recovery pulse does not make a START', 'START in the high phase that reads the 1'),
    224: ('m_i3c_ctrl_cmd.sv', "i_soft_rst | i_ibi_clr", "i_soft_rst", 'queue reset keeps the count of the open segment', 'length after a queue reset'),
    324: ('m_i3c_ctrl_cmd.sv', "(w_in_nin & reg_new & w_prep) ? ~w_rx_free : reg_byte_lost", "w_ibi_busy", 'lost byte judged when the bit ends', 'bytes after a time-out'),
    124: ('m_i3c_ctrl_cmd.sv', "i_cfg_i2c_dev | (i_cfg_bus_type != LPARA_BUS_I3C[1:0])", "1'b1", 'I2C transfer accepted without i2c_dev', 'refusal 0xA'),
    34: ('m_i3c_host.sv', "{|w_que_unf, |w_que_ovf}", "{|w_que_unf, 1'b0}", 'queue overflow is not recorded', 'status after one word more'),
    35: ('m_i3c_sfty_mon.sv', "{LPARA_CODE_W{w_apb_setup & i_apb_pwrite}} & w_dat_syn", "'0", 'the code of the write data is not checked', 'write data or code, each bit'),
    135: ('m_i3c_sfty_dcls.sv', "reg_err_csr <= @|reg_hold_end@", "1'b0", 'a difference of the register copy is ignored', 'difference of one bit in the register copy'),
    36: ('m_i3c_fifo.sv', ".i_data ({@reg_rd_idx@, w_mem_word[PARA_WIDTH-1:0]})", "{reg_rd_idx[LPARA_AW:1], 1'b0}", 'bit 0 of the index is not part of the check', 'queue code of every word'),
    37: ('m_i3c_sfty_mon.sv', "assign w_line_seen = {@w_sda@, w_scl}", "w_pin[4]", 'the pad monitor does not look at SDA', 'SDA stuck'),
    137: ('m_i3c_sfty_mon.sv', "assign o_we_lock = @reg_lock_a | reg_lock_b@", "1'b0", 'the locked settings are not loaded back into the registers', 'enables after a write'),
    38: ('m_i3c_sfty_mon.sv', "(i_cfg_inj_key == LPARA_KEY[7:0])", "1'b1", 'a request is accepted with any key', 'wrong key is refused'),
    39: ('m_i3c_sfty_tgt.sv', "assign w_par_ok = @w_bus ^ reg_sh_par@", "~(w_bus ^ reg_sh_par)", 'the bus checker uses the wrong parity', 'no error event without its cause'),
    42: ('m_i3c_host.sv', "i_daa_valid & (i_cfg_tbl_idx == @gen_dct[4:0]@)", "{gen_dct[4], 1'b0, gen_dct[2:0]}", 'rows 8 to 15 of the result table are written to rows 0 to 7', 'all rows of both tables'),
    43: ('m_i3c_tgt_ccc.sv', "w_act_mrl ? @{reg_hi, i_ccc_byte}@", "{1'b0, reg_hi[6:0], i_ccc_byte}", 'the top bit of a read limit from the bus is lost', 'limits by direct codes'),
    45: ('m_i3c_tgt_core.sv', "o_tgt_clr = @reg_scl_clr@", "reg_tgt_clr", 'the clear of the SCL side does not wait for an SCL edge (BUG-036)', 'old state after a disable on a quiet bus'),
    145: ('m_i3c_pad.sv', "w_tgt_flt_pad = i_tgt_flt_dis & @~(i_tgt_en & i_tgt_clr)@", "1'b1", 'an old filter bypass is still active after the switch-on (BUG-036)', 'spike filter on before the first header'),
    44: ('m_i3c_ctrl_hdr.sv', "i_hdr_keep & ~w_err_any & ~i_hdr_abort", "1'b0", 'exit pattern in place of the restart pattern', 'one exit for each chain'),
}
# Tests with the cores of other vendors: only when CA_F and NXP_DIR are set, see build.sh. Run them alone (--faults 40,41): the expressions are those of the faults 1 and 3.
if os.environ.get('CA_F') and os.environ.get('NXP_DIR'):
    FAULTS[40] = FAULTS[1][:4] + ('data and status seen by the NXP target',)
    FAULTS[41] = FAULTS[3][:4] + ('interrupt payload seen by the CHIPS Alliance controller',)
# The build uses the library cells with a delay, and this test runs with one slow cell (order of value and enable)
EXTRA = {22: ['+SLOW_CELL=u_dont_touch_val']}


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('rtl'); ap.add_argument('work'); ap.add_argument('--seed', default='1'); ap.add_argument('--jobs', type=int, default=6)
    ap.add_argument('--timeout', type=int, default=2700); ap.add_argument('--rerun', default='')
    ap.add_argument('--asil', default='0', help='PARA_ASIL_TARGET of the build: 0 for the tests 1 to 34, 2 for the tests 35 to 39'); ap.add_argument('--faults', default='', help='only these faults')
    a = ap.parse_args()
    if a.faults: [FAULTS.pop(n) for n in list(FAULTS) if str(n) not in a.faults.split(',')]
    here = Path(__file__).resolve().parent; work = Path(a.work); again = [int(x) for x in a.rerun.split(',') if x]
    if not again: work.mkdir(parents=True); shutil.copytree(a.rtl, work / 'rtl')
    for n, (f, old, new, _, _) in ({} if again else FAULTS).items():
        p = work / 'rtl' / f; t = p.read_text(encoding='utf-8').replace('\r\n', '\n')
        pre, _, rest = old.partition('@'); mid, _, post = rest.partition('@')
        if not rest: pre, mid, post = '', old, ''
        old = pre + mid + post
        if t.count(old) != 1:
            print('fault %d: expression found %d times in %s' % (n, t.count(old), f)); return 2
        p.write_text(t.replace(old, pre + "((tb_i3c_top.mut == %d) ? (%s) : (%s))" % (n, new, mid) + post), encoding='utf-8', newline='\n')
    env = dict(os.environ, RTL_DIR=str((work / 'rtl').resolve()).replace('\\', '/'), CELLS_DIR=str(here.parent / 'tb' / 'cells_dly').replace('\\', '/'))
    bash = shutil.which('bash')
    if not again: subprocess.run([bash, str(here / 'build.sh').replace('\\', '/'), str((work / 'build').resolve()).replace('\\', '/'), '+define+ASIL=' + a.asil], env=env)
    exe = (work / 'build' / 'sim.exe').resolve()
    if not exe.is_file():
        print('build failed'); return 2
    env['PATH'] = os.environ.get('GXX_BIN', r'C:\msys64\ucrt64\bin') + os.pathsep + env['PATH']

    def run(n, mut):
        log = work / ('t%02d_%s.log' % (n, 'fault' if mut else 'base'))
        if again and n not in again: return log.read_text(encoding='utf-8')
        try:
            o = subprocess.run([str(exe), '+TEST=%d' % (n % 100), '+SEED=' + a.seed, '+AFIFO_MSYNC_SEED=' + a.seed, '+RSTSYNC_MSYNC_SEED=' + a.seed, '+verilator+seed+' + a.seed, '+MUT=%d' % mut, *EXTRA.get(n, [])], env=env, capture_output=True, text=True, timeout=a.timeout).stdout
        except subprocess.TimeoutExpired as e:
            o = (e.stdout if isinstance(e.stdout, str) else (e.stdout or b'').decode(errors='replace')) + '\nRESULT FAIL time-out'
        log.write_text(o, encoding='utf-8')
        return o
    with ThreadPoolExecutor(a.jobs) as ex:
        # The faults of one test share its baseline run
        first = {n: min(k for k in FAULTS if k % 100 == n % 100) for n in FAULTS}
        jobs = {(n, m): ex.submit(run, n, m) for n in FAULTS for m in ((0, n) if first[n] == n else (n,))}
    rows, bad = [], 0
    for n, (f, _, _, words, exp) in FAULTS.items():
        name = '%02d' % (n % 100) + ('', 'b', 'c', 'd', 'e', 'f')[n // 100]
        base, flt = jobs[first[n], 0].result(), jobs[n, n].result()
        ok0 = 'RESULT PASS' in base; found = re.search(r'^(?:FAIL|  ASSERT) .*$', flt, re.M); late = 'RESULT FAIL time-out' in flt; det = 'RESULT PASS' not in flt and (bool(found) or not late)
        word = 'DETECTED' if det else 'TIME-OUT' if late else 'SURVIVED'; b = 'PASS' if ok0 else 'TIME-OUT' if 'RESULT FAIL time-out' in base else 'FAIL'
        msg = re.search(r'^(?:FAIL|  ASSERT) .*$', flt, re.M); msg = msg.group(0).strip()[:110] if msg else '-'
        bad += not (ok0 and det)
        print('T%s baseline %s, fault %s: %s | %s' % (name, b, word, words, msg))
        rows.append('| T%s | `%s` | %s | %s | %s | %s | `%s` |' % (name, f, words, exp, b, word, msg.replace('|', '/')))
    (work / 'negative.md').write_text('| Test | File | Fault | Check expected to detect it | Baseline | Fault run | First message of the fault run |\n|---|---|---|---|---|---|---|\n' + '\n'.join(rows) + '\n', encoding='utf-8')
    print('RESULT: %d of %d faults qualified' % (len(FAULTS) - bad, len(FAULTS)))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main())
