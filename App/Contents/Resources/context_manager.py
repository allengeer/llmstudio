"""Shared, conservative prompt budgeting for local inference requests."""
from dataclasses import dataclass
import json, urllib.request, re, hashlib

@dataclass
class ContextPlan:
    messages: list
    capacity: int
    input_tokens: int
    output_reserve: int
    estimator: str
    omitted_messages: int
    config_revision: str = ''

def automatic_temperature(messages, configured=0.35):
    """Choose a conservative sampling value from the user's current task."""
    text=' '.join(str(m.get('content','')) for m in messages[-3:]).lower()
    if re.search(r'\b(write|implement|edit|patch|fix|refactor|generate code|create a function)\b',text):
        return 0.2,'code-change'
    if re.search(r'\b(analy[sz]e|explain|summari[sz]e|compare|review|extract|document)\b',text):
        return 0.25,'analysis'
    if re.search(r'\b(ideas|brainstorm|story|creative|poem|fiction|design concepts)\b',text):
        return 0.75,'creative'
    return min(0.55,max(0.3,float(configured))),'conversation'

def config_revision(messages, capacity, output_reserve, estimator):
    canonical=json.dumps({'messages':messages,'capacity':capacity,'output_reserve':output_reserve,'estimator':estimator},ensure_ascii=False,sort_keys=True,separators=(',',':'))
    return hashlib.sha256(canonical.encode()).hexdigest()

def _token_count(messages, endpoint=None, model=None, token=None, timeout=4):
    if endpoint:
        base=endpoint.rstrip('/')
        # OpenAI-compatible chat URLs end in /v1, while llama.cpp's native
        # tokenizer route is mounted at the server root.
        if base.endswith('/v1'): base=base[:-3].rstrip('/')
        template_url=base+'/apply-template'; url=base+'/tokenize'
        try:
            headers={'Content-Type':'application/json'}
            if token: headers['Authorization']='Bearer '+token
            template_req=urllib.request.Request(template_url,json.dumps({'messages':messages},ensure_ascii=False).encode(),headers)
            with urllib.request.urlopen(template_req,timeout=timeout) as r: rendered=json.load(r).get('prompt')
            if not isinstance(rendered,str): raise ValueError('Runtime did not return a rendered chat template.')
            body=json.dumps({'content':rendered,'add_special':False},ensure_ascii=False).encode()
            req=urllib.request.Request(url,body,headers)
            with urllib.request.urlopen(req,timeout=timeout) as r: data=json.load(r)
            tokens=data.get('tokens')
            if isinstance(tokens,list): return len(tokens),'runtime tokenizer + rendered chat template'
        except Exception: pass
        try:
            headers={'Content-Type':'application/json'}
            if token: headers['Authorization']='Bearer '+token
            body=json.dumps({'content':json.dumps(messages,ensure_ascii=False,separators=(',',':')),'add_special':True},ensure_ascii=False).encode()
            req=urllib.request.Request(url,body,headers)
            with urllib.request.urlopen(req,timeout=timeout) as r: data=json.load(r)
            tokens=data.get('tokens')
            if isinstance(tokens,list): return len(tokens),'runtime tokenizer on serialized messages'
        except Exception: pass
    # Conservative estimate for multilingual/code input. This is deliberately
    # labeled and never presented as tokenizer output.
    text=json.dumps(messages,ensure_ascii=False,separators=(',',':'))
    return max(1,(len(text.encode('utf-8'))+2)//3),'conservative UTF-8 estimate'

def input_budget(context, output_reserve, overhead=256, safety=0.12):
    capacity=max(512,int(context));reserve=min(max(64,int(output_reserve)),capacity//2)
    return max(128,int((capacity-reserve-overhead)*(1-safety)))

def plan(messages, context, output_reserve, endpoint=None, model=None, token=None, overhead=256, safety=0.12):
    capacity=max(512,int(context)); reserve=min(max(64,int(output_reserve)),capacity//2)
    budget=input_budget(capacity,reserve,overhead,safety)
    kept=list(messages); omitted=0
    n,kind=_token_count(kept,endpoint,model,token)
    # Keep system instructions and the newest user intent. Remove older whole
    # exchanges only. Never slice a message or separate an adjacent tool pair.
    while n>budget and len(kept)>2:
        idx=1
        if kept[idx].get('role')=='assistant' and idx+1<len(kept): idx+=1
        del kept[idx]; omitted+=1
        n,kind=_token_count(kept,endpoint,model,token)
    if n>budget:
        raise ValueError(f'Current intent and instructions require about {n} tokens, above the active input budget of {budget}. Attach the input as a source or increase the allocated context.')
    return ContextPlan(kept,capacity,n,reserve,kind,omitted,config_revision(kept,capacity,reserve,kind))
