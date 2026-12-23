# FSM: Target CCC engine

Initial state: `ENUM_ST_TCCC_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Target CCC engine](<i3c_fsm_tccc.svg>)

Sources: [i3c_fsm_tccc.drawio](<i3c_fsm_tccc.drawio>) | [i3c_fsm_tccc.json](<i3c_fsm_tccc.json>) | [i3c_fsm_tccc_layout_report.txt](<i3c_fsm_tccc_layout_report.txt>)

## Global next-state overrides

- `G1`: `ANY STATE -> ENUM_ST_TCCC_IDLE`; guard: `(w_stop_seen || w_hdr_7e_end) && !w_hdr_mode_on`
  A STOP, or a 7'h7E header after a direct command, ends the command.

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | broadcast write | `w_hdr_7e && !reg_rnw` |
| Transition | defining byte | `w_byte_last && w_need_defb` |
| Transition | broadcast data | `w_byte_last && w_is_bcast && w_has_param && !w_need_defb` |
| Transition | direct code | `w_byte_last && w_is_direct && !w_need_defb` |
| Transition | ENTDAA | `w_byte_last && w_is_entdaa && !w_da_valid` |
| Transition | no data | `w_byte_last && w_no_param` |
| Transition | broadcast | `w_byte_last && w_is_bcast` |
| Transition | direct | `w_byte_last && w_is_direct` |
| Transition | own read | `w_own_addr && reg_rnw` |
| Transition | own write | `w_own_addr && !reg_rnw` |
| Transition | reply sent | `w_byte_last && w_last_byte` |
| Transition | data ended | `w_frame_new` |
| Transition | address taken | `w_byte_last && w_da_par_ok` |
| Global control | G1: ANY STATE -> ENUM_ST_TCCC_IDLE | `(w_stop_seen \|\| w_hdr_7e_end) && !w_hdr_mode_on` |
