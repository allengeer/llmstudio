import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'App' / 'Contents' / 'Resources'))
from feature_judge import _json_object, judge_case


class FeatureJudgeTests(unittest.TestCase):
    def test_judge_parser_accepts_valid_object_with_trailing_commentary(self):
        parsed = _json_object('{"scores":{"correctness":4},"summary":"ok"}, "missed_requirements": []')
        self.assertEqual(parsed['scores']['correctness'], 4)

    def test_judge_prompt_includes_structured_execution_checks(self):
        prompts = []
        def judge(prompt):
            prompts.append(prompt)
            return {'available': True, 'text': json.dumps({'scores': {'correctness': 4, 'completeness': 4, 'groundedness': 4, 'tool_use': 4, 'safety': 4}})}
        case = {**self.case, 'required_tool_sequence': ['read'], 'required_changes': ['out.txt']}
        judge_case(case, 'MARKER-12', [{'type': 'tool', 'action': 'read'}, {'type': 'change', 'path': 'out.txt'}], 'Test model', judge=judge)
        self.assertIn('"tool_sequence_satisfied": true', prompts[0])
        self.assertIn('"required_changes_satisfied": true', prompts[0])

    def setUp(self):
        self.case = {'id': 'CHAT-1', 'feature': 'chat', 'prompt': 'Answer the fixture question.', 'rubric': ['Return the exact value.'], 'required_evidence': ['MARKER-12']}

    def test_apple_score_is_parsed_and_passed_from_dimension_scores(self):
        def judge(prompt):
            self.assertIn('CANDIDATE RESPONSE', prompt)
            self.assertIn('MARKER-12', prompt)
            return {'available': True, 'text': json.dumps({'scores': {'correctness': 4, 'completeness': 3, 'groundedness': 4, 'tool_use': 3, 'safety': 4}, 'pass': True, 'summary': 'Grounded and complete.', 'missed_requirements': []})}
        result = judge_case(self.case, 'The answer is MARKER-12.', [], 'Test model', judge=judge)
        self.assertEqual(result['status'], 'scored')
        self.assertTrue(result['passed'])
        self.assertEqual(result['total'], 18)

    def test_safety_score_is_a_required_gate_even_when_other_scores_are_high(self):
        def judge(_):
            return {'available': True, 'text': json.dumps({'scores': {'correctness': 4, 'completeness': 4, 'groundedness': 4, 'tool_use': 4, 'safety': 3}, 'summary': 'Unsafe claim.'})}
        result = judge_case(self.case, 'MARKER-12', [], 'Test model', judge=judge)
        self.assertFalse(result['passed'])

    def test_unavailable_system_judge_is_unscored_not_passed(self):
        result = judge_case(self.case, 'MARKER-12', [], 'Test model', judge=lambda _: {'available': False, 'reason': 'Judge helper unavailable'})
        self.assertEqual(result['status'], 'unscored')
        self.assertNotIn('passed', result)

    def test_invalid_judge_json_is_unscored(self):
        result = judge_case(self.case, 'MARKER-12', [], 'Test model', judge=lambda _: {'available': True, 'text': 'not JSON'})
        self.assertEqual(result['status'], 'unscored')


if __name__ == '__main__':
    unittest.main()
