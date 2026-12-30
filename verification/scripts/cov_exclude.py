"""cov_exclude.py: points of the code coverage that cannot be reached, each with a proof (R-303).

  const <work>                          constant bits of the whole IP: yosys, const.json
  lines <work> <uncovered.csv>          copy of the RTL with one assert in each uncovered branch, points.json
  prove <work> [--mod m1,m2] [--time s] each assert with free inputs of its module: pdr of ABC, result_*.csv
  list  <work> <points.csv>             coverage_exclusions.csv from the three proofs

All steps use the default parameters with PARA_ASIL_TARGET = 2, the same build as the coverage run. Needs yosys with the slang plugin.
Rules: a point is excluded only with a proof. A bit that a test has changed is never excluded, except the step from the unknown start value to a constant 1.
A bit that is constant only because the bench ties an input is not excluded. Points without a result stay in the total.
Why the proofs hold in the IP: a module with free inputs has every behaviour that it has in the IP, and more; every flop starts with its reset value;
clk2fflogic lets each clock run on its own. In each module one branch that the tests reach gets an assert too: its proof must fail."""
import argparse, collections, csv, json, os, re, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import covreport
V = Path(__file__).resolve().parent.parent; RTL = V.parent / 'rtl'; C = os.environ.get('VLSIT_COMMON', str(V.parent.parent / '000_Common')).replace('\\', '/')
FF={('m_i3c_ctrl_hdr',980):'w_tx_take & w_tx_push',
    ('m_i3c_tgt_core',1117):'~w_req_deny & ~w_req_take & ~(w_in_sent & w_res_final) & w_sent_end & reg_acked',
    ('m_i3c_tgt_core',1118):'~w_req_deny & ~w_req_take & ~(w_in_sent & w_res_final) & ~(w_sent_end & reg_acked) & (reg_fsm_req_current_state == ENUM_ST_REQ_COND) & w_drop',
    ('m_i3c_sfty_tgt',1790):'~w_adopt & ~w_clr & ~w_set_daa & ~(reg_fall & w_set_new) & reg_fall & w_set_sa'}
# branch of a casez that needs a 1 in a bit which is constant 0 in the whole IP: net and bit
SEL = {('m_i3c_tgt_ccc', 650): ('u_tgt_ccc.gen_tgt.w_hit_any', 2), ('m_i3c_tgt_ccc', 651): ('u_tgt_ccc.gen_tgt.w_hit_any', 3), ('m_i3c_tgt_ccc', 958): ('u_tgt_ccc.gen_tgt.w_da_need', 2), ('m_i3c_tgt_ccc', 962): ('u_tgt_ccc.gen_tgt.w_da_need', 3)}
CTRL=[('m_i3c_ctrl_bit',750),('m_i3c_ctrl_cmd',974),('m_i3c_ctrl_hdr',720),('m_i3c_tgt_ccc',446),('m_i3c_tgt_core',1047),('m_i3c_tgt_hdr',544),('m_i3c_sfty_tgt',631),('m_i3c_tgt_sdr',543),('m_i3c_fifo',219)]
YS = 'read_slang %s-D VLSIT_SYNTHESIS -F %s --top m_i3c_top -G PARA_ASIL_TARGET=2; '


def files(F, R):
    """file list with absolute paths; R is the folder of the RTL"""
    L = [x.strip() for x in (RTL / 'filelist.f').read_text(encoding='utf-8').splitlines()]
    (F / 'filelist.f').write_text('\n'.join(x.replace('../../000_Common', C) if x.startswith('../../') else (Path(R).resolve() / x).as_posix() for x in L if x and not x.startswith('//')) + '\n')


def const(a):
    F = Path(a.work); F.mkdir(parents=True, exist_ok=True); files(F, RTL)
    ys(YS % ('', (F / 'filelist.f').as_posix()) + 'proc; flatten; opt_expr; opt_clean; opt_expr -full; opt_merge; opt_dff; opt_clean; opt_expr -full; opt_merge; opt_dff; opt_clean; opt -fast -full; write_json %s' % (F / 'const.json').as_posix(), F / 'const.log')


