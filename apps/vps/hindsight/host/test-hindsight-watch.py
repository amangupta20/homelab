"""Simulated outages for hindsight-watch.py; sends nothing. Run: python3 test-hindsight-watch.py"""
import datetime as dt, importlib.util, pathlib, sys
s=importlib.util.spec_from_file_location('w',pathlib.Path(__file__).with_name('hindsight-watch.py')); w=importlib.util.module_from_spec(s); s.loader.exec_module(w)
iso=lambda t: dt.datetime.fromtimestamp(t,dt.timezone.utc).isoformat()
B=1_800_000_000
def op(st,c,u=None,err=None): return dict(status=st,created_at=iso(c),updated_at=iso(u or c),completed_at=iso(u or c) if st in('completed','failed') else None,error_message=err)
def run(f,hours,st=None):
    st={} if st is None else st; sent=[]
    for m in range(0,int(hours*60)+1,10):
        now=B+m*60; r=f(m,now); ops,err=r if isinstance(r,tuple) else (r,None)
        for k,kind,t,x in w.decide(st,now,ops,err): st[k]=now; sent.append((m,kind,x))
    return sent
E="RuntimeError: x InternalServerError: Error code: 403 - subscription ended"
old=op('completed',B-9*3600)
bad=0
def check(n,got,want):
    global bad
    ok=[g[:2] for g in got]==want; bad+=not ok; print('PASS' if ok else 'FAIL',n,got)
check('idle',run(lambda m,n:[old],24),[])
check('one save fails 50 min then works',run(lambda m,n:[old,op('pending',B,n,E)] if m<50 else [op('completed',B,B+3000)],5),[])
check('one failing, others succeed',run(lambda m,n:[op('pending',B,n,E),op('completed',n-300,n-60)],24),[])
check('one save fails for good, idle after',run(lambda m,n:[old,op('failed',B,B+60,E)],24),[])
check('full outage 24h (gives up at 6.5h)',run(lambda m,n:[old]+[op('pending' if m<390 else 'failed',B+i*600,B+min(m,390)*60,E) for i in range(3)],24),[(60,'warn'),(360,'warn')])
check('outage, recover, second outage',run(lambda m,n:[old,op('pending',B,n,E)] if m<120 else [op('completed',B,B+7200)] if m<300 else [op('completed',B,B+7200),op('pending',B+18000,n,E)],8),[(60,'warn'),(360,'warn')])
check('old op retried after idle night',run(lambda m,n:[old,op('processing',B-9e4)] if m<30 else [op('completed',B-9e4,B+1800)],3),[])
check('api down 2h',run(lambda m,n:(None,'URLError: refused') if m<120 else [old],4),[(60,'warn')])
check('api restart 10 min',run(lambda m,n:(None,'URLError') if m<10 else [old],4),[])
check('6 give up while saving works',run(lambda m,n:[op('completed',n-300,n-60)]+[op('failed',B,B+1200,E) for _ in range(6)] if m>=20 else [old],23),[(20,'quiet')])
check('4 give up',run(lambda m,n:[op('completed',n-300,n-60)]+[op('failed',B,B+1200,E) for _ in range(4)] if m>=20 else [old],23),[])
check('old failures before install',run(lambda m,n:[old]+[op('failed',B-9000,B-8000,E) for _ in range(90)],23),[])
check('api down 2h, back, idle 12h',run(lambda m,n:(None,'URLError') if m<120 else [old],12),[(60,'warn')])
check('api down 30m, back with stuck saves',run(lambda m,n:(None,'URLError') if m<30 else [old,op('pending',B,n,E)],12),[(60,'warn'),(360,'warn')])
sys.exit(bad>0)
