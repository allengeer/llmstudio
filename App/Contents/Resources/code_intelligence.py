"""Exact local source traversal and lexical navigation with versioned ranges."""
import hashlib, re, time
from pathlib import Path

class SourceIndex:
    def __init__(self, root): self.root=Path(root).resolve(); self.cache={}
    def path(self, rel):
        if not isinstance(rel,str) or Path(rel).is_absolute() or '..' in Path(rel).parts: raise ValueError('Use a relative source path.')
        p=(self.root/rel).resolve()
        if not p.is_relative_to(self.root) or p.is_symlink(): raise ValueError('Source path escapes workspace or is a symlink.')
        return p
    def load(self, rel):
        p=self.path(rel); raw=p.read_bytes(); text=raw.decode('utf-8'); ver=hashlib.sha256(raw).hexdigest()
        if self.cache.get(rel,{}).get('version')!=ver:
            lines=text.splitlines(keepends=True); offsets=[]; n=0
            for line in lines: offsets.append(n); n+=len(line.encode('utf-8'))
            symbols=[]
            pat=re.compile(r'^\s*(?:def|class|async\s+def|function|interface|type|struct|enum|func|fn|const|let|var)\s+([\w$]+)',re.M)
            for m in pat.finditer(text):
                line=text.count('\n',0,m.start())+1
                symbols.append({'name':m.group(1),'line':line,'byte_offset':len(text[:m.start()].encode('utf-8')),'kind':m.group(0).strip().split()[0]})
            self.cache[rel]={'version':ver,'text':text,'lines':lines,'offsets':offsets,'symbols':symbols,'size':len(raw)}
        return self.cache[rel]
    def stat(self, rel):
        x=self.load(rel); return {'path':rel,'version':x['version'],'bytes':x['size'],'lines':len(x['lines']),'symbols':len(x['symbols'])}
    def read_lines(self, rel, start=1, count=200):
        x=self.load(rel); start=max(1,int(start)); count=min(2000,max(1,int(count))); end=min(len(x['lines']),start+count-1)
        return {'path':rel,'version':x['version'],'start_line':start,'end_line':end,'text':''.join(x['lines'][start-1:end]),'total_lines':len(x['lines'])}
    def search(self, rel, query, regex=False, limit=1000, timeout_seconds=2):
        x=self.load(rel); limit=min(5000,max(1,int(limit))); started=time.monotonic();
        if regex:
            if len(query)>512: raise ValueError('Regular expressions are limited to 512 characters.')
            # The stdlib engine has no per-match timeout. Reject nested or
            # alternation-heavy quantified groups that can backtrack explosively.
            if re.search(r'\((?:[^()]|\\.)*[+*{](?:[^()]|\\.)*\)[+*{]',query) or re.search(r'\([^)]*\|[^)]*\)[+*{]',query):
                raise ValueError('This regular expression has an unsafe nested quantifier or quantified alternation.')
            try: pat=re.compile(query)
            except re.error as e: raise ValueError('Invalid regular expression: '+str(e))
        else: pat=re.compile(re.escape(query))
        hits=[]
        for i,line in enumerate(x['lines'],1):
            if time.monotonic()-started>timeout_seconds: return {'path':rel,'version':x['version'],'matches':hits,'complete':False,'continuation_line':i}
            if regex and len(line)>200_000: return {'path':rel,'version':x['version'],'matches':hits,'complete':False,'continuation_line':i,'reason':'oversize line skipped for bounded regex execution'}
            for m in pat.finditer(line):
                hits.append({'line':i,'column':m.start()+1,'match':m.group(0)[:500],'context':line.rstrip('\r\n')[:2000]})
                if len(hits)>=limit: return {'path':rel,'version':x['version'],'matches':hits,'complete':False,'continuation_line':i}
        return {'path':rel,'version':x['version'],'matches':hits,'complete':True,'continuation_line':None}
    def symbols(self, rel):
        x=self.load(rel); return {'path':rel,'version':x['version'],'symbols':x['symbols']}
    def find_definition(self, rel, name):
        x=self.load(rel); return {'path':rel,'version':x['version'],'definitions':[s for s in x['symbols'] if s['name']==name]}
    def find_references(self, rel, name, limit=1000):
        x=self.load(rel); return self.search(rel,r'(?<![\w$])'+re.escape(name)+r'(?![\w$])',True,limit)
