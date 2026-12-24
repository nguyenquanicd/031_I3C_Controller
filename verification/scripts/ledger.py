"""ledger.py: writes review_ledger.md from waveforms_sim/tests/tests.md, logs/negative.md and logs/regression_summary.txt.
A test with a second fault has a row Tnnb in negative.md; both faults go into the row of the test.
The reviewer columns are left as 'pending': only a named engineer may fill them."""
import re
from pathlib import Path
V = Path(__file__).resolve().parent.parent
row = lambda p: [[c.strip() for c in l.strip().strip('|').split('|')] for l in (V / p).read_text(encoding='utf-8').splitlines() if re.match(r'\| T\d\d[a-z]? ', l)]
W = {r[0]: r for r in row('waveforms_sim/tests/tests.md')}; N = {}
for r in row('logs/negative.md'): N.setdefault(r[0][:3], []).append(r)
R = {}
for t, s, x, ok, bad in re.findall(r'^(T\d\d) seed (\d+): RESULT (\w+).*?ok=(\d+) bad=(\d+)', (V / 'logs/regression_summary.txt').read_text(encoding='utf-8'), re.M): R.setdefault(t, []).append('seed %s %s (%s checks, %s failed)' % (s, x, ok, bad))
o = ['# Review ledger', '', 'Written by `scripts/ledger.py` from the logs. One row for each testcase. The reviewer opens the waveform, compares it with the figures of HDS section 10 and the checks in the test header, and fills the last four columns. **No row has been reviewed by an engineer yet.**', '',
     '| Test | Source and hash | Runs (metastability branch) | Waveform and hash | Fault that the test must detect | Fault result | Reviewer | Date | Findings | Disposition |', '|---|---|---|---|---|---|---|---|---|---|']
for t in sorted(W):
    w = W[t]; n = N.get(t); link = re.search(r'\((.*?)\)', w[3]).group(1)
    o.append('| %s | %s, %s | %s | [%s](waveforms_sim/tests/%s), %s | %s | %s | pending | pending | pending | pending |' % (t, w[1], w[2], '; '.join(R.get(t, ['not run'])), link, link, w[4], '; '.join(x[2] for x in n) if n else 'none', '; '.join('baseline %s, fault %s' % (x[4], x[5]) for x in n) if n else 'not run'))
(V / 'review_ledger.md').write_text('\n'.join(o) + '\n', encoding='utf-8', newline='\n'); print(len(W), 'rows')
