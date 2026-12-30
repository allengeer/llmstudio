import json, os, subprocess, tempfile, time, unittest, zipfile
import hashlib
from pathlib import Path
from urllib.request import Request, urlopen

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'App'/'Contents'/'Resources'

class EngineAPITests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.base=Path(self.tmp.name); self.data=self.base/'data'; self.project=self.base/'project'; self.project.mkdir()
        env=os.environ.copy(); env['STUDIO_DATA']=str(self.data); env['PYTHONDONTWRITEBYTECODE']='1'
        env.update(STUDIO_GPUPIPELINE_SOCKET=str(self.base/'offline.sock'), STUDIO_ENDPOINT='http://127.0.0.1:1/v1', STUDIO_MODEL_ROOT=str(self.base/'models'))
        if self._testMethodName=='test_model_inventory_caches_timeout_until_explicit_refresh': env['STUDIO_MODEL_SCAN_TIMEOUT']='0.01'
        self.proc=subprocess.Popen(['python3',str(SRC/'studio.py'),'--port','0','--no-browser'],cwd=self.base,env=env,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True)
        line=self.proc.stdout.readline().strip(); self.base_url,self.token=line.split('#',1)
    def tearDown(self):
        if self.proc.poll() is None: self.proc.terminate(); self.proc.wait(timeout=10)
        if self.proc.stdout: self.proc.stdout.close()
        self.tmp.cleanup()
    def post(self,path,payload=None):
        data=json.dumps(payload or {}).encode(); req=Request(self.base_url+'/api/'+path,data,{'Content-Type':'application/json','X-Studio-Token':self.token})
        try:
            with urlopen(req,timeout=15) as response:return json.load(response)
        except Exception as exc:
            close=getattr(exc,'close',None)
            if close: close()
            raise
    def test_sqlite_history_reopens_and_is_project_scoped(self):
        self.post('config',{'workspace':str(self.project)})
        empty=self.post('session')['histories']; self.assertEqual(set(empty),{'chat','agent','coding'})
        histories={'chat':[{'role':'user','content':'make artifact'},{'role':'assistant','content':'exact prior output'}],'agent':[],'coding':[]}
        self.post('save-session',{'histories':histories})
        self.assertEqual(self.post('session')['histories'],histories)
        self.assertEqual(len(self.post('conversations')),3)
        other=self.base/'other'; other.mkdir(); self.post('config',{'workspace':str(other)})
        self.assertEqual(self.post('session')['histories'],{'chat':[],'agent':[],'coding':[]})
    def test_directory_refresh_endpoint_reflects_external_changes(self):
        self.post('config',{'workspace':str(self.project)})
        self.assertEqual(self.post('tree'),[])
        (self.project/'outside.txt').write_text('external')
        self.assertEqual(self.post('tree')[0]['path'],'outside.txt')
        (self.project/'outside.txt').unlink()
        self.assertEqual(self.post('tree'),[])
    def test_recent_conversations_reopen_exact_project_scoped_history(self):
        self.post('config',{'workspace':str(self.project)})
        original={'chat':[{'role':'user','content':'create named artifact'},{'role':'assistant','content':'exact artifact payload'}],'agent':[],'coding':[]}
        self.post('save-session',{'histories':original})
        older=next(x for x in self.post('conversations') if x['mode']=='chat')
        self.assertEqual(older['title'],'create named artifact')
        current={'chat':[{'role':'user','content':'new task'}],'agent':[],'coding':[]}
        self.post('save-session',{'histories':current})
        opened=self.post('open-conversation',{'mode':'chat','id':older['id']})
        self.assertEqual(opened['messages'],original['chat'])
        self.assertEqual(self.post('session')['histories']['chat'],original['chat'])
        other=self.base/'other'; other.mkdir(); self.post('config',{'workspace':str(other)})
        with self.assertRaises(Exception): self.post('open-conversation',{'mode':'chat','id':older['id']})
    def test_streaming_assistant_updates_keep_one_conversation_id(self):
        self.post('config',{'workspace':str(self.project)})
        for answer in ('','one','one two','one two three'):
            histories={'chat':[{'role':'user','content':'stream response'},{'role':'assistant','content':answer}],'agent':[],'coding':[]}
            self.post('save-session',{'histories':histories})
        chats=[x for x in self.post('conversations') if x['mode']=='chat']
        self.assertEqual(len(chats),1)
        self.assertEqual(self.post('session')['histories']['chat'][-1]['content'],'one two three')
    def test_utf8_attachment_is_one_durable_range_readable_artifact(self):
        self.post('config',{'workspace':str(self.project)})
        source=self.base/'large source.txt'; text=('start-漢字\n'+('middle-marker-'+'x'*2048+'\n')*400+'end-🧭')
        source.write_text(text,encoding='utf-8')
        meta=self.post('ingest-file',{'path':str(source)})
        raw=text.encode('utf-8')
        self.assertEqual(meta['name'],'large source.txt'); self.assertEqual(meta['size'],len(raw)); self.assertEqual(meta['sha256'],hashlib.sha256(raw).hexdigest()); self.assertIs(meta['complete'],True)
        first=self.post('artifact',{'id':meta['id'],'offset':0,'count':4096})['data']
        tail=self.post('artifact',{'id':meta['id'],'offset':len(raw)-32,'count':32})['data']
        self.assertIn('start-漢字',first); self.assertIn('end-🧭',tail)
        binary=self.base/'binary.bin'; binary.write_bytes(b'\x00\x01')
        with self.assertRaises(Exception): self.post('ingest-file',{'path':str(binary)})
    def test_attachment_benchmark_accepts_multiple_text_sources_with_independent_hashes(self):
        self.post('config',{'workspace':str(self.project)})
        expected={'north.txt':'North depot weekly total: 18 boxes. Contact code NORTH-18.','south.txt':'South depot weekly total: 31 boxes. Contact code SOUTH-31.'}
        attached=[]
        for name,content in expected.items():
            source=self.base/name;source.write_text(content,encoding='utf-8')
            attached.append(self.post('ingest-file',{'path':str(source)}))
        self.assertEqual([item['name'] for item in attached],list(expected))
        self.assertEqual(len({item['sha256'] for item in attached}),2)
        for item in attached:
            result=self.post('artifact',{'id':item['id'],'offset':0,'count':4096})
            self.assertEqual(result['data'],expected[item['name']])
        self.assertEqual(len(self.post('artifacts')),2)
    def test_attachment_benchmark_ingests_office_document_with_extraction_provenance(self):
        self.post('config',{'workspace':str(self.project)})
        source=self.base/'reference.docx'
        with zipfile.ZipFile(source,'w',zipfile.ZIP_DEFLATED) as archive:
            archive.writestr('word/document.xml','<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>tracking code OFFICE-772</w:t></w:r></w:p></w:body></w:document>')
        meta=self.post('ingest-file',{'path':str(source)})
        saved=self.post('artifact',{'id':meta['id'],'offset':0,'count':4096})
        self.assertIn('OFFICE-772',saved['data'])
        self.assertEqual(meta['metadata']['extraction'],'office-docx')
        self.assertEqual(meta['metadata']['original_sha256'],hashlib.sha256(source.read_bytes()).hexdigest())
    def test_attachment_benchmark_rejects_image_audio_and_video_binary_sources(self):
        self.post('config',{'workspace':str(self.project)})
        binary_payloads={'sample.png':b'\x89PNG\r\n\x1a\n\x00synthetic image','sample.wav':b'RIFF\x10\x00\x00\x00WAVEfmt \x00audio','sample.mp4':b'\x00\x00\x00\x18ftypmp42synthetic video'}
        for name,payload in binary_payloads.items():
            source=self.base/name;source.write_bytes(payload)
            with self.subTest(name=name),self.assertRaises(Exception):
                self.post('ingest-file',{'path':str(source)})
        self.assertEqual(self.post('artifacts'),[])
    def test_attachment_benchmark_rejects_over_limit_file_before_ingestion(self):
        self.post('config',{'workspace':str(self.project)})
        source=self.base/'over-limit.txt'
        with source.open('wb') as f:f.truncate(32*1024*1024+1)
        with self.assertRaises(Exception):
            self.post('ingest-file',{'path':str(source)})
        self.assertEqual(self.post('artifacts'),[])
    def test_large_paste_is_stored_as_one_exact_text_artifact(self):
        self.post('config',{'workspace':str(self.project)})
        text='BEGIN-🧭\n'+('中間 marker '+('z'*4096)+'\n')*24+'END-Ω'
        meta=self.post('ingest-text',{'name':'Pasted source.txt','text':text})
        raw=text.encode('utf-8')
        self.assertEqual(meta['kind'],'attachment'); self.assertTrue(meta['complete']); self.assertEqual(meta['size'],len(raw)); self.assertEqual(meta['sha256'],hashlib.sha256(raw).hexdigest())
        fetched=self.post('artifact',{'id':meta['id'],'offset':0,'count':len(raw)})['data']
        self.assertEqual(fetched,text)
    def test_model_inventory_is_nonblocking_and_reports_completion(self):
        root=self.base/'empty-model-root';root.mkdir();self.post('config',{'root':str(root)})
        started=time.monotonic();state=self.post('models',{'refresh':True})
        self.assertLess(time.monotonic()-started,2)
        deadline=time.monotonic()+10
        while state.get('scanning') and time.monotonic()<deadline:
            time.sleep(.05);state=self.post('models')
        self.assertFalse(state.get('scanning'));self.assertIsNone(state.get('scan_error'));self.assertEqual(state.get('models'),[])
    def test_model_inventory_caches_timeout_until_explicit_refresh(self):
        root=self.base/'empty-model-root';root.mkdir();self.post('config',{'root':str(root)})
        state=self.post('models',{'refresh':True});deadline=time.monotonic()+5
        while state.get('scanning') and time.monotonic()<deadline:
            time.sleep(.05);state=self.post('models')
        self.assertFalse(state.get('scanning'));self.assertIn('exceeded',state.get('scan_error',''))
        cached=self.post('models');self.assertFalse(cached.get('scanning'));self.assertEqual(cached.get('scan_error'),state.get('scan_error'))
        retried=self.post('models',{'refresh':True});self.assertTrue(retried.get('scanning'))

if __name__=='__main__': unittest.main()
