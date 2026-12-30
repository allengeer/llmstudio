"""Deterministic acceptance tests for the basic-chat context features."""
import hashlib
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'App' / 'Contents' / 'Resources'
sys.path.insert(0, str(SRC))

from artifact_store import ArtifactStore
from context_manager import plan
from conversation_store import ConversationStore
import agent_tools


class ChatFeatureTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.store = ArtifactStore(Path(self.tmp.name) / 'artifacts')
        self.scope = 'project-chat-fixture'

    def tearDown(self):
        self.tmp.cleanup()

    def test_file_reference_is_hash_checked_scoped_and_range_readable(self):
        content = 'BEGIN-Ω\n' + ('middle evidence ' + 'x' * 2048 + '\n') * 48 + 'END-🧭'
        raw = content.encode('utf-8')
        meta = self.store.put(self.scope, 'reference.txt', raw, 'attachment')
        self.assertEqual(meta['sha256'], hashlib.sha256(raw).hexdigest())
        self.assertEqual(self.store.read(meta['id'], self.scope, 0, 10)['data'], raw[:10])
        self.assertIn(b'middle evidence', self.store.read(meta['id'], self.scope, len(raw) // 2, 256)['data'])
        self.assertTrue(self.store.read(meta['id'], self.scope, len(raw) - 16, 16)['data'])
        with self.assertRaises(KeyError):
            self.store.read(meta['id'], 'another-project', 0, 10)

    def test_web_reference_keeps_url_text_and_raw_response_artifacts(self):
        raw = b'<html><body><h1>Reference title</h1><p>Evidence alpha.</p><p>Tail marker WEB-END-4K</p></body></html>'
        transfer = {'bytes': len(raw), 'sha256': hashlib.sha256(raw).hexdigest(), 'encoding': 'utf-8', 'headers': {'Content-Type': 'text/html'}}
        with patch.object(agent_tools, 'get_page', return_value=('https://example.test/guide', 'text/html; charset=utf-8', raw.decode(), False, transfer, raw)):
            result = agent_tools.fetch_web('https://example.test/guide', self.store, self.scope)
        self.assertTrue(result['complete'])
        self.assertEqual(result['url'], 'https://example.test/guide')
        text = self.store.read(result['artifact_id'], self.scope, 0, 4096)['data'].decode()
        self.assertIn('Reference title', text)
        self.assertIn('WEB-END-4K', text)
        self.assertEqual(self.store.read(result['raw_artifact_id'], self.scope, 0, len(raw))['data'], raw)

    def test_context_reference_keeps_system_and_latest_intent_as_whole_turns(self):
        messages = [
            {'role': 'system', 'content': 'Use evidence and be concise.'},
            {'role': 'user', 'content': 'old request ' + 'a' * 9000},
            {'role': 'assistant', 'content': 'old response'},
            {'role': 'user', 'content': 'latest intent: quote the source conclusion'},
        ]
        result = plan(messages, 2048, 256, endpoint=None, overhead=64, safety=.1)
        self.assertEqual(result.messages[0], messages[0])
        self.assertEqual(result.messages[-1], messages[-1])
        self.assertGreater(result.omitted_messages, 0)
        self.assertTrue(all(turn in messages for turn in result.messages))

    def test_memory_reference_reopens_exact_prior_turns_in_project_scope(self):
        conversations = ConversationStore(Path(self.tmp.name) / 'history')
        original = {'chat': [
            {'role': 'user', 'content': 'Remember this token for my next question: CEDAR-51.'},
            {'role': 'assistant', 'content': 'I will use CEDAR-51 in this conversation.'},
        ]}
        conversations.sync(self.scope, original, 'completed')
        recent = next(item for item in conversations.recent(self.scope) if item['mode'] == 'chat')
        self.assertEqual(conversations.open_conversation(self.scope, 'chat', recent['id']), original['chat'])
        with self.assertRaises(Exception):
            conversations.open_conversation('other-project', 'chat', recent['id'])


if __name__ == '__main__':
    unittest.main()
