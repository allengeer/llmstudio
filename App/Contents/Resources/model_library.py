import fnmatch, json, os, re
from pathlib import Path
BASE=Path(__file__).resolve().parent
CATALOG=json.loads((BASE/'model_catalog.json').read_text())
RUNTIME={'language':'llama.cpp / MLX-LM','retrieval':'Embedding / reranker adapter','voice':'Audio / voice adapter','image':'ComfyUI / MFLUX','materials':'ComfyUI / Tatami','audio':'MLX audio adapter','video':'MLX video / ComfyUI','3d':'TRELLIS / native 3D adapter','vision':'MLX / Core ML','ocr':'OCR adapter','rigging':'UniRig','mocap':'GVHMR','splat':'SHARP / VGGT','weather':'Aurora','geo':'Prithvi','timeseries':'Forecasting adapter','training':'MLX-LM / MFLUX'}
WEIGHTS={'.gguf','.safetensors','.bin','.pt','.pth','.ckpt','.onnx','.mlmodel','.weights','.mlmodelc'}
def is_weight(path):
    return path.suffix.lower() in WEIGHTS and not path.name.startswith('._')
def valid_gguf(path):
    try:
        with path.open('rb') as f: return f.read(4)==b'GGUF' and path.stat().st_size>=24
    except OSError: return False
def specialist_path(path,root):
    rel=path.relative_to(root)
    if not rel.parts:return False
    top=rel.parts[0].lower()
    for row in CATALOG:
        folder=row['folder']
        if folder and row['group']!='language' and row['group']!='training' and top==folder.split('/')[0].lower(): return True
    name=path.name.lower()
    return any(x in name for x in ('embedding','reranker','mmproj','mtp-','projector','token2wav','minicpm-o','controlnet','flux-','flux.','wan2','stable-audio','ace-step','ltx','qwen3-tts','glm-ocr','esrgan','demucs'))
def inventory(root):
    root=Path(root).expanduser(); result=[]
    for i,row in enumerate(CATALOG):
        folder=row['folder']; patterns=row['patterns']; paths=[]
        if folder: paths=[root/folder]
        else:
            snapshots=root/'.hf-hub'/('models--'+row['repo'].replace('/','--'))/'snapshots'
            try: paths=sorted((x for x in snapshots.iterdir() if x.is_dir()),key=lambda x:x.stat().st_mtime,reverse=True)
            except OSError: pass
        best=None
        for base in paths:
            try:
                if not base.is_dir():continue
                if row['exact'] and patterns:
                    matches=[base/name for name in patterns if (base/name).is_file()]
                else:
                    matches=[]
                    for d,dirs,files in os.walk(base,followlinks=False):
                        dirs[:]=[x for x in dirs if not x.startswith('.')]
                        for f in files:
                            x=Path(d)/f; rel=x.relative_to(base).as_posix()
                            if f.startswith('.') or not x.is_file():continue
                            if patterns and not any(fnmatch.fnmatchcase(rel,pat) for pat in patterns):continue
                            matches.append(x)
                weights=[x for x in matches if is_weight(x) and (x.suffix.lower()!='.gguf' or valid_gguf(x))]
                size=sum(x.stat().st_size for x in weights)
                expected=len(patterns) if row['exact'] and patterns else None
                present=sum(x.stat().st_size>0 and (x.suffix.lower()!='.gguf' or valid_gguf(x)) for x in matches)
                state=('Files present' if expected is not None and present==expected else 'Partial files' if expected is not None and present else 'Weights detected' if weights else 'Not detected')
                item=(len(weights),size,state,str(base),present,expected)
                if best is None or (item[4],item[1])>(best[4],best[1]):best=item
            except OSError:continue
        count,size,state,location,present,expected=best or (0,0,'Not detected',str(paths[0]) if paths else str(root/'.hf-hub'),0,len(patterns) if row['exact'] and patterns else None)
        result.append(dict(id=str(i),name=row['label'],group=row['group'],runtime=RUNTIME.get(row['group'],'Specialist adapter'),state=state,path=location,bytes=size,files=count,expected=expected,present=present,repo=row['repo']))
    return result
