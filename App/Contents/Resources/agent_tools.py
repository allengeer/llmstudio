"""Local agent terminal and public web tools; no third-party packages."""
import http.client, ipaddress, os, re, selectors, signal, socket, ssl, subprocess, time, tempfile, hashlib
from html.parser import HTMLParser
from urllib.parse import urlsplit, urljoin, urlencode, parse_qs


def run_terminal(command, cwd, stop, timeout=120):
    if not isinstance(command,str) or not command.strip() or len(command)>16000: raise ValueError('Invalid shell command.')
    env={k:v for k,v in os.environ.items() if k in {'HOME','PATH','USER','LOGNAME','LANG','LC_ALL','TMPDIR','TERM','SHELL'} or k.startswith('LC_')}
    env['PATH']='/opt/homebrew/bin:/usr/local/bin:'+env.get('PATH','/usr/bin:/bin')
    env['GIT_TERMINAL_PROMPT']='0'; env['TERM']='dumb'
    shell='/bin/zsh' if os.path.isfile('/bin/zsh') else '/bin/bash'
    p=subprocess.Popen([shell,'-c',command],cwd=cwd,env=env,stdin=subprocess.DEVNULL,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,start_new_session=True)
    output=bytearray(); limit=50000; total=0; reason=None; deadline=time.monotonic()+timeout
    sel=selectors.DefaultSelector(); sel.register(p.stdout,selectors.EVENT_READ)
    try:
        while sel.get_map() or p.poll() is None:
            if stop.is_set() or time.monotonic()>=deadline:
                reason='cancelled' if stop.is_set() else 'timeout'; break
            for key,_ in sel.select(.15):
                chunk=os.read(key.fd,8192)
                if not chunk: sel.unregister(key.fileobj); continue
                total+=len(chunk); output.extend(chunk)
                if len(output)>limit: del output[:-limit]
        if reason:
            try: os.killpg(p.pid,signal.SIGKILL)
            except ProcessLookupError: pass
        p.wait(timeout=5)
    finally:
        sel.close(); p.stdout.close()
        if p.poll() is None:
            try: os.killpg(p.pid,signal.SIGKILL)
            except ProcessLookupError: pass
            p.wait()
    return {'command':command,'cwd':str(cwd),'exit_code':p.returncode,'status':reason or ('success' if p.returncode==0 else 'failed'),'output':output.decode('utf-8','replace'),'truncated':total>limit}

class PageText(HTMLParser):
    def __init__(self): super().__init__(convert_charrefs=True); self.parts=[]; self.skip=0
    def handle_starttag(self,tag,attrs):
        if tag in ('script','style','noscript','svg'): self.skip+=1
        elif not self.skip and tag in ('p','div','li','br','h1','h2','h3','h4','tr','pre'): self.parts.append('\n')
    def handle_endtag(self,tag):
        if tag in ('script','style','noscript','svg') and self.skip: self.skip-=1
        elif not self.skip and tag in ('p','div','li','h1','h2','h3','h4','tr','pre'): self.parts.append('\n')
    def handle_data(self,data):
        if not self.skip: self.parts.append(data)
    def text(self): return re.sub(r'\n\s*\n+','\n\n',re.sub(r'[ \t]+',' ',''.join(self.parts))).strip()

class PinnedHTTPS(http.client.HTTPSConnection):
    def __init__(self,host,ip,port): super().__init__(host,port,timeout=15,context=ssl.create_default_context()); self.ip=ip
    def connect(self):
        raw=socket.create_connection((self.ip,self.port),self.timeout)
        try: self.sock=self._context.wrap_socket(raw,server_hostname=self.host)
        except Exception: raw.close(); raise

def public_target(url):
    if not isinstance(url,str) or len(url)>4000 or any(ord(c)<32 for c in url): raise ValueError('Invalid URL.')
    u=urlsplit(url)
    if u.scheme!='https' or not u.hostname or u.username or u.password or u.port not in (None,443): raise ValueError('Only public HTTPS URLs on port 443 are allowed.')
    ips=list(dict.fromkeys(x[4][0] for x in socket.getaddrinfo(u.hostname,443,type=socket.SOCK_STREAM)))
    if not ips or any(not ipaddress.ip_address(ip).is_global or ipaddress.ip_address(ip).is_multicast for ip in ips): raise ValueError('Private, local and non-public network addresses are blocked.')
    return u,ips

