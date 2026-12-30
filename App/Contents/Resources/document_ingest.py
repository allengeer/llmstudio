"""Safe local extraction of supported text and office document formats."""
import hashlib
import mimetypes
import re
import subprocess
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path

MAX_FILE_BYTES = 32 * 1024 * 1024
MAX_ARCHIVE_BYTES = 128 * 1024 * 1024
MAX_ARCHIVE_ITEMS = 10000
TEXT_EXTENSIONS = {
    '.txt', '.text', '.md', '.markdown', '.rst', '.csv', '.tsv', '.log',
    '.json', '.jsonl', '.xml', '.html', '.htm', '.css', '.scss', '.less',
    '.js', '.jsx', '.ts', '.tsx', '.mjs', '.cjs', '.py', '.pyi', '.ipynb',
    '.swift', '.m', '.mm', '.h', '.hpp', '.c', '.cc', '.cpp', '.rs', '.go',
    '.java', '.kt', '.kts', '.scala', '.rb', '.php', '.pl', '.pm', '.sh',
    '.bash', '.zsh', '.fish', '.ps1', '.bat', '.cmd', '.sql', '.r', '.R',
    '.jl', '.lua', '.vim', '.el', '.ex', '.exs', '.erl', '.hrl', '.hs',
    '.lhs', '.ml', '.mli', '.clj', '.cljs', '.cljc', '.edn', '.dart',
    '.groovy', '.gradle', '.dockerfile', '.makefile', '.mk', '.toml',
    '.ini', '.cfg', '.conf', '.properties', '.yaml', '.yml', '.tf', '.hcl',
    '.vue', '.svelte', '.astro', '.graphql', '.gql', '.proto', '.ipynb',
    '.tex', '.bib', '.rtf', '.gitignore', '.gitattributes', '.editorconfig',
}
OFFICE = {'.docx', '.xlsx', '.pptx', '.odt', '.ods', '.odp'}
LEGACY_OFFICE = {'.doc', '.xls', '.ppt'}
NAMESPACES = {'w': 'http://schemas.openxmlformats.org/wordprocessingml/2006/main',
              'a': 'http://schemas.openxmlformats.org/drawingml/2006/main',
              'r': 'http://schemas.openxmlformats.org/officeDocument/2006/relationships',
              'p': 'http://schemas.openxmlformats.org/presentationml/2006/main',
              'x': 'http://schemas.openxmlformats.org/spreadsheetml/2006/main'}

def _xml(data):
    return ET.fromstring(data)

def _joined_text(node, tag='{http://schemas.openxmlformats.org/drawingml/2006/main}t'):
    return ''.join((child.text or '') for child in node.iter(tag))

def _docx(z):
    root = _xml(z.read('word/document.xml'))
    out=[]
    body=root.find('w:body',NAMESPACES)
    if body is None: return ''
    for block in body:
        kind=block.tag.rsplit('}',1)[-1]
        if kind=='p':
            bits=[]
            for node in block.iter():
                name=node.tag.rsplit('}',1)[-1]
                if name=='t' and node.text: bits.append(node.text)
                elif name=='tab': bits.append('\t')
                elif name in ('br','cr'): bits.append('\n')
            out.append(''.join(bits))
        elif kind=='tbl':
            for row in block.findall('.//w:tr',NAMESPACES):
                cells=[]
                for cell in row.findall('./w:tc',NAMESPACES):
                    cells.append(' '.join(''.join((t.text or '') for t in p.findall('.//w:t',NAMESPACES)) for p in cell.findall('./w:p',NAMESPACES)))
                out.append('\t'.join(cells))
    return '\n'.join(out)

