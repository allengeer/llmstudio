import importlib.util
import json
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
RESOURCES = ROOT / 'App' / 'Contents' / 'Resources'
sys.path.insert(0, str(RESOURCES))
from web_research_judge import deterministic_checks, judge_case, registrable_domain, trace_summary

MANIFEST = ROOT / 'tests' / 'fixtures' / 'web_research_benchmark' / 'benchmark.json'


def tool(action, result):
    return {'type': 'tool', 'action': action, 'text': json.dumps(result)}


class WebResearchManifestTests(unittest.TestCase):
    def test_manifest_has_five_levels_and_five_cases_each(self):
        data = json.loads(MANIFEST.read_text(encoding='utf-8'))
        self.assertEqual(len(data['cases']), 25)
        self.assertEqual([sum(c['level'] == level for c in data['cases']) for level in range(1, 6)], [5] * 5)
        self.assertEqual(len({c['case_id'] for c in data['cases']}), 25)
        for case in data['cases']:
            self.assertEqual(sum(d['weight'] for d in case['scoring']['dimensions']), 100)
        l5 = next(level for level in data['levels'] if level['level'] == 5)
        self.assertEqual(l5['minimum_unique_domains'], 20)
        self.assertEqual(l5['minimum_successful_complete_fetches'], 20)
        self.assertEqual(l5['minimum_research_layers'], 5)


class WebResearchTraceTests(unittest.TestCase):
    def test_trace_counts_successful_unique_domains_and_ignores_search_calls(self):
        events = [tool('web_search', {'results': [{'url': 'https://search.example/'}]}),
                  tool('web_fetch', {'url': 'https://www.alpha.example/a', 'complete': True, 'text': 'Alpha'}),
                  tool('web_fetch', {'url': 'https://research.alpha.example/b', 'complete': True, 'text': 'same site'}),
                  tool('web_fetch', {'url': 'https://beta.example/page', 'complete': False, 'truncated': True})]
        result = trace_summary(events)
        self.assertEqual(result['complete_fetch_count'], 2)
        self.assertEqual(result['unique_domain_count'], 1)
        self.assertEqual(registrable_domain('www.example.co.uk'), 'example.co.uk')
        self.assertEqual(result['actions'], ['web_search', 'web_fetch', 'web_fetch', 'web_fetch'])

    def test_domain_thresholds_are_deterministic(self):
        case = {'level': 2, 'testing_values': [{'id': 'breadth', 'expected': 3}, {'id': 'successful_fetches', 'expected': 3}]}
        # Use separate registrable domains to satisfy the breadth threshold.
        trace = trace_summary([tool('web_fetch', {'url': f'https://site{i}.example{i}.org/x', 'complete': True}) for i in range(3)])
        checks = deterministic_checks(case, trace)
        self.assertTrue(checks['unique_domain_pass'])
        self.assertTrue(checks['complete_fetch_pass'])

    def test_judge_scores_and_applies_deterministic_site_cap(self):
        data = json.loads(MANIFEST.read_text(encoding='utf-8'))
        case = data['cases'][0]
        events = [tool('web_fetch', {'url': 'https://one.example/a', 'complete': True, 'text': 'source'})]
        judged = {'available': True, 'text': json.dumps({'score': 90,
                   'dimension_scores': {d['name']: 90 for d in case['scoring']['dimensions']},
                   'evidence': ['tool event 0'], 'summary': 'Well organized but too few sites.'})}
        result = judge_case(case, 'Answer with references.', events, judge=lambda _: judged)
        self.assertEqual(result['status'], 'scored')
        self.assertEqual(result['score'], 49)
        self.assertFalse(result['deterministic_checks']['unique_domain_pass'])

    def test_judge_unavailable_is_unscored(self):
        data = json.loads(MANIFEST.read_text(encoding='utf-8'))
        result = judge_case(data['cases'][0], '', [], judge=lambda _: {'available': False, 'reason': 'unavailable'})
        self.assertEqual(result['status'], 'unscored')
        self.assertEqual(result['reason'], 'unavailable')


if __name__ == '__main__':
    unittest.main()
