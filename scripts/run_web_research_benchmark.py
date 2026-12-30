#!/usr/bin/env python3
"""Run LLM Studio Agent web-research cases and save judged response summaries."""
import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / 'App' / 'Contents' / 'Resources'
sys.path.insert(0, str(RESOURCES))
from benchmark_report import app_metadata
from intelligence import apple
from web_research_judge import judge_case

MANIFEST = ROOT / 'tests' / 'fixtures' / 'web_research_benchmark' / 'benchmark.json'


def post(base, token, route, payload=None, timeout=900):
    request = Request(base + '/api/' + route,
                      json.dumps(payload or {}, ensure_ascii=False).encode(),
                      {'Content-Type': 'application/json', 'X-Studio-Token': token})
    try:
        with urlopen(request, timeout=timeout) as response:
            return json.load(response)
    except urllib.error.HTTPError as exc:
        raise RuntimeError(f'{route} returned HTTP {exc.code}: {exc.read().decode("utf-8", "replace")}') from exc


def stream_chat(base, token, payload, timeout):
    request = Request(base + '/api/chat', json.dumps(payload, ensure_ascii=False).encode(),
                      {'Content-Type': 'application/json', 'X-Studio-Token': token})
    events = []
    with urlopen(request, timeout=timeout) as response:
        for raw in response:
            try: event = json.loads(raw)
            except (ValueError, UnicodeDecodeError): continue
            if isinstance(event, dict): events.append(event)
    return events


