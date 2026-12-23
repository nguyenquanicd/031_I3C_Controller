# FSM: Controller role

Initial state: `ENUM_ST_ROLE_OFF`

Reset entry: `i_rst_n_core` active-low.

![FSM: Controller role](<i3c_fsm_role.svg>)

Sources: [i3c_fsm_role.drawio](<i3c_fsm_role.drawio>) | [i3c_fsm_role.json](<i3c_fsm_role.json>) | [i3c_fsm_role_layout_report.txt](<i3c_fsm_role_layout_report.txt>)

## Global next-state overrides

- `G1`: `ANY STATE -> ENUM_ST_ROLE_OFF`; guard: `!w_role_en && !w_frame_busy`
  Software disable takes effect only between frames.

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | start as active | `w_role_en && !w_start_stby` |
| Transition | start as standby | `w_role_en && w_start_stby` |
| Transition | role given | `w_handoff_ack && w_stop_sent` |
| Transition | overlap over | `w_tmr_zero` |
| Transition | START seen | `w_start_seen` |
| Transition | no START | `w_tmr_zero && w_bus_free` |
| Transition | SCL low seen | `w_scl_low` |
| Transition | new one silent | `w_tmr_zero` |
| Transition | role accepted | `w_accept_ok && w_stop_seen` |
| Transition | lock time over | `w_tmr_zero` |
| Global control | G1: ANY STATE -> ENUM_ST_ROLE_OFF | `!w_role_en && !w_frame_busy` |
