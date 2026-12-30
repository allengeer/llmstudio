import hashlib, os, tempfile, unittest
import json, threading
from http.server import BaseHTTPRequestHandler,HTTPServer
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'App'/'Contents'/'Resources'))
from artifact_store import ArtifactStore
from context_manager import plan
from context_manager import _token_count
from code_intelligence import SourceIndex
from conversation_store import ConversationStore
from file_pages import read_page, replace_page
import agent_tools

class ServicesTests(unittest.TestCase):
    def test_artifact_ranges_hash_and_scope(self):
        with tempfile.TemporaryDirectory() as d:
            store=ArtifactStore(d); data=('start🙂'+('x'*3_000_000)+'終端').encode()
            m=store.put('project-a','large.txt',data)
            self.assertEqual(m['sha256'],hashlib.sha256(data).hexdigest())
            self.assertEqual(store.read(m['id'],'project-a',0,100)['data'],data[:100])
            self.assertEqual(store.read(m['id'],'project-a',m['size']-6,6)['data'],data[-6:])
            with self.assertRaises(KeyError): store.read(m['id'],'project-b')
            self.assertEqual(store.get_meta(m['id'],'project-a')['size'],len(data))
    def test_full_web_text_artifacts_preserve_large_content_and_tail(self):
        raw=('<html><body><p>'+('section🙂 '*70000)+'</p><p>END-OF-DOCUMENT-7ac9</p></body></html>').encode()
        extracted=('section🙂 '*70000)+'\nEND-OF-DOCUMENT-7ac9'
        transfer={'bytes':len(raw),'sha256':hashlib.sha256(raw).hexdigest(),'encoding':'utf-8','headers':{'Content-Type':'text/html; charset=utf-8'}}
        old=agent_tools.get_page
        try:
            agent_tools.get_page=lambda url:(url,'text/html; charset=utf-8',extracted,False,transfer,raw)
            with tempfile.TemporaryDirectory() as d:
                store=ArtifactStore(d); result=agent_tools.fetch_web('https://example.com/full',store,'project-a')
                self.assertTrue(result['complete']); self.assertGreater(result['text_chars'],40_000)
                end_bytes=len(extracted.encode('utf-8')); tail=store.read(result['artifact_id'],'project-a',end_bytes-50,50)['data'].decode()
                self.assertIn('END-OF-DOCUMENT-7ac9',tail)
                raw_meta=store.get_meta(result['raw_artifact_id'],'project-a')
                self.assertEqual(raw_meta['sha256'],hashlib.sha256(raw).hexdigest())
                self.assertEqual(store.read(result['raw_artifact_id'],'project-a',len(raw)-30,30)['data'],raw[-30:])
        finally: agent_tools.get_page=old
    def test_context_keeps_latest_without_slicing(self):
        messages=[{'role':'system','content':'instructions'}, {'role':'user','content':'old '+('x'*12000)}, {'role':'assistant','content':'old answer'}, {'role':'user','content':'latest intent sentinel'}]
        p=plan(messages,2048,256,endpoint=None,overhead=64,safety=.1)
        self.assertEqual(p.messages[0],messages[0]); self.assertEqual(p.messages[-1],messages[-1])
        self.assertTrue(p.omitted_messages)
        self.assertTrue(all(m['content'] in [x['content'] for x in messages] for m in p.messages))
    def test_context_uses_managed_root_tokenizer_route(self):
        seen={}
        class Handler(BaseHTTPRequestHandler):
            def do_POST(self):
                seen.setdefault('paths',[]).append(self.path);seen['authorization']=self.headers.get('Authorization')
                payload=json.loads(self.rfile.read(int(self.headers.get('Content-Length','0'))))
                if self.path=='/apply-template':
                    seen['messages']=payload['messages'];response={'prompt':'<system>Be brief</system><user>tokenize this</user><assistant>'}
                else:
                    seen['payload']=payload;response={'tokens':[1,2,3,4,5]}
                body=json.dumps(response).encode()
                self.send_response(200);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body)
            def log_message(self,*args):pass
        server=HTTPServer(('127.0.0.1',0),Handler);thread=threading.Thread(target=server.serve_forever,daemon=True);thread.start()
        try:
            count,kind=_token_count([{'role':'user','content':'tokenize this'}],f'http://127.0.0.1:{server.server_port}/v1','model','managed-secret')
        finally:
            server.shutdown();server.server_close();thread.join(timeout=2)
        self.assertEqual((count,kind),(5,'runtime tokenizer + rendered chat template'));self.assertEqual(seen['paths'],['/apply-template','/tokenize']);self.assertEqual(seen['payload']['content'],'<system>Be brief</system><user>tokenize this</user><assistant>');self.assertFalse(seen['payload']['add_special']);self.assertEqual(seen['authorization'],'Bearer managed-secret')
    def test_conversation_migration_ids_and_new_conversation_preservation(self):
        with tempfile.TemporaryDirectory() as d:
            store=ConversationStore(d); scope='project-a'
            old={'chat':[{'role':'user','content':'task'},{'role':'assistant','content':'exact output'}]}
            first=store.sync(scope,old,'completed'); cid=store.recent(scope)[0]['id']
            self.assertEqual(first['histories']['chat'],old['chat'])
            store.sync(scope,{'chat':[]},'idle')
            self.assertEqual(store.load(scope)['histories']['chat'],[])
            self.assertGreaterEqual(len(store.recent(scope)),2)
            self.assertEqual({x['id'] for x in store.recent(scope)}.issuperset({cid}),True)
    def test_source_index_finds_distant_symbols_and_external_updates(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'multi.py'; p.write_text('def first():\n    return 1\n'+'# filler\n'*5000+'def last():\n    return first()\n')
            ix=SourceIndex(d)
            self.assertEqual(ix.find_definition('multi.py','last')['definitions'][0]['line'],5003)
            self.assertEqual(len(ix.find_references('multi.py','first')['matches']),2)
            v=ix.stat('multi.py')['version']; p.write_text(p.read_text()+'def newer(): pass\n')
            self.assertNotEqual(v,ix.stat('multi.py')['version'])
    def test_multi_megabyte_source_traversal_long_line_and_duplicate_names(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/'huge.py'; p.write_text('def duplicate(): pass\n'+'# filler\n'*220000+'def duplicate(): pass\n'+'x="'+'z'*2_100_000+'"\n'+'def final_sentinel(): return duplicate()\n')
            ix=SourceIndex(d); stats=ix.stat('huge.py')
            self.assertGreater(stats['bytes'],4_000_000)
            self.assertEqual(len(ix.find_definition('huge.py','duplicate')['definitions']),2)
            self.assertEqual(ix.find_definition('huge.py','final_sentinel')['definitions'][0]['line'],stats['lines'])
            self.assertEqual(ix.search('huge.py','final_sentinel')['matches'][0]['line'],stats['lines'])
            with self.assertRaises(ValueError): ix.search('huge.py',r'(a|aa)+$',True)
    def test_atomic_range_patch_preserves_bytes_and_rejects_stale_version(self):
        with tempfile.TemporaryDirectory() as d:
            path=Path(d)/'source.py';original='before🙂KEEP_AFTER\n';path.write_text(original,encoding='utf-8')
            page=read_page(path,0,1024);raw=original.encode();start=raw.index(b'KEEP');end=start+len(b'KEEP')
            saved=replace_page(path,start,end,'PATCHED',page['version'])
            self.assertEqual(path.read_bytes(),b'before\xf0\x9f\x99\x82PATCHED_AFTER\n')
            current=read_page(path,0,1024);path.write_text('external update\n',encoding='utf-8')
            with self.assertRaisesRegex(ValueError,'changed since it was opened'):
                replace_page(path,0,5,'oops',current['version'])
            self.assertEqual(path.read_text(), 'external update\n')

if __name__=='__main__': unittest.main()
