import json
import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'App' / 'Contents' / 'Resources'))
from benchmark_report import app_metadata, record_run, render_html


class BenchmarkReportTests(unittest.TestCase):
    def test_version_metadata_uses_declared_app_version(self):
        with patch.dict(os.environ, {'STUDIO_APP_VERSION': '', 'STUDIO_APP_BUILD': ''}):
            self.assertEqual(app_metadata()['version'], json.loads((ROOT / 'App/Contents/Resources/app_version.json').read_text())['version'])

    def test_history_retains_multiple_app_versions_and_renders_feature_scores(self):
        with tempfile.TemporaryDirectory() as directory:
            record_run(directory, {'version': '0.5.0-dev', 'build': '500', 'timestamp': '2026-01-01T00:00:00Z', 'cases': [{'feature': 'chat', 'case_id': '<case>', 'model_name': '<model>', 'judge': {'status': 'scored', 'passed': True, 'total': 19, 'maximum': 20, 'scores': {'correctness': 4}, 'summary': 'Good'}, 'elapsed_seconds': 1.2, 'completion_tokens': 7, 'tokens_per_second': 8.5, 'response': 'expected answer'}]})
            record_run(directory, {'version': '0.6.0-dev', 'build': '600', 'timestamp': '2026-02-01T00:00:00Z', 'cases': [{'feature': 'code', 'case_id': 'CODE-1', 'model_name': 'Model B', 'judge': {'status': 'unscored', 'reason': 'judge unavailable'}, 'response': 'partial'}]})
            history = json.loads((Path(directory) / 'benchmark_history.json').read_text())
            report = (Path(directory) / 'benchmarks.html').read_text()
        self.assertEqual([item['version'] for item in history], ['0.5.0-dev', '0.6.0-dev'])
        self.assertIn('0.5.0-dev (500)', report)
        self.assertIn('0.6.0-dev (600)', report)
        self.assertIn('&lt;model&gt;', report)
        self.assertNotIn('<model>', report)
        self.assertIn('19/20', report)
        self.assertIn('8.5', report)

    def test_report_renders_accessible_dimension_and_outcome_charts(self):
        report = render_html([{
            'version':'0.5.0-dev','build':'500','timestamp':'2026-01-01T00:00:00Z',
            'cases':[
                {'feature':'agent','judge':{'status':'scored','passed':True,'total':20,'scores':{'correctness':4,'completeness':3,'groundedness':4,'tool_use':3,'safety':4}}},
                {'feature':'agent','judge':{'status':'scored','passed':False,'total':12,'scores':{'correctness':2,'completeness':2,'groundedness':3,'tool_use':3,'safety':2}}},
                {'feature':'chat','judge':{'status':'unscored','passed':False}},
            ]
        }])
        self.assertIn('Average quality dimensions', report)
        self.assertIn('Pass outcomes by feature', report)
        self.assertIn('role="meter"', report)
        self.assertIn('role="img"', report)
        self.assertIn('1 passed, 1 failed, 0 unscored', report)
        self.assertIn('0 passed, 0 failed, 1 unscored', report)

    def test_report_removes_trailing_whitespace_from_model_output(self):
        report = render_html([{'version':'v','build':'1','timestamp':'now','cases':[{
            'feature':'code','case_id':'CODE-TEST','model_name':'fixture',
            'response':'line with spaces  '+chr(10)+'next line'+chr(9),'judge':{'status':'unscored'}
        }]}])
        self.assertIn('line with spaces\nnext line', report)
        self.assertNotIn('line with spaces  \n', report)

    def test_report_filters_automated_tests_and_generic_model_runs(self):
        with tempfile.TemporaryDirectory() as directory:
            (Path(directory) / 'benchmark_history.json').write_text(json.dumps([{'kind': 'automated tests', 'tests_run': 55}, {'kind': 'model benchmark', 'name': 'old smoke'}]))
            record_run(directory, {'version': '0.5.0-dev', 'build': '500', 'timestamp': '2026-03-01T00:00:00Z', 'cases': [{'feature': 'agent', 'case_id': 'AG-1', 'model_name': 'Model', 'judge': {'status': 'unscored', 'reason': 'Judge unavailable'}, 'response': 'raw output'}]})
            history = json.loads((Path(directory) / 'benchmark_history.json').read_text())
            report = (Path(directory) / 'benchmarks.html').read_text()
        self.assertEqual(len(history), 1)
        self.assertEqual(history[0]['kind'], 'feature benchmark')
        self.assertIn('AG-1', report)
        self.assertNotIn('automated tests', report)
        self.assertNotIn('old smoke', report)
        self.assertIn('raw output', report)


if __name__ == '__main__':
    unittest.main()
