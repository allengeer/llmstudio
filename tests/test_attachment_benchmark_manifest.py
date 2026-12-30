import json
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / 'tests' / 'fixtures' / 'chat_attachment_multimodal.json'


class AttachmentBenchmarkManifestTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.suite = json.loads(MANIFEST.read_text(encoding='utf-8'))

    def test_attachment_cases_have_prompts_and_evidence_or_behavior_targets(self):
        cases = self.suite['attachment_cases']
        self.assertGreaterEqual(len(cases), 6)
        self.assertEqual(len({case['id'] for case in cases}), len(cases))
        for case in cases:
            with self.subTest(case=case['id']):
                self.assertTrue(case['prompt'])
                self.assertTrue(case.get('required_evidence') or case.get('expected_behavior'))
                self.assertIn('metric', case)
                self.assertIn(case['status'], ('supported', 'planned', 'unsupported'))

    def test_multimodal_cases_have_explicit_capability_levels(self):
        cases = self.suite['multimodal_cases']
        self.assertGreaterEqual(len(cases), 6)
        self.assertEqual({case['modality'] for case in cases}, {'image', 'audio', 'video', 'image+text', 'PDF/TIFF OCR', 'geometry'})
        for case in cases:
            with self.subTest(case=case['id']):
                self.assertIn(case['status'], ('supported', 'partial', 'unsupported'))
                self.assertTrue(case['blocker'])
                self.assertTrue(case['required_evidence'])
        self.assertTrue(any(case['modality'] == 'PDF/TIFF OCR' and case['status'] == 'supported' for case in cases))


if __name__ == '__main__':
    unittest.main()
