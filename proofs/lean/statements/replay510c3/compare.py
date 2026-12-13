"""Verify fresh C3 exports, including raw WB rows and Lean literals.
Usage: python3 compare.py EXPORT-DIRECTORY WB-JSONL-DIRECTORY [--write]
"""
import csv
import hashlib
import json
from pathlib import Path
import re
import sys

if not __debug__:
    raise SystemExit("Run without -O")
root = Path(__file__).resolve().parents[3]
report = root / 'report/symbolic'
out, wb = map(Path, sys.argv[1:3])
src = (root / 'lean/statements/Statements/W510c3.lean').read_text()
base = list(csv.DictReader((report / '2026-12-13-w510b.psv').open(), delimiter='|'))
keys = [r['key'] for r in base if r['key'].startswith(('G3', 'G6'))]
assert len(keys) == len(set(keys)) == 57
ordinary = [k for k in keys if k.startswith(('G3key', 'G3cek', 'G3term'))]
paired = [k for k in keys if k.endswith(('/left', '/right'))]
late = [k for k in keys if k.startswith('G3later')]
assert (len(ordinary), len(paired), len(late)) == (19, 28, 8)
assert len(list(out.glob('*.sexp'))) == 57

def read(path):
    # Preserve the ACL2 print representation of dotted tails. The rows
    # only use proper lists for indexing. Compare stores structurally.
    stack = [[]]
    for word in re.findall(r'"(?:\\.|[^"\\])*"|[()]|[^\s()"]+', path.read_text()):
        if word == '(':
            stack.append([])
        elif word == ')':
            x = stack.pop()
            stack[-1].append(x)
        elif word == 'NIL':
            stack[-1].append([])
        elif word.isdecimal() or word.startswith('"'):
            stack[-1].append(json.loads(word))
        else:
            stack[-1].append(word)
    assert len(stack) == len(stack[0]) == 1
    return stack[0][0]

def literal(name):
    st = src.split('def ' + name + ' : List (List Nat) :=', 1)[1]
    return json.JSONDecoder().raw_decode(st.lstrip())[0]

def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()

def scalar(v):
    if v == []:
        return None
    if v == ':TRUE':
        return True
    if v == ':FALSE':
        return False
    return v

def binds(wire, owner, cmd, i, seed, mode, role):
    head, channel, inner = wire
    assert head[0] == ':R2PS-' + mode[1:]
    assert inner[0] == ':VERIFIED' and inner[4] == role
    assert inner[5] == [seed, ':NONCE', i]
    assert inner[6] == cmd and inner[1][1] == 'c0'
    assert inner[7] == ([':HASH', head] if role == ':REQUEST' else [])
    if mode == ':2FA':
        assert channel[0] == ':DIR' and channel[1][0] == ':KDF'
        assert head[4] == [owner[1], owner[2], owner[4]]
    else:
        assert channel[0] == ':ECDH-ES' and channel[2] == head[4]

def rows_ok(k, raw, rendered):
    spec, db, rows, events, visible, table, lines = raw
    assert spec[0] == k and spec[1] == ':JOINT' and len(rows) == len(spec[3])
    assert lines == rendered
    assert json.loads(lines[0]) == dict(schema='r2ps-trace-1.2', layer='L1', case=k)
    if k.startswith('G6'):
        assert rows == events == visible == []
        return
    assert len(lines) == len(events) + 1
    pubs = []
    for idx, (e, line) in enumerate(zip(events, lines[1:]), 1):
        obj = json.loads(line)
        b = obj['internal']
        assert [b[n] for n in ('id','at','event','actor','ctx','outcome','reason')] == [
            idx,e[7],e[0],e[1],e[2],e[5],scalar(e[6])]
        assert list(b['fields'].values()) == list(map(scalar,e[3]))
        assert b['facts'] == dict(zip(e[4][::2],map(scalar,e[4][1::2])))
        pubs.extend(e[8])
        assert obj['view'] == (pubs.index(e[8][0])+1 if e[8] else 0)
    expected, boxes = [], []
    for i, row in enumerate(rows,1):
        inst,n,q,x,now,pre,post,tag,p,rx,opened,a,held = row
        assert n == i and inst == spec[3][i-1] and inst[0] == q and inst[4] == now
        assert pre == db and post and not held
        db = post
        local = [e for e in events if e[7] == i]
        assert local and x and tag
        if not p:
            assert inst[1] == x[0][0] == ':REVOKE' and not (rx or opened or a)
            assert not any(e[8] for e in local)
            continue
        assert p[1] == i and p[2] > now and p[6] == ['c0','client0']
        assert rx == [p[6]] + p[0] and opened[:3] == [x[1], x[2], [x[0], now]]
        assert a[1] == [p[6]] + a[0] and a[2] == now
        assert a[3][:2] == [x[1],x[2]] and a[3][2][0] == tag
        binds(p[0], p[3], [x[0],now], i, spec[4], x[1], ':REQUEST')
        binds(a[0], p[3], a[3][2], i, spec[4], x[1],
              ':ERROR' if inst[5] == ':ERROR' else ':SUCCESS')
        expected.extend([p[0],a[0]])
        # Service identity comes from the authenticated operation alone.
        dispatches = [e for e in local if e[0] == 'Dispatch']
        assert len(dispatches) == int(x[0][0] == ':SERVICE')
        if dispatches:
            assert dispatches[0][3][-1] == tag[1:] == x[0][4][1:]
    assert expected == pubs
    boxes = [x for x in visible if x[0] == ':AEAD']
    assert len(boxes) == len(pubs)
    for box,w in zip(boxes,pubs):
        assert box[4] == w[0] and box[2][1][1] == w[2][1]
        assert box[2][2][1] == [':OPAQUE',':INPUT',w[2]]
        if w[1][0] == ':DIR':
            assert box[1] == [':KDF',[':OPAQUE',':ROOT',w[1][1][1]],w[1][1][2]]
        else:
            assert box[1] == w[1]
    assert table[16:16+len(visible)] == visible

