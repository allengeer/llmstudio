import React, {useEffect,useMemo,useState} from 'react';
import {createRoot} from 'react-dom/client';
import config from './config.js';
import {seedItems} from './data.js';
import './styles.css';
function App(){
  const [items,setItems]=useState(seedItems),[query,setQuery]=useState(''),[category,setCategory]=useState('all'),[selected,setSelected]=useState(seedItems[0]),[notice,setNotice]=useState('Local fixture data loaded');
  useEffect(()=>{if(!config.backend)return;fetch('/api/items').then(r=>{if(!r.ok)throw new Error('API unavailable');return r.json()}).then(d=>{setItems(d.items);setSelected(d.items[0]);setNotice('Connected to local API')}).catch(()=>setNotice('API unavailable · showing fixture data'))},[]);
  const categories=useMemo(()=>['all',...new Set(items.map(x=>x.category))],[items]);
  const visible=items.filter(x=>(category==='all'||x.category===category)&&(`${x.name} ${x.detail} ${x.owner}`.toLowerCase().includes(query.toLowerCase())));
  return <main className="shell"><header><div className="brand"><img src="/mark.svg" alt=""/><div><p className="eyebrow">{config.area}</p><h1>{config.name}</h1></div></div><span className="local">Local context project</span></header>
    <section className="intro"><div><p className="eyebrow">Workspace snapshot</p><h2>{config.purpose}</h2><p className="muted">Built for {config.audience.toLowerCase()}.</p></div><button onClick={()=>setNotice('Primary action recorded in this local demo')}>Create item</button></section>
    <section className="stats" aria-label="Project summary"><article><b>{items.length}</b><span>records</span></article><article><b>{items.filter(x=>x.status==='needs-review').length}</b><span>needs review</span></article><article><b>{items.filter(x=>x.status==='blocked').length}</b><span>blocked</span></article></section>
    <section className="workspace"><div className="list-panel"><div className="controls"><label>Search records<input value={query} onChange={e=>setQuery(e.target.value)} placeholder="Search name, owner, detail"/></label><label>Category<select value={category} onChange={e=>setCategory(e.target.value)}>{categories.map(x=><option key={x} value={x}>{x}</option>)}</select></label></div><p className="notice" role="status">{notice}</p><div className="records">{visible.map(item=><button className={'record '+(selected?.id===item.id?'selected':'')} key={item.id} onClick={()=>setSelected(item)}><span><b>{item.name}</b><small>{item.category} · {item.owner}</small></span><em className={'status '+item.status}>{item.status}</em></button>)}{!visible.length&&<p className="empty">No matching records. Clear the search or choose another category.</p>}</div></div>
    <aside className="detail"><p className="eyebrow">Selected record</p>{selected?<><h3>{selected.name}</h3><p>{selected.detail}</p><dl><dt>Reference</dt><dd>{selected.id}</dd><dt>Owner</dt><dd>{selected.owner}</dd><dt>Status</dt><dd>{selected.status}</dd></dl></>:<p>Select a record to view details.</p>}</aside></section>
    <footer><span>Mode context: {config.mode}</span><span>Fixture data only · no external services</span></footer></main>
}
createRoot(document.getElementById('root')).render(<App/>);
