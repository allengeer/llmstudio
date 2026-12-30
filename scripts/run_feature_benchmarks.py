#!/usr/bin/env python3
"""Run Chat, Agent, and Code feature cases and score them with Apple Intelligence."""
import argparse
import json
import os
import subprocess
import sys
import tempfile
import time
import urllib.error
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
SOURCE_RESOURCES = ROOT / 'App' / 'Contents' / 'Resources'
sys.path.insert(0, str(SOURCE_RESOURCES))
from benchmark_report import app_metadata, record_run
from feature_judge import judge_case
from intelligence import apple


def post(base, token, route, payload=None, timeout=900):
    request = Request(base + '/api/' + route, json.dumps(payload or {}, ensure_ascii=False).encode(),
                      {'Content-Type': 'application/json', 'X-Studio-Token': token})
    try:
        with urlopen(request, timeout=timeout) as response:
            return json.load(response)
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode('utf-8', 'replace')
        raise RuntimeError(f'{route} returned HTTP {exc.code}: {detail}') from exc


def stream_chat(base, token, payload, timeout=900):
    request = Request(base + '/api/chat', json.dumps(payload, ensure_ascii=False).encode(),
                      {'Content-Type': 'application/json', 'X-Studio-Token': token})
    events = []
    with urlopen(request, timeout=timeout) as response:
        for line in response:
            try:
                event = json.loads(line)
            except (ValueError, UnicodeDecodeError):
                continue
            if isinstance(event, dict):
                events.append(event)
    return events


def ordered_subsequence(actual, expected):
    position = 0
    for item in actual:
        if position < len(expected) and item == expected[position]:
            position += 1
    return position == len(expected)


def deterministic_checks(case, response, events):
    evidence = case.get('required_evidence') or []
    normalized = str(response).casefold()
    matched = [item for item in evidence if item.casefold() in normalized]
    actions = [event.get('action') for event in events if event.get('type') == 'tool']
    required_actions = case.get('required_tool_sequence') or []
    changes = [event.get('path') for event in events if event.get('type') == 'change']
    return {
        'evidence_recall': round(len(matched) / len(evidence), 4) if evidence else None,
        'matched_evidence': matched,
        'missing_evidence': [item for item in evidence if item not in matched],
        'required_tool_sequence': required_actions,
        'observed_tool_actions': actions,
        'tool_sequence_pass': ordered_subsequence(actions, required_actions),
        'required_changes': case.get('required_changes') or [],
        'observed_changes': changes,
        'required_changes_pass': all(item in changes for item in (case.get('required_changes') or [])),
    }


