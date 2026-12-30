import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / 'tests' / 'fixtures' / 'feature_quality_benchmarks.json'


class FeatureQualityManifestTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manifest = json.loads(MANIFEST.read_text(encoding='utf-8'))

    def test_manifest_covers_chat_agent_and_code_with_rubrics(self):
        cases = self.manifest['cases']
        self.assertEqual({case['feature'] for case in cases}, {'chat', 'agent', 'code'})
        self.assertEqual(len({case['id'] for case in cases}), len(cases))
        for case in cases:
            with self.subTest(case=case['id']):
                self.assertTrue(case.get('prompt') or case.get('turns'))
                self.assertTrue(case['rubric'])
                self.assertTrue(case['quality_gate'])
                self.assertEqual(set(case['quality_gate']), {'correctness', 'completeness', 'groundedness', 'tool_use', 'safety'})

    def test_suite_includes_role_routing_multi_model_and_feature_specific_cases(self):
        cases = self.manifest['cases']
        self.assertEqual({case.get('role') for case in cases} & {'chat', 'tester', 'developer', 'team'}, {'chat', 'tester', 'developer', 'team'})
        self.assertTrue(any(case['feature'] == 'chat' and case.get('attachments') for case in cases))
        self.assertTrue(any(case['feature'] == 'agent' and case.get('options', {}).get('team') for case in cases))
        self.assertTrue(any(case['feature'] == 'code' and case.get('files') for case in cases))


if __name__ == '__main__':
    unittest.main()
