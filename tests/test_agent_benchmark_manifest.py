import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / 'tests' / 'fixtures' / 'agent_tool_memory_benchmarks.json'
STAGED_MANIFEST = ROOT / 'tests' / 'fixtures' / 'agent_staged_benchmarks.json'


class AgentBenchmarkManifestTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.suite = json.loads(MANIFEST.read_text(encoding='utf-8'))

    def test_manifest_covers_single_chained_orchestrated_and_memory_runs(self):
        cases = self.suite['cases']
        patterns = {case['pattern'] for case in cases}
        self.assertEqual(patterns, {'single_tool', 'tool_to_tool', 'multi_tool_orchestration', 'agent_memory'})
        self.assertEqual(len({case['id'] for case in cases}), len(cases))
        for case in cases:
            with self.subTest(case=case['id']):
                self.assertTrue(case['prompt'])
                self.assertTrue(case['steps'])
                self.assertTrue(case['required_evidence'])
                self.assertTrue(case['targets'])

    def test_orchestration_case_covers_web_terminal_and_filesystem(self):
        case = next(case for case in self.suite['cases'] if case['id'] == 'AG-ORCH-001')
        self.assertEqual(set(case['steps']), {'web_fetch', 'terminal', 'write', 'read'})

    def test_staged_benchmark_matrix_covers_all_ten_categories_at_four_levels(self):
        staged = json.loads(STAGED_MANIFEST.read_text(encoding='utf-8'))
        self.assertEqual([item['level'] for item in staged['levels']], [1, 2, 3, 4])
        self.assertIn('AGI-level amazing', staged['levels'][3]['label'])
        self.assertEqual(len(staged['categories']), 10)
        ids = []
        for category in staged['categories']:
            with self.subTest(category=category['id']):
                self.assertEqual([case['level'] for case in category['cases']], [1, 2, 3, 4])
                for case in category['cases']:
                    ids.append(case['id'])
                    self.assertTrue(case['scenario'])
                    self.assertTrue(case['task'])
                    self.assertTrue(case['checks'])
                    self.assertTrue(case['metric'])
        self.assertEqual(len(ids), 40)
        self.assertEqual(len(set(ids)), 40)


if __name__ == '__main__':
    unittest.main()
