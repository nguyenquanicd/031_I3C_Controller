# FSM: Target SDR engine

Initial state: `ENUM_ST_TSDR_WAIT`

Reset entry: `i_rst_n_core` active-low.

![FSM: Target SDR engine](<i3c_fsm_tsdr.svg>)

Sources: [i3c_fsm_tsdr.drawio](<i3c_fsm_tsdr.drawio>) | [i3c_fsm_tsdr.json](<i3c_fsm_tsdr.json>) | [i3c_fsm_tsdr_layout_report.txt](<i3c_fsm_tsdr_layout_report.txt>)

## Global next-state overrides

- `G1`: `ANY STATE -> ENUM_ST_TSDR_ADDR`; guard: `w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`
  A START has priority over every other exit.
- `G2`: `ANY STATE -> ENUM_ST_TSDR_WAIT`; guard: `w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR`
  STOP and START are both seen on the next SCL falling edge; START wins.

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | START | `w_start_seen` |
| Transition | address match | `w_bit_last && w_addr_match && w_can_answer` |
| Transition | no match | `w_bit_last && !(w_addr_match && w_can_answer)` |
| Transition | write | `!reg_rnw` |
| Transition | read | `reg_rnw` |
| Transition | HDR entered | `w_byte_last && w_is_enthdr` |
| Transition | parity error | `w_byte_last && w_par_err` |
| Transition | read ended | `w_byte_last && (w_last_byte \|\| w_ctrl_abort)` |
| Transition | exit pattern | `w_exit_seen` |
| Global control | G1: ANY STATE -> ENUM_ST_TSDR_ADDR | `w_start_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR` |
| Global control | G2: ANY STATE -> ENUM_ST_TSDR_WAIT | `w_stop_seen && reg_fsm_tsdr_current_state != ENUM_ST_TSDR_HDR` |
