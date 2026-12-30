"""Optional local Apple Foundation Models, telemetry and GGUF metadata."""
import json, os, platform, plistlib, re, struct, subprocess, time
from pathlib import Path
BASE=Path(__file__).resolve().parent
HELPER=BASE.parent/'MacOS'/'StudioIntelligence'
def run(args, timeout=5):
    return subprocess.check_output(args, stderr=subprocess.DEVNULL, timeout=timeout)
def apple(prompt=None):
    helper=Path(os.environ.get('STUDIO_INTELLIGENCE',str(HELPER)))
    if not helper.is_file(): return {'available':False,'reason':'Apple helper not built; install Xcode with macOS 26+ SDK and rebuild signing kit.'}
    try:
        r=subprocess.run([str(helper)]+(['--status'] if prompt is None else []),input=(prompt or '').encode(),capture_output=True,timeout=8 if prompt is None else 90,check=True)
        return json.loads(r.stdout)
    except Exception as e: return {'available':False,'reason':str(e)}
def hardware():
    out={'os':platform.platform(),'chip':platform.machine(),'total_bytes':None,'available_bytes':None,'cpu_percent':None,'gpu_percent':None,'gpu_source':None,'memory_source':None}
    if platform.system()=='Darwin':
        try: out['chip']=run(['sysctl','-n','machdep.cpu.brand_string']).decode().strip()
        except Exception: pass
        try: out['total_bytes']=int(run(['sysctl','-n','hw.memsize']))
        except Exception: pass
        try:
            s=run(['vm_stat']).decode(); page=int(re.search(r'page size of (\d+)',s)[1]); vals={k:int(v) for k,v in re.findall(r'^Pages ([^:]+):\s*(\d+)\.',s,re.M)}
            out['available_bytes']=page*sum(vals.get(k,0) for k in ('free','inactive','speculative')); out['memory_source']='vm_stat free + inactive + speculative (estimate)'
        except Exception: pass
        try:
            s=run(['top','-l','2','-s','1','-n','0'],4).decode(); idle=re.findall(r'([\d.]+)% idle',s); out['cpu_percent']=round(100-float(idle[-1]),1)
        except Exception: pass
        try:
            items=plistlib.loads(run(['ioreg','-r','-c','IOAccelerator','-a']))
            for item in items:
                for k,v in item.get('PerformanceStatistics',{}).items():
                    if k in ('Device Utilization %','GPU Activity(%)','GPU Utilization %') and isinstance(v,(int,float)) and 0<=v<=100:
                        out['gpu_percent']=v; out['gpu_source']='IOAccelerator: '+k; break
                if out['gpu_percent'] is not None: break
        except Exception: pass
    else:
        try:
            mem={k:int(v)*1024 for k,v in re.findall(r'^(\w+):\s+(\d+) kB',Path('/proc/meminfo').read_text(),re.M)};out.update(total_bytes=mem.get('MemTotal'),available_bytes=mem.get('MemAvailable'),memory_source='/proc/meminfo')
        except Exception: pass
    return out

def gguf_meta(path):
    """Read only header metadata; skip tensors and avoid materializing tokenizer arrays."""
    scalars={0:'B',1:'b',2:'H',3:'h',4:'I',5:'i',6:'f',7:'?',10:'Q',11:'q',12:'d'}
    result={}
    try:
        with open(path,'rb') as f:
            size=os.fstat(f.fileno()).st_size
            def read(n):
                if n<0 or n>1_000_000 or f.tell()+n>size: raise ValueError('Invalid GGUF header')
                b=f.read(n)
                if len(b)!=n: raise ValueError('Truncated GGUF')
                return b
            def num(fmt): return struct.unpack('<'+fmt,read(struct.calcsize('<'+fmt)))[0]
            def skip(n):
                if n<0 or f.tell()+n>size: raise ValueError('Invalid GGUF offset')
                f.seek(n,1)
            def string(keep):
                n=num('Q')
                if keep:return read(n).decode('utf-8','replace')
                skip(n)
            def value(t,keep=False):
                if t in scalars: return num(scalars[t])
                if t==8:return string(keep)
                if t==9:
                    subtype=num('I'); count=num('Q')
                    if count>10_000_000:raise ValueError('Oversize array')
                    if subtype in scalars: skip(count*struct.calcsize('<'+scalars[subtype]))
                    elif subtype==8:
                        for _ in range(count):string(False)
                    else:raise ValueError('Unsupported array subtype')
                    return None
                raise ValueError('Unsupported GGUF type')
            if read(4)!=b'GGUF' or num('I') not in (2,3):return result
            num('Q'); count=num('Q')
            if count>100000: return result
            for _ in range(count):
                key=string(True); t=num('I'); keep=key in ('general.architecture','general.name','general.file_type','general.size_label') or key.endswith('.context_length')
                val=value(t,keep)
                if keep and val is not None:result[key]=val
    except (OSError,ValueError,struct.error): pass
    return result

def role_model(items, role):
    candidates=[m for m in items if m['kind'] in ('GGUF','MLX/HF')]
    def score(m):
        name=m['name'].lower()
        coding=any(word in name for word in ('coder','code','devstral'))
        instruction=any(word in name for word in ('instruct','chat'))
        size=m.get('bytes') or 0
        if role=='chat':
            return (instruction, not coding, -size)
        if role=='researcher':
            return ('research' in name or 'web' in name, instruction, -size)
        return (coding, instruction, size if role in ('architect','reviewer') else -size)
    return max(candidates,key=score)['id'] if candidates else None