def lines(a):
    F = Path(a.work); R = F / 'rtl'; F.mkdir(parents=True, exist_ok=True)
    if R.exists(): shutil.rmtree(R)
    shutil.copytree(RTL, R); by=collections.defaultdict(list); skip=[]; done=[]
    for x in csv.DictReader(open(a.file, encoding='utf-8')):
        if x['kind']=='line' and covreport.group(x['module'],int(x['line']))!='PARAM': by[x['module']].append(int(x['line']))
    for m,n in CTRL: by[m].append(n)   # controls: branches that the tests do reach, so the proof must fail
    for m,L in by.items():
        p=R/(m+'.sv'); T=p.read_text(encoding='utf-8').split('\n'); add=collections.defaultdict(list)
        for n in sorted(set(L)):
            t=T[n-1]; a="a_L%d: assert (1'b0);"%n
            if (m,n) in FF:
                k=max(i for i in range(n) if 'always_ff' in T[i]); ind=re.match(' *',T[k])[0]; e=next(i for i in range(n,len(T)) if re.match(ind+r'end\b',T[i]))
                add[e].append("always_comb begin a_L%d: assert (~(%s)); end"%(n,FF[m,n])); done.append((m,n)); continue
            q=re.match(r"^(\s*)((?:default|\{.*?\}(?:, *\{.*?\})*|[\w'?, ]+?)\s*:)\s*(.*)$",t)
            if 'return ' in t or not q: skip.append((m,n,t.strip())); continue
            if q[3].startswith('begin'): T[n-1]=t.replace('begin','begin '+a,1)
            elif q[3].rstrip().endswith(';'): T[n-1]='%s%s begin %s %s end'%(q[1],q[2],q[3],a)
            else: skip.append((m,n,t.strip())); continue
            done.append((m,n))
        for e,v in add.items(): T[e]+=' '+' '.join(v)
        p.write_text('\n'.join(T),encoding='utf-8',newline='\n')
    json.dump(done,open(F/'points.json','w')); print(len(done),'asserts'); print('not handled:',*skip,sep='\n  ')
    files(F, R)


def ys(cmd,log):
    r=subprocess.run(['yosys','-m','slang','-l',str(log),'-p',cmd],capture_output=True,text=True)
    if r.returncode: sys.exit(r.stdout[-1500:]+r.stderr[-1500:])
def prove(a):
    F = Path(a.work); to = a.time; mods = a.mod.split(',') if a.mod else []
    P=json.load(open(F/'points.json')); w=F/'w'; w.mkdir(exist_ok=True)
    if not (F / 'h.json').exists(): ys(YS % ('--keep-hierarchy ', (F / 'filelist.f').as_posix()) + 'proc; write_json %s' % (F / 'h.json').as_posix(),F/'h.log')
    D=json.load(open(F/'h.json'))['modules']; job=[]
    for m in (mods or sorted({x[0] for x in P})):
        n=[k for k in D if re.match(re.escape(m)+r'(\$|$)',k)]; print(m,len(n),flush=True)
        seen=set()
        for i,k in enumerate(n):
            h=json.dumps([D[k]['ports'],[(re.sub(r'\$m_i3c_top\S*','',ce['type']),ce['connections'],ce['parameters']) for ce in D[k]['cells'].values()]]); 
            if h in seen: print('  ',k,'same as above'); continue
            seen.add(h)
            b=w/('%s_%d'%(m,i))
            E=json.load(open(F/'h.json')); E['modules']['dut']=E['modules'].pop(k); E['modules']['dut']['attributes'].pop('top',None); keep={'dut'}; todo=['dut']
            while todo:
                for ce in E['modules'][todo.pop()]['cells'].values():
                    if ce['type'] in E['modules'] and ce['type'] not in keep: keep.add(ce['type']); todo.append(ce['type'])
            E['modules']={a:v for a,v in E['modules'].items() if a in keep}; json.dump(E,open(str(b)+'_h.json','w'))
            ys('read_json %s_h.json; hierarchy -top dut; flatten; opt_clean; write_json %s.json'%(b.as_posix(),b.as_posix()),str(b)+'.log')
            J=json.load(open(str(b)+'.json')); M=[v for v in J['modules'].values() if v['cells']][0]; bad=[]; z=0
            for cn,ce in list(M['cells'].items()):
                if re.match(r'\$(a|s|al)?dff|\$dlatch|\$sr',ce['type']):
                    v=ce['parameters'].get('ARST_VALUE')
                    if ce['type'] in('$aldff','$aldffe') and all(x in('0','1') for x in ce['connections']['AD']): v=''.join(reversed(ce['connections']['AD']))   # reset to a constant
                    elif ce['type'] not in('$adff','$adffe'): bad.append((ce['type'],cn)); continue
                    M['netnames']['f_init_%d'%z]={'hide_name':0,'bits':ce['connections']['Q'],'attributes':{'init':v}}; z+=1
            json.dump(J,open(str(b)+'_i.json','w')); mem=[cn for cn,ce in M['cells'].items() if ce['type'].startswith('$mem')]
            print('  ',k,'flops',z,'without reset',bad[:3],len(bad),'memories',len(mem),flush=True)
            A=[cn for cn,ce in M['cells'].items() if ce['type'] in('$check','$assert')]
            for cn in A: job.append((m,i,b,cn,re.search(r'a_L(\d+)',cn)[1] if re.search(r'a_L(\d+)',cn) else '?'+M['cells'][cn]['attributes'].get('src',''),len(bad)+len(mem)))
    def one(j):
        m,i,b,cn,ln,free=j; o=Path('%s_L%s'%(b.as_posix(),re.sub(r'\W','_',ln)[-40:]))
        ys('read_json %s_i.json; select -set k t:$check t:$assert %%u c:*%s %%d; delete @k; delete -output; chformal -lower; opt_clean; clk2fflogic; opt -fast; techmap; dffunmap; opt -fast; setundef -undriven -anyseq; aigmap; opt_clean; write_aiger -zinit %s.aig'%(b.as_posix(),cn.split('.')[-1],o.as_posix()),str(o)+'.log')
        try: r=subprocess.run(['yosys-abc','-c','read %s.aig; fold; strash; pdr -T %d'%(o.as_posix(),to)],capture_output=True,text=True,timeout=to+90).stdout
        except subprocess.TimeoutExpired: r='timeout'
        s='PROVED' if 'Property proved' in r or 'is trivially UNSAT' in r else 'REACHABLE' if 'was asserted' in r or 'disproved' in r.lower() else 'UNDECIDED'
        return (m,i,ln,free,s,r.strip().split('\n')[-1][:90])
    with ThreadPoolExecutor(2) as ex, open(F/('result_%s.csv'%(mods[0] if mods else 'all')),'w') as f:
        for r in ex.map(one,job): print(*r,flush=True); f.write('\t'.join(map(str,r))+'\n'); f.flush()


