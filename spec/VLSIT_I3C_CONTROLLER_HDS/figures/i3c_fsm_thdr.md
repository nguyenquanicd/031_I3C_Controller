# FSM: Target HDR engine

Initial state: `ENUM_ST_THDR_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Target HDR engine](<i3c_fsm_thdr.svg>)

Sources: [i3c_fsm_thdr.drawio](<i3c_fsm_thdr.drawio>) | [i3c_fsm_thdr.json](<i3c_fsm_thdr.json>) | [i3c_fsm_thdr_layout_report.txt](<i3c_fsm_thdr_layout_report.txt>)

## Global next-state overrides

- `G1`: `ANY STATE -> ENUM_ST_THDR_IDLE`; guard: `w_exit_seen`
  The exit pattern ends every state.

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | HDR entered | `w_hdr_mode_on` |
| Transition | own header | `w_word_last && w_addr_match && !w_par_err && w_can_answer` |
| Transition | other or error | `w_word_last && !(w_addr_match && !w_par_err && w_can_answer)` |
| Transition | write | `!reg_rnw` |
| Transition | read | `reg_rnw` |
| Transition | checksum next | `w_word_last && w_crc_next` |
| Transition | parity error | `w_word_last && w_par_err` |
| Transition | last word | `w_word_last && (w_last_word \|\| w_ctrl_abort)` |
| Transition | checksum done | `w_word_last` |
| Transition | restart pattern | `w_restart_seen` |
| Global control | G1: ANY STATE -> ENUM_ST_THDR_IDLE | `w_exit_seen` |
