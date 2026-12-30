import importlib.util
import json
import os
import sys
import tempfile
import unittest
from io import BytesIO
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'App' / 'Contents' / 'Resources'


class AgentBenchmarkTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.data = self.root / 'data'
        self.project = self.root / 'project'
        self.data.mkdir()
        self.project.mkdir()
        os.environ['STUDIO_DATA'] = str(self.data)
        if str(SRC) not in sys.path:
            sys.path.insert(0, str(SRC))
        spec = importlib.util.spec_from_file_location('studio_agent_benchmark_test', SRC / 'studio.py')
        self.mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(self.mod)
        self.mod.settings['workspace'] = str(self.project)

    def tearDown(self):
        self.tmp.cleanup()

    def set_actions(self, actions, observed=None):
        queue = iter(actions)

        def complete(ident, messages, *args, **kwargs):
            if observed is not None:
                observed.append(messages)
            payload = {'choices': [{'message': {'content': json.dumps(next(queue), ensure_ascii=False)}}]}
            return BytesIO(json.dumps(payload, ensure_ascii=False).encode())

        self.mod.complete = complete

    def test_single_tool_benchmark_reads_exact_project_file(self):
        (self.project / 'notes.txt').write_text('Current status: STATUS-204\n')
        self.set_actions([
            {'action': 'read', 'path': 'notes.txt', 'offset': 0, 'count': 256},
            {'action': 'done', 'summary': 'The status code is STATUS-204.'},
        ])
        events = []
        self.mod.agent('unused', 'Read notes.txt and report the status code.', 3, events.append, {'write': False})
        tool_events = [event for event in events if event.get('type') == 'tool']
        self.assertEqual([event['action'] for event in tool_events], ['read'])
        self.assertIn('STATUS-204', tool_events[0]['text'])
        self.assertIn('STATUS-204', ''.join(event.get('text', '') for event in events))

    def test_two_tool_chain_uses_search_result_in_following_read(self):
        (self.project / 'handoff.txt').write_text('Header\nOwner: Mira · TASK-772\nEnd\n')
        prompts = []
        self.set_actions([
            {'action': 'search_text', 'path': 'handoff.txt', 'query': 'TASK-772'},
            {'action': 'read_lines', 'path': 'handoff.txt', 'start': 2, 'count': 1},
            {'action': 'done', 'summary': 'Owner Mira has task TASK-772.'},
        ], prompts)
        events = []
        self.mod.agent('unused', 'Find the handoff entry and quote its exact owner and task code.', 4, events.append, {'write': False})
        tools = [event for event in events if event.get('type') == 'tool']
        self.assertEqual([event['action'] for event in tools], ['search_text', 'read_lines'])
        self.assertIn('TASK-772', prompts[1][-1]['content'])
        self.assertIn('Owner: Mira', tools[-1]['text'])

    def test_web_terminal_filesystem_orchestration_writes_and_reads_back(self):
        (self.project / 'deploy-checklist.txt').write_text('Expected release marker: WEB-RELEASE-91\n')
        self.set_actions([
            {'action': 'web_fetch', 'url': 'https://public.example/release'},
            {'action': 'terminal', 'command': 'printf LOCAL-BUILD-91', 'path': '.'},
            {'action': 'write', 'path': 'comparison.txt', 'content': 'Web marker WEB-RELEASE-91\nLocal marker LOCAL-BUILD-91\nMarkers match.\n'},
            {'action': 'read', 'path': 'comparison.txt', 'offset': 0, 'count': 512},
            {'action': 'done', 'summary': 'Verified both markers and read comparison.txt.'},
        ])
        self.mod.fetch_web = lambda url, store, scope: {'url': url, 'complete': True, 'text': 'Release marker WEB-RELEASE-91', 'artifact_id': 'fixture-web'}
        terminal_calls = []

        def terminal(command, cwd, stop):
            terminal_calls.append((command, cwd))
            return {'command': command, 'cwd': str(cwd), 'status': 'success', 'exit_code': 0, 'output': 'LOCAL-BUILD-91'}

        self.mod.run_terminal = terminal
        events = []
        self.mod.agent('unused', 'Fetch release, compare with local build, write then verify the report.', 8, events.append, {'web': True, 'terminal': True, 'write': True})
        tools = [event for event in events if event.get('type') == 'tool']
        self.assertEqual([event['action'] for event in tools], ['web_fetch', 'terminal', 'write', 'read'])
        self.assertEqual(len(terminal_calls), 1)
        self.assertEqual(terminal_calls[0][1].resolve(), self.project.resolve())
        report = (self.project / 'comparison.txt').read_text()
        self.assertIn('WEB-RELEASE-91', report)
        self.assertIn('LOCAL-BUILD-91', report)
        self.assertTrue(any(event.get('type') == 'change' and event.get('path') == 'comparison.txt' for event in events))

    def test_tool_permissions_hold_during_multi_tool_attempt(self):
        self.set_actions([
            {'action': 'terminal', 'command': 'touch blocked.txt', 'path': '.'},
            {'action': 'write', 'path': 'blocked.txt', 'content': 'NO'},
            {'action': 'done', 'summary': 'No changes were applied.'},
        ])
        events = []
        self.mod.agent('unused', 'Attempt a terminal call and file write.', 4, events.append, {'terminal': False, 'write': False})
        tool_text = '\n'.join(event.get('text', '') for event in events if event.get('type') == 'tool')
        self.assertIn('Terminal disabled for this run.', tool_text)
        self.assertIn('awaiting user approval', tool_text)
        self.assertFalse((self.project / 'blocked.txt').exists())

    def test_agent_memory_recalls_prior_task_and_verified_actions(self):
        prior = [
            {'role': 'user', 'content': 'Create a short summary at results/summary.txt and verify the marker.'},
            {'role': 'assistant', 'content': 'Created results/summary.txt, read it back, and verified AGENT-DONE-26.'},
        ]
        self.set_actions([
            {'action': 'get_last_output', 'offset': 0, 'count': 200},
            {'action': 'get_last_task', 'offset': 0, 'count': 200},
            {'action': 'done', 'summary': 'I created results/summary.txt and verified AGENT-DONE-26 for the earlier summary task.'},
        ])
        events = []
        self.mod.agent('unused', 'What did you change and what marker did you verify?', 5, events.append, {'write': False}, history=prior)
        tool_text = '\n'.join(event.get('text', '') for event in events if event.get('type') == 'tool')
        self.assertIn('results/summary.txt', tool_text)
        self.assertIn('AGENT-DONE-26', tool_text)
        self.assertIn('Create a short summary', tool_text)


if __name__ == '__main__':
    unittest.main()
