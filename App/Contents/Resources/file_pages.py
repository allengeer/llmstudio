"""Unbounded-size UTF-8 file editing with bounded page memory and atomic byte-range saves."""
import os, shutil, stat, tempfile
from pathlib import Path

PAGE_BYTES = 1024 * 1024

def version(s):
    return ':'.join(str(x) for x in (s.st_dev,s.st_ino,s.st_size,s.st_mtime_ns,s.st_ctime_ns))

def read_page(path, offset=0, count=PAGE_BYTES):
    path=Path(path); count=int(count); offset=int(offset)
    if count <= 0 or offset < 0: raise ValueError('Invalid page range.')
    # Bound each transfer, not the file size. All offsets remain accessible.
    count=min(count,PAGE_BYTES)
    with path.open('rb') as f:
        before=os.fstat(f.fileno()); size=before.st_size
        if not stat.S_ISREG(before.st_mode): raise ValueError('Not a regular file.')
        offset=min(offset,size); f.seek(offset)
        # Align arbitrary jumps to the next UTF-8 character boundary.
        while offset<size:
            c=f.read(1)
            if not c or c[0]&0xc0 != 0x80: break
            offset+=1
        f.seek(offset); data=f.read(count)
        try: content=data.decode('utf-8')
        except UnicodeDecodeError as e:
            if e.reason=='unexpected end of data' and offset+len(data)<size:
                if e.start==0:
                    data+=f.read(3); content=data.decode('utf-8',errors='strict') if offset+len(data)==size else _decode_partial(data)[0]; data=content.encode('utf-8')
                else: data=data[:e.start]; content=data.decode('utf-8')
            else: raise ValueError('This page is not valid UTF-8 text. Binary/other encodings are not editable in the text editor.') from e
        if '\x00' in content: raise ValueError('Binary file: contains NUL bytes. Use a suitable binary editor.')
        if version(before)!=version(os.fstat(f.fileno())) or version(before)!=version(path.stat()): raise ValueError('File changed during read; reload.')
        return {'content':content,'offset':offset,'end':offset+len(data),'size':size,'version':version(before)}

def _decode_partial(data):
    try: return data.decode('utf-8'),len(data)
    except UnicodeDecodeError as e:
        if e.reason!='unexpected end of data': raise
        return data[:e.start].decode('utf-8'),e.start

def replace_page(path, offset, end, content, expected):
    path=Path(path); offset=int(offset); end=int(end)
    if not isinstance(content,str) or '\x00' in content: raise ValueError('Expected UTF-8 text.')
    data=content.encode('utf-8'); tmp=None
    try:
        with path.open('rb') as source:
            before=os.fstat(source.fileno()); size=before.st_size
            if version(before)!=expected or version(path.stat())!=expected: raise ValueError('File changed since it was opened; reload before saving.')
            if not 0<=offset<=end<=size: raise ValueError('Invalid replacement range.')
            for pos in (offset,end):
                if pos<size:
                    source.seek(pos); c=source.read(1)
                    if c[0]&0xc0==0x80: raise ValueError('Range splits a UTF-8 character.')
            source.seek(0)
            with tempfile.NamedTemporaryFile(prefix='.studio-',dir=path.parent,delete=False) as dest:
                tmp=Path(dest.name); remaining=offset
                while remaining:
                    chunk=source.read(min(remaining,PAGE_BYTES))
                    if not chunk: raise ValueError('File shortened during save.')
                    dest.write(chunk); remaining-=len(chunk)
                dest.write(data); source.seek(end); shutil.copyfileobj(source,dest,PAGE_BYTES)
                os.fchmod(dest.fileno(),stat.S_IMODE(before.st_mode)); dest.flush(); os.fsync(dest.fileno())
            if version(os.fstat(source.fileno()))!=expected or version(path.stat())!=expected: raise ValueError('File changed during save; no replacement applied.')
            os.replace(tmp,path); tmp=None
        return {'content':content,'offset':offset,'end':offset+len(data),'size':size-end+offset+len(data),'version':version(path.stat())}
    finally:
        if tmp is not None: tmp.unlink(missing_ok=True)