def get_page(url, max_bytes=32*1024*1024):
    for _ in range(5):
        u,ips=public_target(url); path=u.path or '/'; path+=('?'+u.query) if u.query else ''
        conn=None; last=None
        for ip in ips[:4]:
            try:
                conn=PinnedHTTPS(u.hostname,ip,443); conn.request('GET',path,headers={'User-Agent':'Mozilla/5.0 (compatible; LLM Coding Studio/0.2)','Accept':'text/html,text/plain,application/json,application/xml','Accept-Encoding':'identity'}); r=conn.getresponse(); break
            except (OSError,http.client.HTTPException) as e:
                last=e
                if conn: conn.close()
        else: raise RuntimeError('Web connection failed: '+str(last))
        try:
            if r.status in (301,302,303,307,308):
                location=r.getheader('Location')
                if not location: raise RuntimeError('Redirect without destination.')
                url=urljoin(url,location); continue
            if r.status>=400: raise RuntimeError(f'Web HTTP {r.status} for {url}')
            ct=r.getheader('Content-Type','').lower()
            if ct and not any(t in ct for t in ('text/','json','xml','javascript')): raise ValueError('Unsupported web content type: '+ct)
            if r.getheader('Content-Encoding','identity').lower()!='identity': raise ValueError('Unsupported web response encoding.')
            encoding=r.headers.get_content_charset() or 'utf-8'; size=0; digest=hashlib.sha256()
            with tempfile.TemporaryFile() as f:
                while True:
                    chunk=r.read(min(65536,max_bytes-size+1))
                    if not chunk: break
                    size+=len(chunk)
                    if size>max_bytes: return url,ct,'',True,{'bytes':size,'sha256':None,'encoding':encoding,'reason':'configured transfer byte limit exceeded'},None
                    digest.update(chunk); f.write(chunk)
                f.seek(0); raw=f.read()
            try: content=raw.decode(encoding,'replace')
            except LookupError: content=raw.decode('utf-8','replace'); encoding='utf-8 (unknown charset fallback)'
            return url,ct,content,False,{'bytes':size,'sha256':digest.hexdigest(),'encoding':encoding,'headers':dict(r.headers.items())},raw
        finally: conn.close()
    raise ValueError('Too many web redirects.')

def fetch_web(url, store=None, scope=None):
    final,ct,content,cut,transfer,raw=get_page(url)
    if cut: return {'url':final,'complete':False,'truncated':True,'transfer':transfer,'text':'Download exceeded the configured transfer limit.'}
    if 'html' in ct or '<html' in content[:1000].lower():
        parser=PageText(); parser.feed(content); content=parser.text()
    meta=None
    raw_meta=None
    if store is not None:
        raw_meta=store.put(str(scope),final+' (raw response)',raw,'web-raw',ct or 'application/octet-stream',{'final_url':final,'transfer':transfer})
        meta=store.put(str(scope),final,content,'web-text','text/plain; charset=utf-8',{'final_url':final,'raw_artifact_id':raw_meta['id'],'raw_sha256':raw_meta['sha256'],'transfer':transfer})
    return {'url':final,'complete':True,'text':content[:6000],'text_chars':len(content),'truncated':len(content)>6000,'artifact_id':meta['id'] if meta else None,'raw_artifact_id':raw_meta['id'] if raw_meta else None,'sha256':meta['sha256'] if meta else transfer['sha256'],'transfer':transfer}

class Results(HTMLParser):
    def __init__(self): super().__init__(convert_charrefs=True); self.items=[]; self.current=None
    def handle_starttag(self,tag,attrs):
        a=dict(attrs)
        if tag=='a' and 'result__a' in a.get('class','').split(): self.current={'url':a.get('href',''),'title':''}
    def handle_data(self,data):
        if self.current: self.current['title']+=data
    def handle_endtag(self,tag):
        if tag=='a' and self.current:
            item=self.current; self.current=None; u=urljoin('https://duckduckgo.com',item['url']); parsed=urlsplit(u)
            if parsed.hostname and (parsed.hostname=='duckduckgo.com' or parsed.hostname.endswith('.duckduckgo.com')): u=parse_qs(parsed.query).get('uddg',[u])[0]
            if u.startswith('https://'): self.items.append({'url':u,'title':item['title'].strip()})

def search_web(query):
    if not isinstance(query,str) or not query.strip() or len(query)>400: raise ValueError('Search query must be 1–400 characters.')
    url='https://html.duckduckgo.com/html/?'+urlencode({'q':query}); final,ct,content,cut,_,_=get_page(url); parser=Results(); parser.feed(content)
    if not parser.items: return {'query':query,'results':[],'warning':'No parsed results; search may be blocked or provider markup changed. Try fetching a known public documentation URL.'}
    return {'query':query,'results':parser.items[:10]}
