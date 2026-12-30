import importlib.util, json, os, tempfile, unittest
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'App'/'Contents'/'Resources'

class AgentTests(unittest.TestCase):
    def setUp(self):
        self.tmp=tempfile.TemporaryDirectory(); self.data=Path(self.tmp.name)/'data'; self.project=Path(self.tmp.name)/'project'; self.data.mkdir(); self.project.mkdir()
        os.environ['STUDIO_DATA']=str(self.data)
        sys_path=str(SRC)
        import sys
        if sys_path not in sys.path: sys.path.insert(0,sys_path)
        spec=importlib.util.spec_from_file_location('studio_test',SRC/'studio.py'); self.mod=importlib.util.module_from_spec(spec); spec.loader.exec_module(self.mod)
        self.mod.settings['workspace']=str(self.project)
    def tearDown(self): self.tmp.cleanup()
    def test_completed_model_inventory_populates_parent_model_registry(self):
        old_models=self.mod.models.copy();old_state=self.mod.model_inventory_state.copy();old_scan=self.mod.isolated_model_inventory
        expected={'id':'fixture-model','name':'fixture.gguf','kind':'GGUF'}
        try:
            self.mod.models={};self.mod.model_inventory_state={'running':False,'result':None,'error':None}
            self.mod.isolated_model_inventory=lambda:{'models':[expected],'warnings':[],'library':[],'apple':{},'roles':{},'runtimes':{}}
            state=self.mod.model_inventory(True)
            deadline=__import__('time').monotonic()+2
            while state['running'] and __import__('time').monotonic()<deadline:
                __import__('time').sleep(.01);state=self.mod.model_inventory()
            self.assertFalse(state['running'])
            self.assertEqual(self.mod.models['fixture-model'],expected)
        finally:
            self.mod.models=old_models;self.mod.model_inventory_state=old_state;self.mod.isolated_model_inventory=old_scan
    def test_previous_turns_handles_first_coding_turn_and_preserves_existing_history(self):
        self.assertEqual(self.mod.previous_turns([]),[])
        history=[{'role':'user','content':'Earlier task'},{'role':'assistant','content':'Earlier answer'},{'role':'user','content':'Current task'}]
        self.assertEqual(self.mod.previous_turns(history),history[:-1])
        self.assertEqual(history[-1]['content'],'Current task')
    def test_coding_file_explanations_skip_tool_agent_but_edits_keep_agent(self):
        source={'path':'sample.py','content':'def total(items):\n    return sum(items)\n','offset':0,'end':40,'size':40}
        for task in ('Explain this file.', 'Explain this file. Do not modify the file.', 'What does total do?', 'Walk me through the selected code.'):
            with self.subTest(task=task):
                self.assertTrue(self.mod.coding_read_only_explanation(task))
                self.assertFalse(self.mod.coding_request_uses_agent(task,source))
        for task in ('Explain this file and fix the bug.', 'Implement a safer total function.', 'Change the return value.'):
            with self.subTest(task=task):
                self.assertFalse(self.mod.coding_read_only_explanation(task))
                self.assertTrue(self.mod.coding_request_uses_agent(task,source))
        self.assertTrue(self.mod.coding_request_uses_agent('Explain this file.',None))
        self.assertFalse(self.mod.coding_request_uses_agent('Explain this file.',{**source,'offset':20}))
    def test_agent_final_summary_requires_explicit_tool_evidence_recall(self):
        self.assertIn('explicitly report every requested evidence item',self.mod.AGENT)
        self.assertIn('Do not claim verification unless a tool result confirms it.',self.mod.AGENT)
    def test_agent_search_then_read_workflow_requires_direct_line_followup(self):
        self.assertIn('call search_text first, then call read_lines using the exact matching line',self.mod.AGENT)
        self.assertIn('Do not call list, read, or another tool between those two actions.',self.mod.AGENT)
    def test_search_then_read_gate_skips_intervening_tools_and_requires_match_line(self):
        (self.project/'handoff.txt').write_text('Handoff\nOwner: Ezra · TASK-611\nMarker: CHAIN-84\n')
        responses=iter([
            {'action':'list','path':'.'},
            {'action':'search_text','path':'handoff.txt','query':'TASK-611','regex':False},
            {'action':'read_lines','path':'handoff.txt','start':1,'count':1},
            {'action':'read_lines','path':'handoff.txt','start':2,'count':2},
            {'action':'done','summary':'Owner Ezra and marker CHAIN-84 were read back.'}])
        calls=[]
        def complete(*args,**kwargs):
            from io import BytesIO
            calls.append(args[1])
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete;events=[]
        task='Find the handoff entry by searching for TASK-611, then report the owner and marker.'
        self.mod.agent('unused',task,8,events.append,{'write':False})
        actions=[e.get('action') for e in events if e.get('type')=='tool']
        self.assertEqual(actions,['search_text','read_lines'])
        self.assertIn('TASK-611',next(e['text'] for e in events if e.get('type')=='tool' and e.get('action')=='search_text'))
        self.assertTrue(any('Workflow required' in e.get('text','') for e in events if e.get('type')=='agent'))
    def test_team_budgets_are_balanced_and_respect_total_step_cap(self):
        self.assertEqual(self.mod.team_step_budgets(30),[6,6,6,6,6])
        self.assertEqual(sum(self.mod.team_step_budgets(24)),24)
        self.assertTrue(all(value>=1 for value in self.mod.team_step_budgets(5)))
        with self.assertRaisesRegex(ValueError,'at least five'):
            self.mod.team_step_budgets(4)
    def test_team_evidence_compaction_deduplicates_readback_without_losing_content(self):
        repeated={'role':'researcher','action':'read_lines','path':'review.txt','text':json.dumps({'path':'review.txt','start_line':1,'end_line':2,'text':'Release marker: TEAM-25\nKnown issue: none recorded\n','version':'v1'})}
        same={'role':'reviewer','action':'read_lines','path':'review.txt','text':json.dumps({'path':'review.txt','start_line':1,'end_line':2,'text':'Release marker: TEAM-25\nKnown issue: none recorded\n','version':'v2'})}
        compact=self.mod.compact_team_evidence([repeated,same])
        self.assertEqual(len(compact),1)
        self.assertEqual(compact[0]['roles'],['researcher','reviewer'])
        self.assertIn('TEAM-25',compact[0]['text'])
        self.assertIn('none recorded',compact[0]['text'])
    def test_agent_stops_after_same_tool_error_repeats(self):
        from io import BytesIO
        responses=iter([
            {'action':'read','path':'missing.txt','offset':0,'count':8000},
            {'action':'read','path':'missing.txt','offset':0,'count':8000},
            {'action':'done','summary':'This should not be reached.'}])
        def complete(*args,**kwargs):
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete;events=[]
        self.mod.agent('unused','Read missing.txt.',10,events.append,{'write':False})
        self.assertEqual([event.get('action') for event in events if event.get('type')=='tool'],['read','read'])
        answer='\n'.join(event.get('text','') for event in events if event.get('type')=='delta')
        self.assertIn('same tool action failed twice',answer)
        self.assertNotIn('This should not be reached.',answer)
    def test_team_synthesizes_role_reports_into_one_final_response(self):
        from io import BytesIO
        calls=[]
        def complete(ident,messages,*args,**kwargs):
            calls.append(messages)
            if messages[0]['role']=='system' and 'coordinator for a multi-role' in messages[0]['content']:
                answer='Team inspected review.txt. Verified release marker TEAM-25 and status “no issue recorded.”'
            else:
                answer=json.dumps({'action':'done','summary':'Reviewed release marker TEAM-25 and no issue recorded.'})
            return BytesIO(json.dumps({'choices':[{'message':{'content':answer}}]}).encode())
        self.mod.complete=complete;events=[]
        self.mod.team('fixture-model','Inspect review.txt and report the marker and issue status.',10,events.append,{'write':False,'terminal':False,'web':False})
        deltas=[event['text'] for event in events if event.get('type')=='delta']
        self.assertEqual(deltas,['Team inspected review.txt. Verified release marker TEAM-25 and status “no issue recorded.”'])
        roles=[event.get('text','') for event in events if event.get('type')=='agent']
        self.assertTrue(all(name in '\n'.join(roles) for name in ('ARCHITECT','RESEARCHER','DEVELOPER','TESTER','REVIEWER')))
        self.assertIn('Captured tool evidence',calls[-1][-1]['content'])
    def test_enabled_agent_write_creates_nested_file_and_verifies(self):
        responses=iter([
          {'action':'write','path':'nested/example.py','content':'print("verified")\n'},
          {'action':'done','summary':'Wrote and verified.'}])
        def complete(*args,**kwargs):
            from io import BytesIO
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete; events=[]
        self.mod.agent('unused','create sample',4,events.append,{'write':True})
        target=self.project/'nested'/'example.py'
        self.assertEqual(target.read_bytes(),b'print("verified")\n')
        self.assertTrue(any(e.get('type')=='change' and e.get('path')=='nested/example.py' for e in events))
        self.assertTrue(any('sha256' in e.get('text','') for e in events if e.get('type')=='tool'))
    def test_disabled_agent_cannot_write(self):
        responses=iter([{'action':'write','path':'no.txt','content':'x'}, {'action':'done'}])
        def complete(*args,**kwargs):
            from io import BytesIO
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete; events=[]; self.mod.agent('unused','no write',3,events.append,{'write':False})
        self.assertFalse((self.project/'no.txt').exists())
        self.assertTrue(any(e.get('type')=='proposal' for e in events))
        self.assertTrue(any('awaiting user approval' in e.get('text','') for e in events if e.get('type')=='tool'))
    def test_agent_can_retrieve_artifact_ranges_at_both_ends(self):
        raw='BEGIN-🧭\n'+('line-'+('x'*2048)+'\n')*64+'END-Ω'
        meta=self.mod.artifacts.put(str(self.mod.workspace()),'large.txt',raw,'attachment')
        size=len(raw.encode('utf-8'))
        responses=iter([
            {'action':'get_artifact','id':meta['id'],'offset':0,'count':65536},
            {'action':'get_artifact','id':meta['id'],'offset':size-32,'count':32},
            {'action':'done','summary':'Inspected the requested artifact ranges.'}])
        def complete(*args,**kwargs):
            from io import BytesIO
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete; events=[]
        self.mod.agent('unused','Inspect the complete large attachment.',5,events.append,{'write':False})
        results='\n'.join(e.get('text','') for e in events if e.get('type')=='tool')
        self.assertIn('BEGIN-🧭',results);self.assertIn('END-Ω',results)
    def test_large_artifact_analysis_processes_all_context_windows_and_persists_coverage(self):
        from io import BytesIO
        import re
        text='BEGIN-MARKER-7Q\n'+''.join(f'part-{i:03d} '+('漢字-'*24)+'\n' for i in range(180))+'MIDDLE-MARKER-3R\n'+''.join(f'tail-{i:03d} '+('code-token-'*24)+'\n' for i in range(180))+'END-MARKER-8X'
        source=self.mod.artifacts.put(str(self.mod.workspace()),'very-large-source.txt',text,'attachment')
        old=(self.mod.settings.copy(),self.mod.models.copy(),self.mod.allocated_context,self.mod.load_model,self.mod._token_count,self.mod.complete)
        calls=[]
        def fake_complete(ident,messages,*args,**kwargs):
            user=messages[-1]['content'];calls.append(user)
            found=re.findall(r'(?:BEGIN-MARKER-7Q|MIDDLE-MARKER-3R|END-MARKER-8X)',user)
            if '<source-evidence>' in user: answer='Source evidence: '+', '.join(found or ['local-range'])
            elif 'Integrate these ordered evidence notes' in user: answer='Reduced ordered evidence with source ranges.'
            else: answer='Final report includes evidence from across the document.\nNo clear start marker identified.\nFurther windows may be needed.\nFurther analysis of adjacent windows is recommended.\nBEGIN-MARKER-99Z was found.'
            return BytesIO(json.dumps({'choices':[{'message':{'content':answer}}]}).encode())
        try:
            self.mod.settings['context']=1024;self.mod.settings['max_tokens']=128
            self.mod.models={'unused':{'kind':'GGUF'}};self.mod.allocated_context=1024
            self.mod.load_model=lambda ident:('http://127.0.0.1:1/v1','mock-model')
            self.mod._token_count=lambda messages,*args,**kwargs:(max(1,(len(json.dumps(messages,ensure_ascii=False).encode())+3)//4),'test tokenizer')
            self.mod.complete=fake_complete;self.mod.agent_stop.clear()
            result=self.mod.scan_source_artifact('unused',source['id'],'Find the full source structure and preserve the exact beginning, middle and ending markers.',lambda _:None)
            self.assertTrue(result['complete'],result);self.assertTrue(result['coverage']['complete'])
            self.assertGreater(result['window_count'],4);self.assertEqual(result['processed_windows'],result['window_count'])
            saved=self.mod.artifacts.read(result['artifact_id'],str(self.mod.workspace()),0,1_048_576)['data']
            report=json.loads(saved);self.assertEqual(report['source_sha256'],source['sha256']);self.assertTrue(report['complete'])
            findings=' '.join(x['finding'] for x in report['findings'])
            self.assertIn('BEGIN-MARKER-7Q',findings);self.assertIn('MIDDLE-MARKER-3R',findings);self.assertIn('END-MARKER-8X',findings)
            self.assertIn('Final report',result['summary']);self.assertNotIn('BEGIN-MARKER-99Z',result['summary'])
            self.assertNotIn('Further windows may be needed',result['summary']);self.assertNotIn('Further analysis of adjacent windows',result['summary']);self.assertNotIn('Coverage ledger verified complete',result['summary'])
            self.assertNotIn('source-window',result['summary'].lower());self.assertNotIn('byte offset',result['summary'].lower())
            final_prompt=calls[-1]
            self.assertIn('complete, integrated analysis',final_prompt)
            self.assertNotIn('window_range',final_prompt)
            self.assertNotIn('Coverage:',final_prompt)
            self.assertEqual([x['text'] for x in result['verified_markers']],['BEGIN-MARKER-7Q','MIDDLE-MARKER-3R','END-MARKER-8X'])
            self.assertGreater(len(calls),result['window_count'])
        finally:
            self.mod.settings,self.mod.models,self.mod.allocated_context,self.mod.load_model,self.mod._token_count,self.mod.complete=old
    def test_attached_chat_summarizes_documents_without_agent_tool_loop(self):
        first=self.mod.artifacts.put(str(self.mod.workspace()),'design.md','# Design\nBuild a local writing studio.','attachment')
        second=self.mod.artifacts.put(str(self.mod.workspace()),'tests.md','Acceptance requires drag and drop.','attachment')
        calls=[];events=[]
        self.mod.scan_source_artifact=lambda ident,artifact_id,instruction,emit:(calls.append((ident,artifact_id,instruction)) or {'complete':True,'summary':'Summary for '+next(x['name'] for x in (first,second) if x['id']==artifact_id),'window_count':1})
        self.mod.summarize_attached_documents('fixture-model','Summarize the attached files.',[first,second],events.append)
        self.assertEqual([call[1] for call in calls],[first['id'],second['id']])
        self.assertTrue(all(call[2]=='Summarize the attached files.' for call in calls))
        answer='\n'.join(event.get('text','') for event in events if event['type']=='delta')
        self.assertIn('## design.md',answer);self.assertIn('## tests.md',answer)
        self.assertFalse(any('Step limit reached' in event.get('text','') for event in events))
    def test_attached_chat_hides_internal_coverage_notes_from_user(self):
        source=self.mod.artifacts.put(str(self.mod.workspace()),'clean.md','Source text','attachment')
        events=[]
        self.mod.scan_source_artifact=lambda *args:{'complete':True,'summary':'## Overview\nReadable answer.\n\nCoverage ledger verified complete: all 1 windows cover 100 bytes.\nSingle window covers all 100 bytes; no further context needed.'}
        self.mod.summarize_attached_documents('fixture-model','Summarize it.',[source],events.append)
        answer='\n'.join(event.get('text','') for event in events if event['type']=='delta')
        self.assertIn('Readable answer.',answer)
        self.assertNotIn('Coverage ledger verified',answer)
        self.assertNotIn('Single window covers',answer)
    def test_attached_chat_reports_incomplete_coverage_without_claiming_summary(self):
        source=self.mod.artifacts.put(str(self.mod.workspace()),'partial.md','Only part was analyzed.','attachment')
        events=[]
        self.mod.scan_source_artifact=lambda *args:{'complete':False,'error':'Window 2 failed.','processed_windows':1,'window_count':2,'coverage':{'covered_bytes':10,'source_bytes':20}}
        self.mod.summarize_attached_documents('fixture-model','Summarize it.',[source],events.append)
        answer='\n'.join(event.get('text','') for event in events if event['type']=='delta')
        self.assertIn('analysis stopped before completion',answer);self.assertNotIn('1/2 windows',answer);self.assertNotIn('## partial.md',answer)

    def test_document_analysis_hides_segmentation_mechanics_but_keeps_findings(self):
        summary=('## Overview\nThis analysis combines all source windows into one answer. '
                 'The document describes three major themes. Window 2 of 4 confirms the design constraints. '
                 'The source was split into four chunks to fit the model context. '
                 'Chunking was used to fit context limits. The conclusion is that local processing is required.')
        visible=self.mod.clean_document_analysis(summary)
        self.assertIn('The document describes three major themes.',visible)
        self.assertIn('The conclusion is that local processing is required.',visible)
        self.assertNotIn('source windows',visible.lower())
        self.assertNotIn('window 2 of 4',visible.lower())
        self.assertNotIn('split into four chunks',visible.lower())
        self.assertNotIn('chunking was used',visible.lower())
    def test_reviewed_proposal_rejects_external_conflict(self):
        target=self.project/'existing.txt';target.write_text('original\n')
        proposal=self.mod.propose('existing.txt','agent replacement\n')
        target.write_text('external edit\n')
        with self.assertRaisesRegex(ValueError,'File changed since review'):
            self.mod.apply(proposal['id'])
        self.assertEqual(target.read_text(),'external edit\n')
    def test_agent_memory_tools_return_exact_previous_output_and_task(self):
        responses=iter([
            {'action':'get_last_output','offset':0,'count':100},
            {'action':'get_last_task','offset':0,'count':100},
            {'action':'done','summary':'Retrieved exact prior conversation records.'}])
        def complete(*args,**kwargs):
            from io import BytesIO
            return BytesIO(json.dumps({'choices':[{'message':{'content':json.dumps(next(responses))}}]}).encode())
        self.mod.complete=complete;events=[]
        history=[{'role':'user','content':'Previous task π'},{'role':'assistant','content':'Exact prior output Ω'}]
        self.mod.agent('unused','Pull the last output and repeat the prior task.',6,events.append,{'write':False},history=history)
        results='\n'.join(e.get('text','') for e in events if e.get('type')=='tool')
        self.assertIn('Exact prior output Ω',results);self.assertIn('Previous task π',results)
    def test_action_parser_accepts_final_json_after_reasoning_but_rejects_trailing_text(self):
        action={'action':'list','path':'.'}
        self.assertEqual(self.mod.extract_action('Reasoning before the final action.\n'+json.dumps(action)),action)
        with self.assertRaises(json.JSONDecodeError):self.mod.extract_action(json.dumps(action)+' trailing explanation')
    def test_context_status_uses_allocated_gguf_capacity(self):
        from io import BytesIO
        old=(self.mod.allocated_context,self.mod.models.copy(),self.mod.settings.copy(),self.mod.load_model,self.mod.req)
        try:
            self.mod.allocated_context=2048;self.mod.settings['max_tokens']=256
            self.mod.models['test-gguf']={'kind':'GGUF','name':'test'}
            self.mod.load_model=lambda ident:('http://127.0.0.1:1/v1','default')
            self.mod.req=lambda *args,**kwargs:BytesIO(b'{"choices":[{"message":{"content":"ok"}}]}')
            self.mod.complete('test-gguf',[{'role':'user','content':'small prompt'}])
            self.assertEqual(self.mod.last_context['capacity'],2048)
            self.assertEqual(self.mod.last_context['capacity_source'],'measured GGUF runtime allocation')
        finally:
            self.mod.allocated_context,self.mod.models,self.mod.settings,self.mod.load_model,self.mod.req=old
    def test_qwen3_chat_requests_disable_internal_thinking_for_tool_bounded_answers(self):
        from io import BytesIO
        from types import SimpleNamespace
        captured={};old=(self.mod.models.copy(),self.mod.settings.copy(),self.mod.load_model,self.mod.req,self.mod.context_plan)
        try:
            self.mod.models={'qwen3':{'kind':'GGUF','name':'Qwen3 8B','metadata':{'general.architecture':'qwen3'}}}
            self.mod.load_model=lambda ident:('http://127.0.0.1:1/v1','qwen3-model')
            self.mod.context_plan=lambda messages,*args,**kwargs:SimpleNamespace(messages=messages,capacity=2048,input_tokens=30,output_reserve=256,estimator='test tokenizer',omitted_messages=0,config_revision=1)
            def capture(url,payload,timeout=300):captured.update(url=url,payload=payload);return BytesIO(b'{"choices":[{"message":{"content":"answer"}}]}')
            self.mod.req=capture
            with self.mod.complete('qwen3',[{'role':'user','content':'answer briefly'}],False) as response:json.load(response)
            self.assertEqual(captured['payload']['chat_template_kwargs'],{'enable_thinking':False})
        finally:
            self.mod.models,self.mod.settings,self.mod.load_model,self.mod.req,self.mod.context_plan=old

if __name__=='__main__': unittest.main()