def ranges(B):
    """'0-3 7' from the bit numbers of one signal; more than one dimension stays as it is"""
    B = sorted(set(B)); o = []
    if any(len(x) != 1 for x in B): return ' '.join(''.join('[%d]' % y for y in x) for x in B)
    for (x,) in B:
        if o and x == o[-1][1] + 1: o[-1][1] = x
        else: o.append([x, x])
    return ' '.join('%d' % x if x == y else '%d-%d' % (x, y) for x, y in o)


def place(h):
    """instance: 'dut.x' is instance x in each of the two devices, 'dut*' is every copy of the module in both devices"""
    return h.replace('tb_i3c_top.d[*].', '').replace('tb_i3c_top.d[*', 'dut*')


def listing(a):
    F = Path(a.work)
    m=json.load(open(F / 'const.json')); mod=max(m['modules'].values(),key=lambda x:len(x['netnames'])); net={}; own=collections.defaultdict(set)
    for k,v in mod['netnames'].items():
        k=k.lstrip('\\'); net[k]=v['bits']; f=re.findall(r'(\w+\.sv):',v.get('attributes',{}).get('src',''))
        if f and v['hide_name']==0: own[f[-1]].add(k.rpartition('.')[0])
    root={}
    for f,P in own.items():
        # an instance is a scope whose last name starts with u_ (or the top); generate scopes below it belong to the same instance
        R=set()
        for p in P:
            q=p.split('.') if p else []
            while q and not q[-1].startswith('u_'): q.pop()
            R.add('.'.join(q))
        root[f]=sorted(R)
    D={}; P=[]; Q=[]
    for l in open(a.file,encoding='utf-8'):
        if 'page=v_toggle' not in l: Q.append(l.rstrip('\n')); continue
        h,k=l.rstrip('\n').split('\t'); f=dict(x.split('=',1) for x in k.split('|') if '=' in x); s=f['f'].replace('\\','/'); n=s.split('/')[-1]
        if '000_Common' in s or not n.startswith(('m_i3c','m_vlsit_csr')): continue
        q=re.match(r'(.*?)((?:\[\d+\])*):([01]->[01])$',f['o'])
        if not q: P.append((n,f['l'],'',f['o'],[], '',int(h))); continue
        b,i,d=q.groups(); i=[int(x) for x in re.findall(r'\d+',i)]; P.append((n,f['l'],f['h'],b,i,d,int(h))); key=(n,f['h'],b); c=D.get(key)
        D[key]=[max(x,y+1) for x,y in zip(c,i)] if c else [y+1 for y in i]
    def insts(n,h):
        x=re.match(r'tb_i3c_top\.d\[\*\]\.dut\.?(.*)$',h)
        if x: return [x.group(1)]
        x=re.match(r'tb_i3c_top\.d\[\*(.*)$',h)
        return [r for r in root.get(n,[]) if r.endswith(x.group(1))] if x else []
    I = {}; G = collections.defaultdict(lambda: [[], 0, 0]); N = collections.Counter()
    for n, ln, h, b, i, d, hit in P:
        st = set()
        if (n, h) not in I: I[n, h] = insts(n, h)
        for r in I[n, h] if d else []:
            v = net.get((r + '.' if r else '') + b)
            if v is None: st.add('nomatch'); continue
            dim = D[n, h, b]; W = 1; k = 0
            for x in dim: W *= x
            if W != len(v): st.add('nomatch'); continue
            for x, w in zip(i, dim): k = k * w + x
            st.add('constant ' + v[k] if v[k] in ('0', '1') else 'var')
        s = st.pop() if len(st) == 1 else 'nomatch' if not st or 'nomatch' in st else 'var'; N[s, hit > 0] += 1
        if s.startswith('constant'):
            if hit and (s[-1], d) != ('1', '0->1'): sys.exit('proof and simulation disagree: %s %s %s' % (n, h, b))
            g = G[n[:-3], h, int(ln), b, s]; g[0].append(tuple(i)); g[1] += 1; g[2] += hit > 0
    print('toggle points by proof result and hit:', dict(N)); O = []
    for (n, h, ln, b, s), (B, k, z) in sorted(G.items()): O.append(['toggle', n, place(h), ln, b, ranges(B), k, z, 'CONST', s, 'const.json'])
    # lines: conditions with parameters only, then the asserts
    T = (RTL / 'csr/m_vlsit_csr_i3c.sv').read_text(encoding='utf-8').split('\n'); top = (RTL / 'm_i3c_top.sv').read_text(encoding='utf-8'); MX = dict(re.findall(r"LPARA_I3C_(\w+)_MAX_COUNT = 32'd(\d+)", '\n'.join(T)))
    num = {k: int(re.search(r"%s = 32'd(\d+)" % k, top)[1]) for k in ('PARA_DEV_NUM', 'PARA_VTGT_NUM')}; num['LPARA_GRP_CNT'] = 4; VAL = {k: num[v] for k, v in re.findall(r'\.PARA_I3C_(\w+)_COUNT\s*\((\w+)\)', top)}
    R = collections.defaultdict(set); ctl = {}
    for f in sorted(F.glob('result_*.csv')):
        for x in f.read_text().splitlines(): x = x.split('\t'); R[x[0], int(x[2])].add(x[4])
    for m, n in CTRL:
        if R[m, n] and 'PROVED' in R[m, n]: sys.exit('control branch %s:%d is proven unreachable: the method is wrong' % (m, n))
    L = collections.defaultdict(lambda: [0, 0]); why = {}
    for l in Q:
        h, k = l.split('\t'); f = dict(x.split('=', 1) for x in k.split('|') if '=' in x); s = f.get('f', '').replace('\\', '/'); m = Path(s).stem
        if h != '0' or '000_Common' in s or not m.startswith(('m_i3c', 'm_vlsit_csr')): continue
        n = int(f['l']); c = re.search(r"if \(\(PARA_I3C_(\w+)_COUNT > 32'd(\d+)\) && \(PARA_I3C_\1_COUNT <= LPARA_I3C_\1_MAX_COUNT\)\)", T[n - 1]) if m == 'm_vlsit_csr_i3c' else None; key = m, place(f['h']), n, f.get('o', '')
        if c:
            v = int(c[2]) < VAL[c[1]] <= int(MX[c[1]])
            if v == (f['o'] == 'if'): sys.exit('%s:%d is reachable by its parameters' % (m, n))
            L[key][0] += 1; why[key] = 'PARAM', 'PARA_I3C_%s_COUNT = %d, condition always %s' % (c[1], VAL[c[1]], 'true' if v else 'false'), 'values of the parameters'
        elif (m, n) in SEL and net[SEL[m, n][0]][SEL[m, n][1]] == '0': L[key][0] += 1; why[key] = 'CONST', '%s[%d] is always 0, the branch needs a 1' % SEL[m, n], 'const.json'
        elif R.get((m, n)) == {'PROVED'}: L[key][0] += 1; why[key] = 'FORMAL', 'the branch never runs, for any input of the module', 'assert a_L%d, pdr' % n
    for k in sorted(L, key=lambda k: (why[k][0], k)): O.append(['line', *k, '', L[k][0], 0, *why[k]])
    with open(a.out, 'w', encoding='utf-8', newline='') as f:
        w = csv.writer(f, lineterminator='\n'); w.writerow('id metric module instance line object bits points hit class result proof'.split())
        for i, x in enumerate(O, 1): w.writerow(['EX-%04d' % i, *x])
    c = collections.Counter()
    for x in O: c[x[0], x[8]] += x[6]
    print(len(O), 'rows', dict(c))


p = argparse.ArgumentParser(description='exclusions with proof'); p.add_argument('act', choices=['const', 'lines', 'prove', 'list']); p.add_argument('work'); p.add_argument('file', nargs='?'); p.add_argument('--mod', default=''); p.add_argument('--time', type=int, default=60)
p.add_argument('--out', default=str(V / 'coverage_exclusions.csv')); a = p.parse_args(); {'const': const, 'lines': lines, 'prove': prove, 'list': listing}[a.act](a)
