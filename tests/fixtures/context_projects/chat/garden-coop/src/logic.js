export function filterItems(items, query='', category='all'){const q=query.trim().toLowerCase();return items.filter(x=>(category==='all'||x.category===category)&&(`${x.name} ${x.owner} ${x.detail}`.toLowerCase().includes(q)));}
export function statusCounts(items){return items.reduce((out,x)=>{out[x.status]=(out[x.status]||0)+1;return out;},{});}