def summarize_markdown(run):
    cases = run['cases']
    scored = [c for c in cases if c.get('evaluation', {}).get('status') == 'scored']
    lines = [f"# Web research run {run['run_id']}", '',
             f"- App version/build: {run['app']['version']} / {run['app']['build']}",
             f"- Model: {run.get('model_name') or run.get('model_id') or 'role-routed'}",
             f"- Started: {run['timestamp']}",
             f"- Cases: {len(cases)} run, {len(scored)} scored", '']
    if scored:
        lines += [f"- Mean quality score: {sum(c['evaluation']['score'] for c in scored)/len(scored):.1f}/100", '']
    lines += ['| Case | Level | Score | Domains | Fetches | Summary |', '| --- | ---: | ---: | ---: | ---: | --- |']
    for c in cases:
        ev = c.get('evaluation', {})
        checks = ev.get('deterministic_checks', {})
        score = str(ev.get('score')) if ev.get('status') == 'scored' else 'unscored'
        summary = re.sub(r'\s+', ' ', ev.get('summary') or ev.get('reason') or 'No grader summary.')
        summary = summary.replace('|','\\|')[:240]
        lines.append(f"| {c['case_id']} | {c['level']} | {score} | {checks.get('observed_unique_domains','—')}/{checks.get('minimum_unique_domains','—')} | {checks.get('observed_complete_fetches','—')}/{checks.get('minimum_complete_fetches','—')} | {summary} |")
    lines += ['', '## Response summaries', '']
    for c in cases:
        ev = c.get('evaluation', {})
        lines += [f"### {c['case_id']} · Level {c['level']}", '',
                  ev.get('summary') or ev.get('reason') or 'No grader summary available.', '',
                  '**Candidate response excerpt**', '',
                  '```text', (c.get('response') or '(empty response)')[:1800].replace('```','~~~'), '```', '']
    lines += ['## Notes', '', 'Scores reflect the captured tool trace and answer under the saved case rubric. Latency and token telemetry are recorded separately. Unscored cases need a working judge and can be rescored from the raw run artifact.', '']
    return '\n'.join(lines)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--root', default=os.environ.get('STUDIO_MODEL_ROOT', str(Path.home() / 'Models')), help='Model search root used by Studio')
    p.add_argument('--model', help='Pin one discovered local model')
    p.add_argument('--case', action='append', help='Select case ID, repeatable')
    p.add_argument('--level', type=int, choices=range(1,6), help='Run all five cases for one level')
    p.add_argument('--limit', type=int, help='Run the first N selected cases')
    p.add_argument('--timeout', type=int, default=900, help='Per-case Agent request timeout in seconds')
    p.add_argument('--report-dir', default=str(ROOT / 'benchmark_runs' / 'web_research'), help='Run artifact directory')
    p.add_argument('--no-judge', action='store_true', help='Save outputs and traces without calling Apple Intelligence')
    args = p.parse_args()

    manifest = json.loads(MANIFEST.read_text(encoding='utf-8'))
    cases = manifest['cases']
    if args.case:
        wanted = set(args.case)
        unknown = wanted - {c['case_id'] for c in cases}
        if unknown: p.error('Unknown case ID(s): ' + ', '.join(sorted(unknown)))
        cases = [c for c in cases if c['case_id'] in wanted]
    if args.level:
        cases = [c for c in cases if c['level'] == args.level]
    if args.limit is not None:
        cases = cases[:max(0,args.limit)]
    if not cases: p.error('No benchmark cases selected.')

    metadata = app_metadata()
    built = ROOT / 'build' / 'LLM Coding Studio.app' / 'Contents' / 'Resources' / 'studio.py'
    engine = built if built.is_file() else RESOURCES / 'studio.py'
    temp = tempfile.TemporaryDirectory(prefix='llm-studio-web-research-')
    env = os.environ.copy()
    env.update(STUDIO_DATA=temp.name, PYTHONDONTWRITEBYTECODE='1', STUDIO_MODEL_SCAN_TIMEOUT='60')
    helper = ROOT / 'build' / 'LLM Coding Studio.app' / 'Contents' / 'MacOS' / 'StudioIntelligence'
    if helper.is_file(): env['STUDIO_INTELLIGENCE'] = str(helper)
    proc = subprocess.Popen([sys.executable, str(engine), '--port', '0', '--no-browser'], cwd=temp.name,
                            env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    base = token = None
    try:
        line = proc.stdout.readline().strip()
        if '#' not in line: raise RuntimeError(f'Studio engine failed to start: {line}')
        base, token = line.split('#',1)
        post(base,token,'config',{'root':args.root})
        inventory = post(base,token,'models',{'refresh':True},timeout=60)
        deadline = time.monotonic()+120
        while inventory.get('scanning') and time.monotonic()<deadline:
            time.sleep(.5); inventory=post(base,token,'models',timeout=60)
        if inventory.get('scan_error'): raise RuntimeError('Model scan failed: '+inventory['scan_error'])
        available = inventory.get('models') or []
        roles = inventory.get('roles') or {}
        model_id = None
        if args.model:
            model = next((m for m in available if m.get('id')==args.model or m.get('name')==args.model),None)
            if not model: raise RuntimeError(f'Model {args.model!r} not found in inventory.')
            model_id=model['id']
        else:
            model_id=roles.get('tester') or next((m['id'] for m in available if m.get('kind') in ('GGUF','MLX/HF')),None)
            if not model_id: raise RuntimeError('No local model found. Pass --model or configure a local model root.')
        model_info=next((m for m in available if m.get('id')==model_id),{})
        judge_available = False if args.no_judge else bool(apple().get('available'))
        run_id=datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%SZ')+'-'+str(os.getpid())
        run_dir=Path(args.report_dir).expanduser().resolve()/run_id
        run_dir.mkdir(parents=True,exist_ok=False)
        outputs=[]
        for index,case in enumerate(cases,1):
            workspace=Path(temp.name)/'projects'/case['case_id']
            workspace.mkdir(parents=True,exist_ok=True)
            post(base,token,'config',{'workspace':str(workspace)})
            prompt=case['input']['messages'][-1]['content']
            body={'mode':'agent','model':model_id,'messages':[{'role':'user','content':prompt}],
                  'options':{'web':True,'terminal':False,'write':False,'team':False},
                  'steps':int(case['protocol'].get('max_agent_steps',24))}
            started=time.monotonic()
            try:
                events=stream_chat(base,token,body,timeout=max(args.timeout,int(case['protocol'].get('timeout_seconds') or 0)))
                model_elapsed=round(time.monotonic()-started,3)
                error=next((e.get('text') for e in events if e.get('type')=='error'),None)
                response=''.join(str(e.get('text','')) for e in events if e.get('type')=='delta')
                evaluation=({'status':'unscored','reason':'--no-judge specified'} if args.no_judge else
                            judge_case(case,response,events,model_info.get('name',model_id)))
                record={'case_id':case['case_id'],'level':case['level'],'task':prompt,'response':response,
                        'events':events,'evaluation':evaluation,'error':error,
                        'model_elapsed_seconds':model_elapsed}
            except Exception as exc:
                record={'case_id':case['case_id'],'level':case['level'],'task':prompt,'response':'','events':[],
                        'evaluation':{'status':'unscored','reason':'case execution failed'},'error':str(exc),
                        'model_elapsed_seconds':round(time.monotonic()-started,3)}
            outputs.append(record)
            (run_dir/(case['case_id']+'.json')).write_text(json.dumps(record,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
            ev=record['evaluation']; checks=ev.get('deterministic_checks',{})
            print(f"[{index}/{len(cases)}] {case['case_id']} score={ev.get('score','—')} sites={checks.get('observed_unique_domains','—')}/{checks.get('minimum_unique_domains','—')} fetches={checks.get('observed_complete_fetches','—')}/{checks.get('minimum_complete_fetches','—')}",flush=True)
        run={'run_id':run_id,'benchmark_id':manifest['metadata']['benchmark_id'],
             'timestamp':datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
             'app':metadata,'model_id':model_id,'model_name':model_info.get('name',model_id),
             'judge':'Apple Intelligence' if not args.no_judge else None,
             'cases':outputs}
        (run_dir/'run.json').write_text(json.dumps(run,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
        (run_dir/'summary.md').write_text(summarize_markdown(run),encoding='utf-8')
        scored=[c for c in outputs if c['evaluation'].get('status')=='scored']
        print(f"Saved {len(outputs)} cases; {len(scored)} scored.\nSummary: {run_dir/'summary.md'}")
        return 0 if len(scored)==len(outputs) else 2
    finally:
        if base and token:
            try: post(base,token,'stop',timeout=10)
            except Exception: pass
        proc.terminate()
        try: proc.wait(timeout=10)
        except subprocess.TimeoutExpired: proc.kill(); proc.wait(timeout=5)
        temp.cleanup()

if __name__=='__main__':
    raise SystemExit(main())