def _xlsx(z):
    shared=[]
    if 'xl/sharedStrings.xml' in z.namelist():
        root=_xml(z.read('xl/sharedStrings.xml'))
        shared=[''.join((t.text or '') for t in si.findall('.//x:t',NAMESPACES)) for si in root.findall('x:si',NAMESPACES)]
    workbook=_xml(z.read('xl/workbook.xml'))
    rels={}
    try:
        relroot=_xml(z.read('xl/_rels/workbook.xml.rels'))
        rels={r.attrib['Id']:r.attrib['Target'] for r in relroot if 'Id' in r.attrib and 'Target' in r.attrib}
    except KeyError: pass
    out=[]
    for sheet in workbook.findall('.//x:sheets/x:sheet',NAMESPACES):
        name=sheet.attrib.get('name','Sheet')
        target=rels.get(sheet.attrib.get('{'+NAMESPACES['r']+'}id'))
        if not target: continue
        path=target.lstrip('/') if target.startswith('/') else 'xl/'+target
        path=str(Path(path))
        if path not in z.namelist(): continue
        root=_xml(z.read(path)); out.append(f'[{name}]')
        for row in root.findall('.//x:sheetData/x:row',NAMESPACES):
            cells=[]
            for cell in row.findall('x:c',NAMESPACES):
                value=cell.find('x:v',NAMESPACES); text='' if value is None else (value.text or '')
                if cell.attrib.get('t')=='s' and text:
                    try: text=shared[int(text)]
                    except (ValueError,IndexError): pass
                elif cell.attrib.get('t')=='inlineStr': text=''.join((x.text or '') for x in cell.findall('.//x:t',NAMESPACES))
                cells.append(f"{cell.attrib.get('r','')}: {text}" if text else '')
            if any(cells): out.append('\t'.join(cells))
    return '\n'.join(out)

def _pptx(z):
    names=[n for n in z.namelist() if re.fullmatch(r'ppt/slides/slide\d+\.xml',n)]
    names.sort(key=lambda n:int(re.search(r'slide(\d+)',n).group(1)))
    out=[]
    for i,name in enumerate(names,1):
        root=_xml(z.read(name)); texts=[(t.text or '') for t in root.findall('.//a:t',NAMESPACES)]
        out.append(f'[Slide {i}]\n'+'\n'.join(texts))
    return '\n\n'.join(out)

def _opendocument(z, ext):
    root=_xml(z.read('content.xml'))
    text_ns='{urn:oasis:names:tc:opendocument:xmlns:text:1.0}'
    table_ns='{urn:oasis:names:tc:opendocument:xmlns:table:1.0}'
    if ext=='.odt':
        out=[]
        for item in root.iter():
            if item.tag in (text_ns+'p',text_ns+'h'):
                text=''.join(item.itertext()).strip()
                if text: out.append(text)
        return '\n'.join(out)
    if ext=='.ods':
        out=[]
        for row in root.iter(table_ns+'table-row'):
            cells=[]
            for cell in row:
                if cell.tag not in (table_ns+'table-cell',table_ns+'covered-table-cell'): continue
                value=''.join(cell.itertext()).strip()
                if not value: value=cell.attrib.get('{urn:oasis:names:tc:office:1.0}value','')
                repeat=int(cell.attrib.get(table_ns+'number-columns-repeated','1'))
                cells.extend([value]*min(repeat,100))
            if any(cells): out.append('\t'.join(cells))
        return '\n'.join(out)
    out=[]
    for item in root.iter():
        if item.tag in (text_ns+'p',text_ns+'h'):
            text=''.join(item.itertext()).strip()
            if text: out.append(text)
    return '\n'.join(out)

def extract_office(path):
    ext=path.suffix.lower()
    try:
        with zipfile.ZipFile(path) as z:
            infos=z.infolist()
            if len(infos)>MAX_ARCHIVE_ITEMS or sum(x.file_size for x in infos)>MAX_ARCHIVE_BYTES:
                raise ValueError('Office document expands beyond the safe 128 MiB extraction limit.')
            if ext=='.docx': text=_docx(z)
            elif ext=='.xlsx': text=_xlsx(z)
            elif ext=='.pptx': text=_pptx(z)
            else: text=_opendocument(z,ext)
    except (zipfile.BadZipFile,KeyError,ET.ParseError) as exc:
        raise ValueError('This Office document is damaged, encrypted, or has an unsupported internal structure.') from exc
    if not text.strip(): raise ValueError('No readable text was found in this Office document.')
    return text

