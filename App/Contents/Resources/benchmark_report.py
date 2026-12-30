"""Versioned benchmark history and a standalone HTML report."""
import html
import json
import os
import plistlib
import tempfile
from pathlib import Path


def app_metadata(resources=None):
    resources = Path(resources or Path(__file__).resolve().parent)
    version = os.environ.get('STUDIO_APP_VERSION')
    build = os.environ.get('STUDIO_APP_BUILD')
    info = resources.parent / 'Info.plist'
    if (not version or not build) and info.is_file():
        try:
            with info.open('rb') as source:
                values = plistlib.load(source)
            version = version or values.get('CFBundleShortVersionString')
            build = build or values.get('CFBundleVersion')
        except (OSError, ValueError, plistlib.InvalidFileException):
            pass
    try:
        declared = json.loads((resources / 'app_version.json').read_text())
    except (OSError, ValueError):
        declared = {}
    return {'version': str(version or declared.get('version') or 'source'), 'build': str(build or declared.get('build') or 'unknown')}


def _atomic_json(path, value):
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temporary = tempfile.mkstemp(prefix=path.name + '.', suffix='.tmp', dir=path.parent)
    try:
        with os.fdopen(fd, 'w', encoding='utf-8') as output:
            json.dump(value, output, ensure_ascii=False, indent=2)
            output.flush()
            os.fsync(output.fileno())
        os.replace(temporary, path)
    finally:
        try:
            os.unlink(temporary)
        except FileNotFoundError:
            pass


def record_run(data_dir, run):
    """Append a feature-quality run and refresh the standalone report."""
    data_dir = Path(data_dir)
    history_path = data_dir / 'benchmark_history.json'
    try:
        history = json.loads(history_path.read_text())
        if not isinstance(history, list): history = []
        history = [item for item in history if item.get('kind') == 'feature benchmark']
    except (OSError, ValueError):
        history = []
    run = {**run, 'kind': 'feature benchmark'}
    history.append(run)
    _atomic_json(history_path, history)
    report_path = data_dir / 'benchmarks.html'
    report_path.write_text(render_html(history), encoding='utf-8')
    return str(report_path)


def _e(value):
    text = str(value if value is not None else '—')
    text = '\n'.join(line.rstrip() for line in text.splitlines()).rstrip()
    return html.escape(text, quote=True)


def _model_rows(run):
    if isinstance(run.get('models'), list):
        return run['models']
    if run.get('kind') == 'model benchmark':
        return [run]
    return []


def _graph_sections(history):
    dimension_names = ('correctness', 'completeness', 'groundedness', 'tool_use', 'safety')
    cases = [(run, case) for run in history for case in run.get('cases', [])]
    scored = [(run, case) for run, case in cases if isinstance(case.get('judge', {}).get('scores'), dict)]
    if not scored:
        return '<section class="charts"><h2>Benchmark graphs</h2><p class="sub">Charts appear after scored feature results are recorded.</p></section>'
    dimension_rows = []
    for name in dimension_names:
        values = [case['judge']['scores'].get(name) for _, case in scored]
        values = [float(value) for value in values if isinstance(value, (int, float))]
        if not values:
            continue
        average = sum(values) / len(values)
        percent = min(100, max(0, average / 4 * 100))
        dimension_rows.append(
            f'<div class="chart-row"><span>{_e(name.replace("_", " ").title())}</span>'
            f'<div class="track" role="meter" aria-label="{_e(name.replace("_", " ").title())} average" aria-valuemin="0" aria-valuemax="4" aria-valuenow="{average:.2f}"><i style="width:{percent:.1f}%"></i></div>'
            f'<strong>{average:.2f} / 4</strong></div>')
    feature_names = sorted({str(case.get('feature') or 'other').lower() for _, case in cases})
    outcome_rows = []
    for feature in feature_names:
        feature_cases = [case for _, case in cases if str(case.get('feature') or 'other').lower() == feature]
        passed = sum(1 for case in feature_cases if case.get('judge', {}).get('passed') is True)
        failed = sum(1 for case in feature_cases if case.get('judge', {}).get('status') == 'scored' and case.get('judge', {}).get('passed') is not True)
        unscored = len(feature_cases) - passed - failed
        total = max(1, len(feature_cases))
        parts = ''.join(f'<i class="{cls}" style="width:{count/total*100:.2f}%" title="{label}: {count}"></i>' for cls, label, count in (('pass','Passed',passed),('fail','Failed',failed),('unscored','Unscored',unscored)) if count)
        outcome_rows.append(f'<div class="outcome-row"><span>{_e(feature.title())}</span><div class="stacked" role="img" aria-label="{_e(feature.title())}: {passed} passed, {failed} failed, {unscored} unscored">{parts}</div><strong>{passed} / {len(feature_cases)} pass</strong></div>')
    return ('<section class="charts"><h2>Benchmark graphs</h2><div class="chart-grid">'
            '<section class="chart-card"><h3>Average quality dimensions</h3><p class="sub">Mean judge score across scored cases, on a 0–4 scale.</p>'
            + ''.join(dimension_rows) + '</section>'
            '<section class="chart-card"><h3>Pass outcomes by feature</h3><p class="sub">Scored failures and unscored cases are shown separately.</p>'
            + ''.join(outcome_rows) + '<div class="legend"><span><i class="pass"></i>Pass</span><span><i class="fail"></i>Fail</span><span><i class="unscored"></i>Unscored</span></div></section>'
            '</div></section>')


