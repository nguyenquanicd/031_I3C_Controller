# FSM: Bit engine

Initial state: `ENUM_ST_BIT_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Bit engine](<i3c_fsm_bit.svg>)

Sources: [i3c_fsm_bit.drawio](<i3c_fsm_bit.drawio>) | [i3c_fsm_bit.json](<i3c_fsm_bit.json>) | [i3c_fsm_bit_layout_report.txt](<i3c_fsm_bit_layout_report.txt>)

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | START request | `w_req_start && w_bus_free` |
| Transition | hold time over | `w_tmr_zero && !reg_patt_rst` |
| Transition | STOP after reset pattern | `reg_patt_rst && w_req_stop` |
| Transition | low time over | `w_tmr_zero && !w_stall && !w_req_patt` |
| Transition | pattern request | `w_req_patt` |
| Transition | pattern sent | `w_edge_last && w_tmr_zero` |
| Transition | next bit | `w_tmr_zero && w_req_bit` |
| Transition | repeated START | `w_tmr_zero && w_req_start` |
| Transition | STOP request | `w_tmr_zero && w_req_stop` |
| Transition | arbitration lost | `w_arb_lost` |
| Transition | STOP sent | `w_tmr_zero` |
| Transition | free time over | `w_tmr_zero && w_scl_high && w_sda_high` |
