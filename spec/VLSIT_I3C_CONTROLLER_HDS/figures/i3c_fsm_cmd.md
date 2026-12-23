# FSM: Command engine

Initial state: `ENUM_ST_CMD_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Command engine](<i3c_fsm_cmd.svg>)

Sources: [i3c_fsm_cmd.drawio](<i3c_fsm_cmd.drawio>) | [i3c_fsm_cmd.json](<i3c_fsm_cmd.json>) | [i3c_fsm_cmd_layout_report.txt](<i3c_fsm_cmd_layout_report.txt>)

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | command ready | `w_cmd_run && !w_cmd_empty && w_role_active && !w_tgt_req` |
| Transition | target request | `w_tgt_req && w_role_active` |
| Transition | legal command | `w_cmd_legal` |
| Transition | not supported | `!w_cmd_legal` |
| Transition | data ready | `w_start_level_ok && !w_abort` |
| Transition | abort | `w_abort` |
| Transition | transfer ended | `w_seq_done && !w_hdr_lost` |
| Transition | header lost | `w_seq_done && w_hdr_lost` |
| Transition | repeat command | `w_srv_done && reg_cmd_hold` |
| Transition | request served | `w_srv_done && !reg_cmd_hold` |
| Transition | no error | `!w_resp_full && reg_resp_err == 4'h0` |
| Transition | error | `!w_resp_full && reg_resp_err != 4'h0` |
| Transition | resume | `w_resume` |