def render_html(history):
    rows = []
    for run in reversed(history):
        for case in run.get('cases', []):
            judge = case.get('judge', {})
            scores = judge.get('scores', {})
            score_text = f"{_e(judge.get('total'))}/{_e(judge.get('maximum',20))}" if scores else _e(judge.get('status', 'unscored'))
            dimensions = ' · '.join(f'{_e(k)} {_e(v)}/4' for k,v in scores.items())
            timing = []
            for key, label in (('elapsed_seconds','elapsed'),('first_token_seconds','first token'),('completion_tokens','output tokens'),('tokens_per_second','tok/s')):
                if case.get(key) is not None: timing.append(f"{label} {_e(case[key])}")
            details = f"<details><summary>Response, evaluation, and trace</summary><h4>Response</h4><pre>{_e(case.get('response',''))}</pre><h4>Judge summary</h4><pre>{_e(judge.get('summary',judge.get('reason','No judge summary')))}</pre><h4>Missing requirements</h4><pre>{_e(json.dumps(judge.get('missed_requirements',[]),ensure_ascii=False,indent=2))}</pre><h4>Tool actions</h4><pre>{_e(json.dumps(case.get('tool_actions',[]),ensure_ascii=False,indent=2))}</pre></details>"
            rows.append('<tr>' + ''.join([
                f"<td>{_e(run.get('timestamp'))}</td>", f"<td>{_e(run.get('version'))} ({_e(run.get('build'))})</td>",
                f"<td>{_e(case.get('feature'))}</td>", f"<td>{_e(case.get('case_id'))}</td>", f"<td>{_e(case.get('model_name'))}</td>",
                f"<td>{_e('PASS' if judge.get('passed') else judge.get('status','FAIL').upper())}</td>",
                f"<td><strong>{score_text}</strong> · {dimensions}<br>{' · '.join(timing)}{details}</td>",
            ]) + '</tr>')
    body = '\n'.join(rows) if rows else '<tr><td colspan="7">No feature-quality benchmark runs recorded yet.</td></tr>'
    return f'''<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>LLM Studio Feature Benchmarks</title><style>
:root{{color-scheme:light dark;font:15px/1.5 -apple-system,BlinkMacSystemFont,"Segoe UI",sans-serif}}
body{{max-width:1200px;margin:40px auto;padding:0 24px}}h1{{margin-bottom:4px}}.sub{{color:GrayText;margin-top:0}}
.wrap{{overflow:auto;border:1px solid color-mix(in srgb,CanvasText 16%,transparent);border-radius:10px}}
table{{width:100%;border-collapse:collapse;min-width:850px}}th,td{{padding:12px 14px;text-align:left;vertical-align:top;border-bottom:1px solid color-mix(in srgb,CanvasText 12%,transparent)}}
th{{position:sticky;top:0;background:Canvas}}tr:last-child td{{border-bottom:0}}pre{{white-space:pre-wrap;max-height:24em;overflow:auto}}
.charts{{margin:28px 0}}.charts h2{{margin:0 0 12px}}.chart-grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(330px,1fr));gap:16px}}.chart-card{{border:1px solid color-mix(in srgb,CanvasText 16%,transparent);border-radius:10px;padding:16px;background:color-mix(in srgb,Canvas 94%,CanvasText 6%)}}.chart-card h3{{margin:0}}.chart-row,.outcome-row{{display:grid;grid-template-columns:115px minmax(80px,1fr) 64px;align-items:center;gap:10px;margin:11px 0;font-size:13px}}.track,.stacked{{height:14px;border-radius:8px;background:color-mix(in srgb,CanvasText 10%,transparent);overflow:hidden}}.track i{{display:block;height:100%;border-radius:8px;background:linear-gradient(90deg,#5f9a72,#d0aa64)}}.chart-row strong,.outcome-row strong{{font-variant-numeric:tabular-nums;text-align:right;font-size:12px}}.stacked{{display:flex}}.stacked i{{height:100%}}.pass{{background:#5f9a72}}.fail{{background:#c66559}}.unscored{{background:#8b8f99}}.legend{{display:flex;gap:14px;margin-top:14px;color:GrayText;font-size:12px}}.legend span{{display:flex;align-items:center;gap:5px}}.legend i{{width:9px;height:9px;border-radius:50%}}@media(max-width:500px){{body{{margin:20px auto;padding:0 12px}}.chart-row,.outcome-row{{grid-template-columns:85px minmax(60px,1fr) 54px;gap:6px}}}}
</style></head><body><h1>LLM Studio Feature Benchmarks</h1><p class="sub">Chat, Agent, and Code responses are scored against case-specific expected behavior by Apple Intelligence. Timing and token throughput are reported separately from quality. Automated test results are not included.</p>
{_graph_sections(history)}
<div class="wrap"><table><thead><tr><th>Recorded</th><th>App version</th><th>Feature</th><th>Case</th><th>Model</th><th>Quality</th><th>Evidence and performance</th></tr></thead><tbody>{body}</tbody></table></div>
<p class="sub">History is stored in benchmark_history.json beside this report. Every model/case result is retained.</p></body></html>'''
