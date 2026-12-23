# FSM: Transfer sequencer

Initial state: `ENUM_ST_SEQ_IDLE`

Reset entry: `i_rst_n_core` active-low.

![FSM: Transfer sequencer](<i3c_fsm_seq.svg>)

Sources: [i3c_fsm_seq.drawio](<i3c_fsm_seq.drawio>) | [i3c_fsm_seq.json](<i3c_fsm_seq.json>) | [i3c_fsm_seq_layout_report.txt](<i3c_fsm_seq_layout_report.txt>)

## Transition and global state control mapping

| Kind | Label / effect | Boolean expression |
|---|---|---|
| Transition | run | `w_seq_start` |
| Transition | START sent | `w_bit_done` |
| Transition | address sent | `w_byte_done && !w_arb_lost` |
| Transition | arbitration lost | `w_arb_lost` |
| Transition | data phase | `w_bit_done && w_ack && w_has_data` |
| Transition | assign address | `w_bit_done && w_ack && w_is_daa` |
| Transition | next header | `w_bit_done && w_ack && w_next_hdr` |
| Transition | refused or empty | `w_bit_done && (!w_ack \|\| w_no_data)` |
| Transition | byte moved | `w_byte_done` |
| Transition | more bytes | `w_bit_done && !w_last_byte` |
| Transition | repeated START | `w_bit_done && w_last_byte && w_next_hdr` |
| Transition | enter HDR | `w_bit_done && w_last_byte && w_is_enthdr` |
| Transition | last byte | `w_bit_done && w_last_byte && !w_next_hdr && !w_is_enthdr, or stall limit` |
| Transition | device done | `w_daa_done` |
| Transition | HDR exit sent | `w_hdr_done` |
| Transition | bus free | `w_bus_free` |
