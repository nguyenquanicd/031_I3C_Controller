// Shared steps of the safety tests T34 to T39 (specification sections 11.2.11 and 18)
task automatic sf_seen(input int n, output logic [10:0] s); s = n == 0 ? d[0].sf.seen : d[1].sf.seen; endtask
task sf_clear; d[0].sf.clear(); d[1].sf.clear(); endtask
// Status word of one device: exactly these bits; bits 8 and 10 only when asked for
task automatic sf_sts(input string id, input int n, input logic [10:0] e, input logic [10:0] m = 11'h2FF); logic [31:0] v; rd(n, A_SFTY_STS, v); eq(id, v & 32'(m), 32'(e & m)); endtask
task automatic sf_al(input string id, input int n, input logic e); logic [1:0] a; a = n == 0 ? d[0].alarm : d[1].alarm; chk(id, a == (e ? 2'b10 : 2'b01), $sformatf("%b", a)); endtask
// Clear every status bit; the alarm pair goes back to idle
task automatic sf_clr(input string id, input int n); wr(n, A_SFTY_STS, 32'h7FF); #200; sf_sts({id, ": status is clear"}, n, 0); sf_al({id, ": alarm is idle again"}, n, 0); sf_clear(); endtask
// Wait for an event of a mechanism: 1 when it came within ns, with the time it took
task automatic sf_wait(input int n, input int b, input real ns, output logic ok, output realtime t); realtime t0; logic [10:0] s; t0 = $realtime; ok = 0;
  while (!ok && $realtime - t0 < ns) begin #1; sf_seen(n, s); ok = s[b]; end t = $realtime - t0; endtask
