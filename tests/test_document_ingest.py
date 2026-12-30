import hashlib
import sys
import tempfile
import types
import unittest
import zipfile
from pathlib import Path
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / 'App' / 'Contents' / 'Resources'))
import document_ingest


def make_zip(path, files):
    with zipfile.ZipFile(path, 'w', zipfile.ZIP_DEFLATED) as archive:
        for name, content in files.items():
            archive.writestr(name, content)


class DocumentIngestTests(unittest.TestCase):
    def test_docx_xlsx_and_pptx_text_extraction(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            docx = root / 'source.docx'
            make_zip(docx, {'word/document.xml': '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>source label OFFICE-772</w:t></w:r></w:p></w:body></w:document>'})
            xlsx = root / 'source.xlsx'
            make_zip(xlsx, {
                'xl/workbook.xml': '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Labels" sheetId="1" r:id="rId1"/></sheets></workbook>',
                'xl/_rels/workbook.xml.rels': '<Relationships><Relationship Id="rId1" Target="worksheets/sheet1.xml"/></Relationships>',
                'xl/worksheets/sheet1.xml': '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData><row><c r="A1" t="inlineStr"><is><t>source label OFFICE-772</t></is></c></row></sheetData></worksheet>'
            })
            pptx = root / 'source.pptx'
            make_zip(pptx, {'ppt/slides/slide1.xml': '<p:sld xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><p:cSld><p:spTree><p:sp><p:txBody><a:p><a:r><a:t>source label OFFICE-772</a:t></a:r></a:p></p:txBody></p:sp></p:spTree></p:cSld></p:sld>'})
            for path, mode in ((docx, 'office-docx'), (xlsx, 'office-xlsx'), (pptx, 'office-pptx')):
                with self.subTest(format=path.suffix):
                    result = document_ingest.extract_file(path)
                    self.assertIn('OFFICE-772', result['text'])
                    self.assertEqual(result['mode'], mode)
                    self.assertEqual(result['original_sha256'], hashlib.sha256(path.read_bytes()).hexdigest())

    def test_open_document_text_spreadsheet_and_presentation_extraction(self):
        with tempfile.TemporaryDirectory() as directory:
            root=Path(directory)
            fixtures={
                'source.odt':'<office:document-content xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0"><text:p>ODT-TRACK-81</text:p></office:document-content>',
                'source.ods':'<office:document-content xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" xmlns:table="urn:oasis:names:tc:opendocument:xmlns:table:1.0" xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0"><table:table><table:table-row><table:table-cell><text:p>ODS-TRACK-82</text:p></table:table-cell></table:table-row></table:table></office:document-content>',
                'source.odp':'<office:document-content xmlns:office="urn:oasis:names:tc:opendocument:xmlns:office:1.0" xmlns:text="urn:oasis:names:tc:opendocument:xmlns:text:1.0"><text:p>ODP-TRACK-83</text:p></office:document-content>',
            }
            for name,content in fixtures.items():
                path=root/name;make_zip(path,{'content.xml':content})
                with self.subTest(name=name):
                    result=document_ingest.extract_file(path)
                    self.assertIn({'source.odt':'ODT-TRACK-81','source.ods':'ODS-TRACK-82','source.odp':'ODP-TRACK-83'}[name],result['text'])
                    self.assertEqual(result['mode'],'office-'+path.suffix[1:])

    def test_pdf_and_tiff_dispatch_to_built_in_extractor(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            extractor = root / 'DocumentExtractor'
            extractor.touch()
            invocations = []

            def extract(args, capture_output, timeout, check):
                invocations.append(args)
                return types.SimpleNamespace(returncode=0, stdout=b'--- Page 1 ---\nTRACK-583', stderr=b'')

            for name, mode in (('report.pdf', 'pdf-text-and-ocr'), ('scan.tiff', 'tiff-ocr')):
                source = root / name
                source.write_bytes(b'synthetic document payload')
                with self.subTest(name=name), patch.object(document_ingest.subprocess, 'run', side_effect=extract):
                    result = document_ingest.extract_file(source, extractor)
                self.assertEqual(result['mode'], mode)
                self.assertIn('TRACK-583', result['text'])
                self.assertEqual(invocations[-1][1], '--pdf' if name.endswith('.pdf') else '--tiff')

    def test_scanned_tiff_fixture_recognizes_known_tracking_code_when_built(self):
        extractor = ROOT / 'build' / 'LLM Coding Studio.app' / 'Contents' / 'MacOS' / 'DocumentExtractor'
        fixture = ROOT / 'tests' / 'fixtures' / 'attachments' / 'scanned-label.tiff'
        if not extractor.is_file():
            self.skipTest('Build the development app to run native Vision OCR acceptance.')
        result = document_ingest.extract_file(fixture, extractor)
        self.assertIn('TRACK-583', result['text'])
        self.assertIn('NORTH-17', result['text'])
        self.assertEqual(result['mode'], 'tiff-ocr')

    def test_legacy_text_encoding_is_preserved_as_utf8_text(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / 'legacy.txt'
            source.write_bytes('Café'.encode('cp1252'))
            result = document_ingest.extract_file(source)
        self.assertEqual(result['text'], 'Café')
        self.assertEqual(result['mode'], 'plain-text-cp1252')

    def test_utf16_bom_is_decoded_without_cp1252_fallback(self):
        with tempfile.TemporaryDirectory() as directory:
            source = Path(directory) / 'unicode.txt'
            source.write_bytes('東京 marker'.encode('utf-16'))
            result = document_ingest.extract_file(source)
        self.assertEqual(result['text'], '東京 marker')
        self.assertEqual(result['mode'], 'plain-text-utf-16')


if __name__ == '__main__':
    unittest.main()
