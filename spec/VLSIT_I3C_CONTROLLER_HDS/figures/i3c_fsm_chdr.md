# FSM: Controller HDR engine

Initial state: `ENUM_ST_CHDR_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Controller HDR engine](<i3c_fsm_chdr.svg>)

Sources: [i3c_fsm_chdr.drawio](<i3c_fsm_chdr.drawio>) | [i3c_fsm_chdr.json](<i3c_fsm_chdr.json>) | [i3c_fsm_chdr_layout_report.txt](<i3c_fsm_chdr_layout_report.txt>)

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | HDR entered | `w_hdr_start` |
| Transition | header sent | `w_word_done` |
| Transition | accepted | `w_bit_done && w_accept && w_has_data` |
| Transition | refused or empty | `w_bit_done && (!w_accept \|\| !w_has_data)` |
| Transition | data ended | `w_word_done && (w_last_word \|\| w_early_end \|\| w_abort)` |
| Transition | next transfer | `w_word_done && w_keep_hdr && !w_abort` |
| Transition | last transfer | `w_word_done && (!w_keep_hdr \|\| w_abort)` |
| Transition | restart sent | `w_patt_done` |
| Transition | exit sent | `w_patt_done` |
