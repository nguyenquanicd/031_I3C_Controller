// Counted assertion: H = number of times the condition was met, F = number of failures.
`define CK(ID, TXT, COND, EXPR) \
  if (COND) begin hit[ID]++; if (!(EXPR)) begin bad[ID]++; if (bad[ID] < 4) $display("  ASSERT %m %s%0d %s @%0t", PRE, ID, TXT, $realtime); end end
