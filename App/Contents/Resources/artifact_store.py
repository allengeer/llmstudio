"""Project-scoped durable source/artifact storage with bounded range access."""
import hashlib, json, os, sqlite3, time, uuid
from contextlib import contextmanager
from pathlib import Path

class ArtifactStore:
    def __init__(self, data_dir):
        self.root=Path(data_dir)/'artifacts'; self.root.mkdir(parents=True,exist_ok=True)
        self.db=Path(data_dir)/'artifacts.sqlite3'
        with self.connect() as c:
            c.execute('''CREATE TABLE IF NOT EXISTS artifacts(
                id TEXT PRIMARY KEY, scope TEXT NOT NULL, kind TEXT NOT NULL,
                name TEXT NOT NULL, mime TEXT NOT NULL, size INTEGER NOT NULL,
                sha256 TEXT NOT NULL, path TEXT NOT NULL, created REAL NOT NULL,
                complete INTEGER NOT NULL, metadata TEXT NOT NULL)''')
            c.execute('CREATE INDEX IF NOT EXISTS artifacts_scope_time ON artifacts(scope,created)')
    @contextmanager
    def connect(self):
        c=sqlite3.connect(self.db,timeout=20)
        try:
            c.execute('PRAGMA journal_mode=WAL')
            yield c
            c.commit()
        except Exception:
            c.rollback(); raise
        finally: c.close()
    def put(self, scope, name, data, kind='source', mime='text/plain; charset=utf-8', metadata=None, complete=True):
        if isinstance(data,str): data=data.encode('utf-8')
        if not isinstance(data,(bytes,bytearray)): raise TypeError('Artifact data must be bytes or text.')
        data=bytes(data); ident=uuid.uuid4().hex; digest=hashlib.sha256(data).hexdigest()
        path=self.root/(ident+'.bin'); tmp=self.root/(ident+'.tmp')
        with open(tmp,'wb') as f: f.write(data); f.flush(); os.fsync(f.fileno())
        os.replace(tmp,path)
        try:
            with self.connect() as c:
                c.execute('INSERT INTO artifacts VALUES(?,?,?,?,?,?,?,?,?,?,?)',(ident,scope,kind,name,mime,len(data),digest,str(path),time.time(),int(complete),json.dumps(metadata or {},ensure_ascii=False)))
        except Exception:
            path.unlink(missing_ok=True); raise
        return self.get_meta(ident,scope)
    def get_meta(self, ident, scope):
        with self.connect() as c: row=c.execute('SELECT id,scope,kind,name,mime,size,sha256,created,complete,metadata FROM artifacts WHERE id=? AND scope=?',(ident,scope)).fetchone()
        if not row: raise KeyError('Artifact not found in this project/conversation scope.')
        keys=('id','scope','kind','name','mime','size','sha256','created','complete','metadata'); out=dict(zip(keys,row)); out['metadata']=json.loads(out['metadata']); return out
    def read(self, ident, scope, offset=0, count=65536):
        meta=self.get_meta(ident,scope)
        if offset<0 or count<0: raise ValueError('Range must be non-negative.')
        with self.connect() as c: path=c.execute('SELECT path FROM artifacts WHERE id=?',(ident,)).fetchone()[0]
        with open(path,'rb') as f: f.seek(offset); data=f.read(min(count,1_048_576))
        return {'artifact':meta,'offset':offset,'end':offset+len(data),'data':data}
    def list(self, scope, limit=100):
        with self.connect() as c: rows=c.execute('SELECT id FROM artifacts WHERE scope=? ORDER BY created DESC LIMIT ?',(scope,min(1000,max(1,limit)))).fetchall()
        return [self.get_meta(x[0],scope) for x in rows]