def _decode_text(raw):
    if raw.startswith((b'\xff\xfe',b'\xfe\xff')):
        try: return raw.decode('utf-16'),'utf-16'
        except UnicodeDecodeError: pass
    try:
        return raw.decode('utf-8-sig'),'utf-8-sig'
    except UnicodeDecodeError: pass
    if len(raw)>=4:
        even_nuls=raw[0::2].count(0); odd_nuls=raw[1::2].count(0)
        pairs=len(raw)//2
        # UTF-16 ASCII-heavy text has a strong zero-byte pattern. Without a
        # BOM or that signal, cp1252 is safer than accepting mojibake.
        if pairs and max(even_nuls,odd_nuls)/pairs>=0.2 and min(even_nuls,odd_nuls)/pairs<0.1:
            for encoding in ('utf-16-le','utf-16-be'):
                try:
                    text=raw.decode(encoding)
                    if '\0' not in text: return text,encoding
                except UnicodeDecodeError: pass
    try:
        text=raw.decode('cp1252')
        if '\0' not in text: return text,'cp1252'
    except UnicodeDecodeError: pass
    raise ValueError('This file could not be decoded as readable text. Binary data is not supported as source text.')

def extract_file(path, document_extractor=None, office_tool='/usr/bin/textutil'):
    path=Path(path).expanduser()
    if not path.is_file(): raise ValueError('Choose a readable file.')
    size=path.stat().st_size
    if size>MAX_FILE_BYTES: raise ValueError('Attachments are limited to 32 MiB per original file.')
    digest=hashlib.sha256()
    with path.open('rb') as stream:
        for chunk in iter(lambda:stream.read(1024*1024),b''): digest.update(chunk)
    ext=path.suffix.lower()
    if ext in OFFICE:
        text=extract_office(path); mode='office-'+ext[1:]
    elif ext in ('.pdf','.tif','.tiff'):
        if not document_extractor or not Path(document_extractor).is_file():
            raise ValueError('The built-in macOS PDF and TIFF text extractor is unavailable. Rebuild the app and try again.')
        args=[str(document_extractor),'--pdf' if ext=='.pdf' else '--tiff',str(path)]
        try: result=subprocess.run(args,capture_output=True,timeout=180,check=False)
        except subprocess.TimeoutExpired as exc: raise ValueError('Document text extraction timed out after 3 minutes.') from exc
        if result.returncode:
            message=result.stderr.decode('utf-8','replace').strip()
            raise ValueError(message or 'macOS could not extract readable text from this document.')
        text=result.stdout.decode('utf-8','replace'); mode='pdf-text-and-ocr' if ext=='.pdf' else 'tiff-ocr'
    elif ext in LEGACY_OFFICE or ext=='.rtf':
        try: result=subprocess.run([office_tool,'-convert','txt','-stdout',str(path)],capture_output=True,timeout=90,check=False)
        except (OSError,subprocess.TimeoutExpired) as exc: raise ValueError('Legacy Office extraction failed. Save this file as DOCX, XLSX, or PPTX and attach it again.') from exc
        if result.returncode: raise ValueError('This legacy Office file could not be converted. Save it as DOCX, XLSX, or PPTX and attach it again.')
        text=result.stdout.decode('utf-8','replace'); mode='legacy-office-conversion'
    elif ext in TEXT_EXTENSIONS or not ext:
        text,encoding=_decode_text(path.read_bytes()); mode='plain-text';
        if encoding!='utf-8-sig': mode+='-'+encoding
    else:
        raise ValueError(f'Unsupported file type {ext or "(no extension)"}. Attach text/code, DOCX/XLSX/PPTX, ODT/ODS/ODP, PDF, or TIFF.')
    text=text.replace('\r\n','\n').replace('\r','\n')
    if not text.strip(): raise ValueError('No readable text was extracted from this file.')
    if len(text.encode('utf-8'))>MAX_ARCHIVE_BYTES: raise ValueError('Extracted document text exceeds the safe 128 MiB limit.')
    mime=mimetypes.guess_type(path.name)[0] or 'application/octet-stream'
    return {'text':text,'mode':mode,'mime':mime,'original_bytes':size,'original_sha256':digest.hexdigest()}