def numeric(k, raw, d):
    spec, _, rows, events, visible, tab, _ = raw
    p, sort, direction, n = d[:4]
    first = k.split('/')
    assert p == ['one','opq','platform','managed'].index(first[1])
    assert sort == ['G3key','G3cek','G3term'].index(first[0])
    assert n == len(rows) and direction == int(k.endswith('/response'))
    assert d[12:28] == [tab.index(x) for x in tab[:16]]
    for j,r in enumerate(rows):
        i,tag,m,sid,nonce,now,gen,run,expiry = d[28+9*j:37+9*j]
        assert [i,nonce,now,gen] == [r[1],r[3][2][2],r[4],1]
        assert m == (1 if r[3][1] == ':1FA' else 2)
        assert r[7] == [None,':PUBLIC',':PRIVATE',':RESERVE',':OPEN',':ISSUE',':F-OPEN'][tag]
        assert sid == (r[8][0][0][4][2] if m==2 else 0)
        if j == 1:
            assert any(e[0]=='FactorCompleted' and e[7]==i and e[3][1]==run for e in events)
            assert any(e[0]=='SessionCreated' and e[7]==i and e[3][0]==run
                       and e[4] == ['expires',expiry] for e in events)
    codes = d[28+9*n:28+18*n]
    assert codes == [tab.index(x) for x in visible]
    box = visible[-1 if direction else -6]
    assert box == tab[d[5]] and box[0] == ':AEAD'
    assert box[1] == tab[d[7+direction]]
    if p:
        assert box[1][1] == tab[d[6]]
    assert box[2][2][2] == tab[d[9+direction]] == [':OPAQUE',':DATA',[k,':PRIVATE',n]]
    assert d[4] == d[[6,7+direction,9+direction][sort]]
    assert len(d[28+18*n:]) == len(visible)+1

nums = read(out/'ordinary.lsp')
assert nums == literal('ordinaryRows')
keytext = src.split('def keys : List String :=',1)[1]
assert json.JSONDecoder().raw_decode(keytext.lstrip())[0] == ordinary
assert read(out/'pairs.lsp') == literal('pairedRows')
assert read(out/'device.lsp') == literal('exported')
assert [r[0] for r in read(out/'inventories.lsp')] == ['G6a/opq','G6b/opq']
mapping = re.findall(r'\("(G3later[^"]+)", (c3l\w+)\)',src)
assert [k for k,_ in mapping] == late * 2
old, new = mapping[:8], mapping[8:]
actual = read(out/'later.lsp')
version = '1e20007' if actual == [literal(name) for _,name in old] else '074cc05'
assert actual == [literal(name) for _,name in (old if version=='1e20007' else new)]

