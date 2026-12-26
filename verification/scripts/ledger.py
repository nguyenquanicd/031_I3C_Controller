"""ledger.py: writes review_ledger.md from waveforms_sim/tests/tests.md, logs/negative.md and logs/regression_summary.txt.
A test with a second fault has a row Tnnb in negative.md; both faults go into the row of the test.
ledger.py [--approve "<engineer>" <date>]: records a decision that a named engineer took for all testcases; use it only on that decision.
A review stays in its row while the hashes of the test and the waveform are the same; after a change the row is 'pending' again."""
import re, sys
from pathlib import Path
V = Path(__file__).resolve().parent.parent
row = lambda p: [[c.strip() for c in l.strip().strip('|').split('|')] for l in (V / p).read_text(encoding='utf-8').splitlines() if re.match(r'\| T\d\d[a-z]? ', l)]
W = {r[0]: r for r in row('waveforms_sim/tests/tests.md')}; N = {}
for r in row('logs/negative.md'): N.setdefault(r[0][:3], []).append(r)
R = {}
for t, s, x, ok, bad in re.findall(r'^(T\d\d) seed (\d+): RESULT (\w+).*?ok=(\d+) bad=(\d+)', (V / 'logs/regression_summary.txt').read_text(encoding='utf-8'), re.M): R.setdefault(t, []).append('seed %s %s (%s checks, %s failed)' % (s, x, ok, bad))
OLD = {r[0]: r for r in row('review_ledger.md')} if (V / 'review_ledger.md').exists() else {}
def review(t, src, wav):
    if '--approve' in sys.argv: a = sys.argv.index('--approve'); return [sys.argv[a + 1], sys.argv[a + 2], 'none recorded', 'approved, one decision for all testcases']
    r = OLD.get(t); return r[6:10] if r and r[1].endswith(', ' + src) and r[3].endswith(', ' + wav) else ['pending'] * 4
REV = {t: review(t, W[t][2], W[t][4]) for t in W}; done = sum(v[0] != 'pending' for v in REV.values())
o = ['# Review ledger', '', 'Written by `scripts/ledger.py` from the logs. One row for each testcase. The reviewer opens the waveform, compares it with the figures of HDS section 10 and the checks in the test header, and fills the last four columns. **Reviewed rows: %d of %d.** A row returns to pending when its test or waveform changes.' % (done, len(W)), '',
     '| Test | Source and hash | Runs (metastability branch) | Waveform and hash | Fault that the test must detect | Fault result | Reviewer | Date | Findings | Disposition |', '|---|---|---|---|---|---|---|---|---|---|']
for t in sorted(W):
    w = W[t]; n = N.get(t); link = re.search(r'\((.*?)\)', w[3]).group(1)
    o.append('| %s | %s, %s | %s | [%s](waveforms_sim/tests/%s), %s | %s | %s | %s |' % (t, w[1], w[2], '; '.join(R.get(t, ['not run'])), link, link, w[4], '; '.join(x[2] for x in n) if n else 'none', '; '.join('baseline %s, fault %s' % (x[4], x[5]) for x in n) if n else 'not run', ' | '.join(REV[t])))
(V / 'review_ledger.md').write_text('\n'.join(o) + '\n', encoding='utf-8', newline='\n'); print(len(W), 'rows')