def materialize_files(project, files):
    for relative, content in (files or {}).items():
        path = (project / relative).resolve()
        if project.resolve() not in path.parents:
            raise ValueError(f'Benchmark fixture path escapes its workspace: {relative}')
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(str(content), encoding='utf-8')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', default=os.environ.get('STUDIO_MODEL_ROOT', str(Path.home() / 'Models')))
    parser.add_argument('--model', help='Pin one model for every feature. By default use Studio role routing.')
    parser.add_argument('--case', action='append', help='Run only this case ID. Repeat to select several cases.')
    parser.add_argument('--report-dir', default=str(ROOT))
    parser.add_argument('--include-team', action='store_true', help='Run the expensive multi-role Agent team case.')
    parser.add_argument('--timeout', type=int, default=900)
    args = parser.parse_args()

    manifest = json.loads((ROOT / 'tests' / 'fixtures' / 'feature_quality_benchmarks.json').read_text(encoding='utf-8'))
    cases = manifest['cases']
    if args.case:
        selected = set(args.case)
        unknown = selected - {case['id'] for case in cases}
        if unknown:
            parser.error('Unknown case IDs: ' + ', '.join(sorted(unknown)))
        cases = [case for case in cases if case['id'] in selected]

    metadata = app_metadata()
    built = ROOT / 'build' / 'LLM Coding Studio.app' / 'Contents' / 'Resources' / 'studio.py'
    engine_path = built if built.is_file() else SOURCE_RESOURCES / 'studio.py'
    temp = tempfile.TemporaryDirectory(prefix='llm-studio-feature-bench-')
    env = os.environ.copy()
    env.update(STUDIO_DATA=temp.name, PYTHONDONTWRITEBYTECODE='1', STUDIO_MODEL_SCAN_TIMEOUT='60')
    helper = ROOT / 'build' / 'LLM Coding Studio.app' / 'Contents' / 'MacOS' / 'StudioIntelligence'
    if helper.is_file():
        env['STUDIO_INTELLIGENCE'] = str(helper)
        os.environ['STUDIO_INTELLIGENCE'] = str(helper)
    process = subprocess.Popen([sys.executable, str(engine_path), '--port', '0', '--no-browser'], cwd=temp.name,
                               env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    run_cases = []
    base = token = None
    try:
        line = process.stdout.readline().strip()
        if '#' not in line:
            raise RuntimeError('Studio engine did not return an authenticated local API address.')
        base, token = line.split('#', 1)
        post(base, token, 'config', {'root': args.root})
        inventory = post(base, token, 'models', {'refresh': True}, timeout=60)
        deadline = time.monotonic() + 90
        while inventory.get('scanning') and time.monotonic() < deadline:
            time.sleep(.5)
            inventory = post(base, token, 'models', timeout=60)
        if inventory.get('scan_error'):
            raise RuntimeError('Model inventory failed: ' + inventory['scan_error'])
        available = inventory.get('models') or []
        roles = inventory.get('roles') or {}
        fallback = next((model['id'] for model in available if model.get('kind') in ('GGUF', 'MLX/HF')), None)
        if not fallback and not args.model:
            raise RuntimeError('No local inference model was discovered.')
        pinned = next((model['id'] for model in available if args.model and (model.get('id') == args.model or model.get('name') == args.model)), None)
        if args.model and not pinned:
            raise RuntimeError(f'Model {args.model!r} is not in the discovered inventory.')
        by_id = {model['id']: model for model in available}
        model_for_role = lambda role: (pinned if pinned else roles.get(role)) or fallback
        judge_status = apple()
        report_root = Path(args.report_dir).expanduser().resolve()

        for case_index, case in enumerate(cases, 1):
            if case.get('options', {}).get('team') and not args.include_team:
                run_cases.append({'case_id': case['id'], 'feature': case['feature'], 'model_name': 'multi-role team',
                                  'judge': {'status': 'skipped', 'reason': 'Pass --include-team to run the multi-role team case.'},
                                  'response': '', 'elapsed_seconds': 0, 'tool_actions': []})
                continue
            project = Path(temp.name) / 'projects' / case['id']
            project.mkdir(parents=True, exist_ok=True)
            materialize_files(project, case.get('files'))
            post(base, token, 'config', {'workspace': str(project)})
            mode = case['mode']
            role = case.get('role', {'chat':'chat','agent':'tester','coding':'developer'}.get(mode, 'chat'))
            model_id = model_for_role('tester' if role == 'team' else role)
            model_info = by_id.get(model_id, {})
            all_events = []
            responses = []
            attachments = []
            for index, attachment in enumerate(case.get('attachments', [])):
                source = Path(temp.name) / 'attachments' / case['id'] / attachment['name']
                source.parent.mkdir(parents=True, exist_ok=True)
                source.write_text(attachment['content'], encoding='utf-8')
                attachments.append(post(base, token, 'ingest-file', {'path': str(source)}))

            turns = case.get('turns') or [{'prompt': case.get('prompt', ''), 'options': case.get('options', {}),
                                            'required_evidence': case.get('required_evidence', []),
                                            'required_tool_sequence': case.get('required_tool_sequence', []),
                                            'required_changes': case.get('required_changes', [])}]
            case_started = time.monotonic()
            for turn_index, turn in enumerate(turns):
                if turn_index and case.get('turns'):
                    current = post(base, token, 'session')['histories'].get(mode, [])
                    messages = [*current, {'role': 'user', 'content': turn['prompt']}]
                else:
                    messages = case.get('messages') or [{'role': 'user', 'content': turn['prompt']}]
                options = {'auto_route': not bool(args.model), **turn.get('options', {})}
                body = {'mode': mode, 'model': model_id, 'messages': messages, 'options': options,
                        'steps': 30, 'attachments': [{'id': item['id']} for item in attachments] if turn_index == 0 else []}
                if mode == 'coding' and case.get('files'):
                    relative, content = next(iter(case['files'].items()))
                    body['file'] = {'path': relative, 'content': str(content), 'offset': 0, 'end': len(str(content).encode()),
                                    'size': len(str(content).encode()), 'dirty': False}
                start = time.monotonic()
                events = stream_chat(base, token, body, timeout=args.timeout)
                elapsed = time.monotonic() - start
                all_events.extend(events)
                text = ''.join(event.get('text', '') for event in events if event.get('type') == 'delta')
                proposal_text = '\n'.join(json.dumps(event.get('proposal', {}), ensure_ascii=False) for event in events if event.get('type') == 'proposal')
                responses.append(text + ('\n' + proposal_text if proposal_text else ''))

            response = '\n\n'.join(responses)
            judge_case_definition = {**case}
            if case.get('turns'):
                final_turn = case['turns'][-1]
                judge_case_definition['prompt'] = final_turn['prompt']
                judge_case_definition['required_evidence'] = final_turn.get('required_evidence', [])
                judge_case_definition['required_tool_sequence'] = final_turn.get('required_tool_sequence', [])
                judge_case_definition['required_changes'] = final_turn.get('required_changes', [])
            actual_model = post(base, token, 'dashboard').get('last_generation', {}).get('model') or model_info.get('name', model_id)
            judge = judge_case(judge_case_definition, response, all_events, actual_model, judge=apple)
            deterministic = deterministic_checks(judge_case_definition, response, all_events)
            stats = post(base, token, 'dashboard').get('last_generation', {}) if mode == 'chat' and not attachments else {}
            run_cases.append({'case_id': case['id'], 'feature': case['feature'], 'role': role,
                              'model_id': model_id, 'model_name': actual_model, 'judge': judge,
                              'deterministic_checks': deterministic, 'response': response[:24000],
                              'tool_actions': [event.get('action') for event in all_events if event.get('type') == 'tool'],
                              'elapsed_seconds': round(time.monotonic() - case_started, 3),
                              'first_token_seconds': stats.get('first_token_seconds'),
                              'completion_tokens': stats.get('tokens'), 'tokens_per_second': stats.get('tokens_per_second'),
                              'judge_available_at_start': bool(judge_status.get('available'))})
            print(f"[{case_index}/{len(cases)}] {case['id']} {case['feature']} {actual_model} {judge.get('status')} {judge.get('total','')} ")

        run = {'version': metadata['version'], 'build': metadata['build'],
               'timestamp': datetime.now(timezone.utc).strftime('%Y-%m-%dT%H:%M:%SZ'),
               'routing': 'pinned model' if args.model else 'Studio feature role routing',
               'role_models': {role: by_id.get(model_id, {}).get('name', model_id) for role, model_id in roles.items()},
               'judge': 'Apple Intelligence', 'judge_available_at_start': bool(judge_status.get('available')),
               'cases': run_cases}
        report_path = record_run(report_root, run)
        scored = [case for case in run_cases if case.get('judge', {}).get('status') == 'scored']
        passed = sum(bool(case['judge'].get('passed')) for case in scored)
        print(f'Recorded {len(run_cases)} feature cases, {passed}/{len(scored)} judged passes. Report: {report_path}')
        print(json.dumps({'version': metadata['version'], 'build': metadata['build'], 'routing': run['routing'],
                          'role_models': run['role_models'], 'scored_cases': len(scored), 'passed_cases': passed,
                          'unscored_cases': sum(c.get('judge', {}).get('status') != 'scored' for c in run_cases)}, indent=2))
        return 0 if scored and len(scored) == len(run_cases) else 2
    finally:
        try:
            if base and token: post(base, token, 'stop', timeout=10)
        except Exception:
            pass
        process.terminate()
        try:
            process.wait(timeout=10)
        except subprocess.TimeoutExpired:
            process.kill()
            process.wait()
        temp.cleanup()


if __name__ == '__main__':
    raise SystemExit(main())
