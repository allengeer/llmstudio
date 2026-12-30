"""Ordered, UTF-8-safe context windows with verifiable source coverage."""
import hashlib


def _safe_end(raw,start,end):
    end=min(len(raw),max(start,end))
    while end>start and end<len(raw) and raw[end]&0xC0==0x80:end-=1
    return end


def _safe_start(raw,start):
    start=max(0,min(len(raw),start))
    while start>0 and start<len(raw) and raw[start]&0xC0==0x80:start-=1
    return start


def _next_codepoint(raw,start):
    end=start+1
    while end<len(raw) and raw[end]&0xC0==0x80:end+=1
    return end


def build_windows(text,token_budget,token_count=None,overlap_bytes=0,preferred_line_fraction=0.45):
    """Split text into bounded windows, preferring line boundaries when they fit.

    ``token_count`` measures the full per-window prompt payload, including any
    caller-provided system text or header. Without it, one UTF-8 byte is
    budgeted per token, a conservative upper bound. Only a current window and
    its overlap are decoded during splitting, avoiding a per-code-point index.
    """
    if not isinstance(text,str):raise TypeError('Source text must be Unicode text.')
    budget=max(1,int(token_budget));raw=text.encode('utf-8');digest=hashlib.sha256(raw).hexdigest()
    if not raw:return {'source_bytes':0,'source_sha256':digest,'windows':[],'coverage':{'complete':True,'covered_bytes':0,'source_bytes':0,'gaps':[],'ranges':[]}}
    overlap=max(0,int(overlap_bytes));target_bytes=budget*4 if token_count else budget
    windows=[];core_start=0;line_at_core=1

    def measure(start,end):
        value=raw[start:end].decode('utf-8')
        return int(token_count(value)) if token_count else end-start

    while core_start<len(raw):
        limit=min(len(raw),core_start+target_bytes)
        end=_safe_end(raw,core_start,limit)
        if end<len(raw):
            newline=raw.rfind(b'\n',core_start,end)
            if newline>=core_start and newline+1-core_start>=int(target_bytes*preferred_line_fraction):end=newline+1
        if end<=core_start:end=_next_codepoint(raw,core_start)
        count=measure(core_start,end)
        if count>budget:
            low=core_start+1;high=end;best=None
            while low<=high:
                candidate=_safe_end(raw,core_start,(low+high)//2)
                if candidate<low:
                    low=_next_codepoint(raw,candidate);continue
                if measure(core_start,candidate)<=budget:best=candidate;low=_next_codepoint(raw,candidate)
                else:high=candidate-1
            if best is None:raise ValueError('The active context budget cannot fit one Unicode code point plus source-analysis instructions.')
            end=best
        actual_start=core_start
        if windows and overlap:
            actual_start=_safe_start(raw,max(0,core_start-overlap))
            while actual_start<core_start and measure(actual_start,end)>budget:actual_start=_next_codepoint(raw,actual_start)
        value=raw[actual_start:end].decode('utf-8');token_total=measure(actual_start,end)
        line_at_end=line_at_core+raw[core_start:end].count(b'\n')
        line_start=line_at_end-raw[actual_start:end].count(b'\n')
        line_end=line_start+raw[actual_start:end].count(b'\n')-(1 if raw[end-1:end]==b'\n' else 0)
        windows.append({'index':len(windows),'start':actual_start,'end':end,'line_start':line_start,'line_end':max(line_start,line_end),'token_count':token_total,'sha256':hashlib.sha256(raw[actual_start:end]).hexdigest(),'text':value})
        core_start=end;line_at_core=line_at_end
    return {'source_bytes':len(raw),'source_sha256':digest,'windows':windows,'coverage':coverage_report(windows,len(raw))}


def coverage_report(windows,source_bytes):
    cursor=0;gaps=[];ranges=[]
    for item in windows:
        start=int(item['start']);end=int(item['end'])
        if start>cursor:gaps.append({'start':cursor,'end':start})
        if end<start:raise ValueError('Window end precedes its start.')
        cursor=max(cursor,end);ranges.append([start,end])
    complete=(not gaps and cursor==int(source_bytes) and (int(source_bytes)==0 or bool(windows)))
    return {'complete':complete,'covered_bytes':cursor,'source_bytes':int(source_bytes),'gaps':gaps,'ranges':ranges}
