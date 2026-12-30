"""Thread-safe live runtime evidence; never infer GPU usage from a requested layer count."""
import os, re, subprocess, threading, time
from collections import deque
from pathlib import Path

_device_cache={}
def metal_devices(output):
    return list(dict.fromkeys(re.findall(r"(?im)^\s*((?:Metal|MTL)\d*)\s*:",output)))

def probe_devices(exe):
    try:
        key=(exe,os.stat(exe).st_mtime_ns)
        if key not in _device_cache:
            p=subprocess.run([exe,'--list-devices'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=15, text=True, errors='replace')
            _device_cache[key]={'ok':p.returncode==0,'output':p.stdout[-4000:]}
        return _device_cache[key]
    except (OSError,subprocess.TimeoutExpired) as e:
        return {'ok':False,'output':str(e)}

class RuntimeFeedback:
    def __init__(self,path):
        self.path=Path(path); self.lock=threading.RLock(); self.idle()
    def idle(self):
        with self.lock:
            self.begin(None,None,None,'No model loaded'); self.phase='idle'
    def begin(self,model,kind,requested,message):
        with self.lock:
            self.model=model; self.kind=kind; self.requested=requested; self.message=message; self.phase='preparing'; self.started=time.monotonic(); self.phase_at=self.started; self.offset=0; self.partial=''; self.reading=False; self.lines=deque(maxlen=30); self.layers=None; self.metal_seen=False; self.metal_buffer=False; self.device_probe={}; self.load_seconds=None; self.exit_code=None
    def stage(self,phase,message):
        with self.lock:
            if self.phase!=phase: self.phase_at=time.monotonic()
            self.phase=phase; self.message=message
            if phase in ('loaded','failed','cancelled'): self.load_seconds=round(time.monotonic()-self.started,1)
    def devices(self,result):
        with self.lock: self.device_probe=result
    def start_log(self):
        with self.lock: self.reading=True
    def _line(self,line):
        line=line.strip()
        if not line:return
        m=re.search(r'offloaded\s+(\d+)\s*/\s*(\d+)\s+layers\s+to\s+GPU',line,re.I)
        if m:self.layers=(int(m[1]),int(m[2]))
        if re.search(r'ggml_(?:backend_)?metal|\b(?:Metal|MTL)\d*\s*(?:GPU|device|:)|using device (?:Metal|MTL)|\b(?:Metal|MTL)\d*(?:_\w+)?\s+(?:model|compute|KV|buffer)',line,re.I):self.metal_seen=True
        if re.search(r'\b(?:Metal|MTL)\d*(?:_\w+)?\s+model buffer size\s*=\s*[1-9]',line,re.I):self.metal_buffer=True
        if self.phase=='loading':
            if re.search(r'load_model: loading model|llama_model_loader|load:.*token',line,re.I):self.message='Reading GGUF metadata and tokenizer'
            if re.search(r'load_tensors|loading model tensors|offload',line,re.I): self.message='Loading model tensors / offloading layers'
            if re.search(r'\bKV\b.*(?:buffer|cache)|llama_kv_cache|llama_context',line,re.I):self.message='Allocating context and KV cache'
            if re.search(r'warm.?up|warming up',line,re.I):self.message='Warming up inference engine'
        # Health probes can fill the log and hide useful information.
        if not re.search(r'GET /(?:v1/)?(?:health|models)\b|request: GET.*(?:health|models)',line,re.I):self.lines.append(line[-500:])
    def snapshot(self):
        with self.lock:
            if self.reading:
                try:
                    with self.path.open('rb') as f:
                        f.seek(self.offset); data=f.read(2*1024*1024); self.offset=f.tell()
                    chunks=(self.partial+data.decode('utf-8','replace')).split('\n'); self.partial=chunks.pop()[-4000:]
                    for line in chunks:self._line(line)
                except OSError:pass
            probe_metal=bool(self.device_probe.get('ok') and metal_devices(self.device_probe.get('output','')))
            if self.kind=='GGUF':
                if self.layers and self.layers[0]>0 and (self.metal_buffer or self.metal_seen or probe_metal): metal='Metal offload reported'
                elif self.layers and self.layers[0]==0:metal='0 GPU layers offloaded'
                elif self.metal_buffer:metal='Metal model buffer allocated; layer count pending'
                elif probe_metal or self.metal_seen:metal='Metal detected; offload not yet confirmed'
                elif self.requested==0:metal='GPU layer request is zero'
                elif self.device_probe.get('ok'):metal='Metal not listed by runtime'
                else:metal='Awaiting runtime evidence'
            elif self.kind=='MLX/HF':metal='MLX manages device allocation'
            elif self.kind=='API':metal='External runtime; not observable'
            elif self.kind=='GPU Pipeline':metal='Shared GPU Pipeline scheduler manages model residency and device allocation'
            elif self.kind=='Apple':metal='Apple-managed inference'
            else:metal='No managed runtime'
            return {'phase':self.phase,'message':self.message,'model':self.model,'kind':self.kind,'elapsed':round(time.monotonic()-self.phase_at,1),'load_elapsed':round(time.monotonic()-self.started,1) if self.phase in ('preparing','probing','loading') else self.load_seconds,'exit_code':self.exit_code,'requested_layers':self.requested,'offloaded_layers':f'{self.layers[0]}/{self.layers[1]}' if self.layers else None,'metal_status':metal,'device_probe':self.device_probe,'log':list(self.lines)+([self.partial[-500:]] if self.partial else [])}
