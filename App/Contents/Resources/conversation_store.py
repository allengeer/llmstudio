"""Transactional, project-scoped conversation and run journal."""
import hashlib, json, sqlite3, time, uuid
from contextlib import contextmanager
from pathlib import Path

MODES=('chat','agent','coding')
class ConversationStore:
    def __init__(self,data_dir):
        data_dir=Path(data_dir)
        data_dir.mkdir(parents=True,exist_ok=True)
        self.db=data_dir/'conversations.sqlite3'
        with self.connect() as c:
            c.executescript('''
            CREATE TABLE IF NOT EXISTS conversations(id TEXT PRIMARY KEY, scope TEXT NOT NULL, mode TEXT NOT NULL, created REAL NOT NULL, updated REAL NOT NULL, state TEXT NOT NULL DEFAULT 'idle');
            CREATE TABLE IF NOT EXISTS active_conversations(scope TEXT NOT NULL, mode TEXT NOT NULL, conversation_id TEXT NOT NULL, PRIMARY KEY(scope,mode));
            CREATE TABLE IF NOT EXISTS messages(id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, position INTEGER NOT NULL, role TEXT NOT NULL, content TEXT NOT NULL, state TEXT NOT NULL, updated REAL NOT NULL, UNIQUE(conversation_id,position));
            CREATE TABLE IF NOT EXISTS runs(id TEXT PRIMARY KEY, conversation_id TEXT NOT NULL, started REAL NOT NULL, completed REAL, state TEXT NOT NULL, task TEXT NOT NULL, detail TEXT NOT NULL DEFAULT '');
            CREATE TABLE IF NOT EXISTS run_events(id TEXT PRIMARY KEY, run_id TEXT NOT NULL, sequence INTEGER NOT NULL, event TEXT NOT NULL, created REAL NOT NULL);
            CREATE INDEX IF NOT EXISTS conversations_scope_time ON conversations(scope,updated);
            CREATE INDEX IF NOT EXISTS events_run_seq ON run_events(run_id,sequence);
            ''')
    @contextmanager
    def connect(self):
        c=sqlite3.connect(self.db,timeout=20)
        try:
            c.execute('PRAGMA journal_mode=WAL'); c.execute('PRAGMA foreign_keys=ON')
            yield c; c.commit()
        except Exception: c.rollback(); raise
        finally: c.close()
    def _new_conversation(self,c,scope,mode,state='idle'):
        ident=uuid.uuid4().hex; now=time.time()
        c.execute('INSERT INTO conversations VALUES(?,?,?,?,?,?)',(ident,scope,mode,now,now,state))
        c.execute('INSERT INTO active_conversations VALUES(?,?,?) ON CONFLICT(scope,mode) DO UPDATE SET conversation_id=excluded.conversation_id',(scope,mode,ident))
        return ident
    def sync(self,scope,histories,state='idle'):
        normalized={m:[x for x in histories.get(m,[]) if isinstance(x,dict) and x.get('role') in ('user','assistant')] for m in MODES}
        with self.connect() as c:
            for mode,items in normalized.items():
                row=c.execute('SELECT conversation_id FROM active_conversations WHERE scope=? AND mode=?',(scope,mode)).fetchone()
                ident=row[0] if row else None
                old=[] if not ident else [(x[0],x[1],x[2]) for x in c.execute('SELECT id,role,content FROM messages WHERE conversation_id=? ORDER BY position',(ident,))]
                changed=False
                if ident and len(items)<len(old): changed=True
                elif ident:
                    for i,m in enumerate(items[:len(old)]):
                        if old[i][1]!=m['role']:
                            changed=True; break
                        # The trailing assistant message is persisted while it
                        # streams. Its content changing in place is an update,
                        # not a fork of the conversation. Edits to earlier
                        # messages still fork to preserve the prior record.
                        if old[i][2]!=str(m.get('content','')) and not (i==len(old)-1 and i==len(items)-1 and m['role']=='assistant'):
                            changed=True; break
                if not ident or changed: ident=self._new_conversation(c,scope,mode,state)
                now=time.time()
                for pos,m in enumerate(items):
                    existing=c.execute('SELECT id FROM messages WHERE conversation_id=? AND position=?',(ident,pos)).fetchone()
                    mid=existing[0] if existing else uuid.uuid4().hex
                    c.execute('INSERT INTO messages VALUES(?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET role=excluded.role,content=excluded.content,state=excluded.state,updated=excluded.updated',(mid,ident,pos,m['role'],str(m.get('content','')),state,now))
                c.execute('UPDATE conversations SET updated=?,state=? WHERE id=?',(now,state,ident))
        return self.load(scope)
    def load(self,scope):
        result={m:[] for m in MODES}
        with self.connect() as c:
            for mode in MODES:
                row=c.execute('SELECT conversation_id FROM active_conversations WHERE scope=? AND mode=?',(scope,mode)).fetchone()
                if row: result[mode]=[{'role':x[0],'content':x[1]} for x in c.execute('SELECT role,content FROM messages WHERE conversation_id=? ORDER BY position',(row[0],))]
        return {'histories':result}
    def current_id(self,scope,mode):
        with self.connect() as c: row=c.execute('SELECT conversation_id FROM active_conversations WHERE scope=? AND mode=?',(scope,mode)).fetchone()
        return row[0] if row else None
    def begin_run(self,scope,mode,task):
        with self.connect() as c:
            row=c.execute('SELECT conversation_id FROM active_conversations WHERE scope=? AND mode=?',(scope,mode)).fetchone()
            ident=row[0] if row else self._new_conversation(c,scope,mode,'running')
            run=uuid.uuid4().hex; c.execute('INSERT INTO runs VALUES(?,?,?,?,?,?,?)',(run,ident,time.time(),None,'running',str(task),'{}'))
        return run
    def event(self,run_id,sequence,event):
        with self.connect() as c: c.execute('INSERT INTO run_events VALUES(?,?,?,?,?)',(uuid.uuid4().hex,run_id,sequence,json.dumps(event,ensure_ascii=False),time.time()))
    def end_run(self,run_id,state,detail=''):
        with self.connect() as c: c.execute('UPDATE runs SET state=?,completed=?,detail=? WHERE id=?',(state,time.time(),str(detail),run_id))
    def recent(self,scope,limit=30):
        with self.connect() as c:
            rows=c.execute('''SELECT c.id,c.mode,c.created,c.updated,c.state,
                (SELECT content FROM messages WHERE conversation_id=c.id AND role='user' ORDER BY position LIMIT 1),
                (SELECT content FROM messages WHERE conversation_id=c.id ORDER BY position DESC LIMIT 1)
                FROM conversations c WHERE c.scope=? ORDER BY c.updated DESC LIMIT ?''',(scope,min(100,max(1,int(limit))))).fetchall()
        return [{'id':r[0],'mode':r[1],'created':r[2],'updated':r[3],'state':r[4],'title':(r[5] or r[6] or 'New conversation')[:120],'preview':(r[6] or '')[:240]} for r in rows]
    def open_conversation(self,scope,mode,ident):
        with self.connect() as c:
            row=c.execute('SELECT id FROM conversations WHERE id=? AND scope=? AND mode=?',(ident,scope,mode)).fetchone()
            if not row: raise ValueError('Conversation is not available in the current project and mode.')
            c.execute('INSERT INTO active_conversations(scope,mode,conversation_id) VALUES(?,?,?) ON CONFLICT(scope,mode) DO UPDATE SET conversation_id=excluded.conversation_id',(scope,mode,ident))
            messages=[{'role':r[0],'content':r[1]} for r in c.execute('SELECT role,content FROM messages WHERE conversation_id=? ORDER BY position',(ident,))]
        return messages