def pair_ok(k, raw):
    seq = paired.index(k)
    d = literal('pairedRows')[seq]
    profile = ['one','opq','platform','managed'].index(k.split('/')[1])
    cls = 2 if k.startswith('G3err') else int('/response/' in k)
    j = 1 if not profile else 3
    at = 4*j + int(cls != 0)
    rows = raw[2]
    assert d[:13] == [1+seq//2,seq%2,profile,cls,4*j-1,j,65,66,at,j,at+1,at,4*len(rows)+2]
    assert len(d)==13+9*len(rows)
    for n,r in enumerate(rows):
        i,tag,m,sid,nonce,req,res,kind,now = d[13+9*n:22+9*n]
        assert [i,now]==[r[1],r[4]]
        assert [None,':PUBLIC',':PRIVATE',':RESERVE',':OPEN',':ISSUE',':F-OPEN',':REVOKE'][tag]==r[7]
        if tag==7:
            assert not any([m,sid,nonce,req,res,kind])
            continue
        assert m==(1 if r[3][1]==':1FA' else 2) and nonce==r[3][2][2]
        assert sid==(0 if m==1 else r[8][0][0][4][2])
        assert kind==(2 if r[11][0][2][4]==':ERROR' else 1)
        cmd=r[10][2][0]
        val=cmd[5] if cmd[0]==':SERVICE' else []
        rep=r[11][3][2][1]
        assert (req,res)==(ord(val) if val else 0,ord(rep) if rep else 0)
    assert d[13+9*(j-1)+(6 if cls else 5)] == 65+seq%2

def reason(k):
    provider = 'platform' in k or 'managed' in k
    extra = ''
    if provider:
        extra = (' Decision 23 and the managed CSK extension calls are missing.' if 'managed' in k
                 else ' Decision 23 and independent platform CSK provider evidence are missing.')
    if k in ordinary:
        return ('open' if provider else 'conditional','c3-g3s','Ordinary.allKeys',
                'Ideal CX key separation, matching factor where applicable, typed wire view and no direct service export.' + extra)
    if k in late:
        if k.startswith('G3later1'):
            who = 'client' if k.endswith('request') else 'server'
            reason = f'Neither endpoint has CEK and shared erasure. No {who} ephemeral erasure or later sender signing disclosure.'
            acl='c3l-one-absent'
        else:
            acl='c3l-fido-limits' if provider else 'c3l-opaque-limits'
            reason='Only server retirement. Missing final-use ordering, client A6b, P2 disposal and '
            reason+=('selected ephemeral agreement and named FIDO signing exposures.' if provider
                     else 'combined client/server AKE exposure and DBLeak.')
        return ('open',acl,'c3lAllLater',reason + extra)
    if k in paired:
        why='External service legality and complete observer correspondence remain open.'
        if k.startswith('G3err'):
            why+=' The error class is a scenario input, without a provider error encoding.'
        if k.startswith(('G3policy','G3revoke')):
            why+=' No client terminal notice or timeout, A6b or P2 disposal.'
        return ('open','c3p-all-pairs','pairedBindings',why + extra)
    if k=='G6a/opq':
        return ('conditional','c3d-combined-snapshot','Device.snapshot',
                'Dedicated profile B, exhaustive external directory, authorized A9 interfaces. No WB replacement.')
    assert k=='G6b/opq'
    return ('open','c3d-source','Device.twoOutputs',
            'Both calls and their symbolic coverage only. No bounded experiment or computational loss proof.')

records = []
for key in keys:
    stem = key.replace('/','_')
    path = out/(stem+'.sexp')
    raw = read(path)
    trace = wb/(stem+'.jsonl')
    rows_ok(key,raw,trace.read_text().splitlines())
    if key in ordinary:
        numeric(key,raw,nums[ordinary.index(key)])
    elif key in paired:
        pair_ok(key,raw)
    elif key in late:
        events = raw[3]
        pos = [[len(events)]] + [[e[7],i,1]+e[3] for i,e in enumerate(events,1) if e[0]=='Erase']
        assert pos == actual[late.index(key)]
        assert all(e[0] not in ('LongTermExposure','DBLeak') for e in events)
    else:
        device = read(out/'inventories.lsp')[int(key.startswith('G6b'))]
        assert device[0]==key and device[1]==raw[2] and device[3]==1
        assert device[5:7]==[[1,2],[3,4]]
    status,acl,lean,limit = reason(key)
    # This digest ignores rendering only. It covers the plan, installed
    # state, every WB row, the complete term stream and the dictionary.
    body = json.dumps([raw[i] for i in [0,1,2,4,5]],separators=(',',':')).encode()
    records.append([key,str(len(raw[2])),str(len(raw[4])),status,acl,lean,limit,
                    hashlib.sha256(body).hexdigest(),digest(path),digest(trace)])

manifest = report/'2026-12-13-w510c-3.psv'
columns = ('key|wb_steps|g3_terms|status|acl2|lean|scope|execution_sha256|'
           'base_raw_sha256|base_trace_sha256|fixed_raw_sha256|fixed_trace_sha256')
print(version, len(records), 'cases,',sum(int(r[1]) for r in records),'WB steps,',
      sum(int(r[2]) for r in records),'G3 observations,',
      sum(r[3]=='conditional' for r in records),'conditional witnesses')
if sys.argv[3:]==['--write']:
    assert version=='1e20007'
    manifest.write_text(columns+'\n'+''.join('|'.join(r)+'\n' for r in records))
elif sys.argv[3:]==['--append-fixed']:
    assert version=='074cc05'
    lines = manifest.read_text().splitlines()[1:]
    assert len(lines)==len(records)
    for before,r in zip(lines,records):
        assert before.split('|')[:8]==r[:8] and len(before.split('|'))==10
    manifest.write_text(columns+'\n'+''.join(a+'|'+'|'.join(r[-2:])+'\n' for a,r in zip(lines,records)))
else:
    assert not sys.argv[3:]
    expected = manifest.read_text().splitlines()
    assert expected[0]==columns and len(expected)==58
    offset = 8 if version=='1e20007' else 10
    for line,r in zip(expected[1:],records):
        v=line.split('|')
        assert v[:8]+v[offset:offset+2]==r, r[0]
    print('All serialized rows, projection literals and manifest digests matched.')
