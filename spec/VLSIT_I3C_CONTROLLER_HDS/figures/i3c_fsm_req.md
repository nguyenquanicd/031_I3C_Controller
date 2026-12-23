# FSM: Target request logic

Initial state: `ENUM_ST_REQ_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Target request logic](<i3c_fsm_req.svg>)

Sources: [i3c_fsm_req.drawio](<i3c_fsm_req.drawio>) | [i3c_fsm_req.json](<i3c_fsm_req.json>) | [i3c_fsm_req_layout_report.txt](<i3c_fsm_req_layout_report.txt>)

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | request | `w_req_start && w_req_allowed` |
| Transition | bus condition | `w_cond_ok && w_scl_high && w_sda_high` |
| Transition | header started | `w_start_seen` |
| Transition | cancel or disabled | `w_req_cancel \|\| !w_req_allowed` |
| Transition | SCL falling | `w_scl_fall_seen` |
| Transition | arbitration lost | `w_req_lost` |
| Transition | answered | `w_req_ack \|\| w_req_nack` |
| Transition | stored | `1'b1` |
