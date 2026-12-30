import hashlib
import sys
import unittest
from pathlib import Path

SRC=Path(__file__).resolve().parents[1]/'App'/'Contents'/'Resources'
sys.path.insert(0,str(SRC))
from source_windows import build_windows,coverage_report


class SourceWindowTests(unittest.TestCase):
    def test_all_utf8_bytes_are_covered_in_order_and_with_exact_ranges(self):
        text='BEGIN-🧭\n'+''.join(f'line-{i:04d} {"漢字"*9} marker-{i}\n' for i in range(1600))+'END-Ω'
        raw=text.encode('utf-8')
        def tokenizer(value): return max(1,(len(value.encode('utf-8'))+3)//4)
        result=build_windows(text,128,tokenizer)
        self.assertGreater(len(result['windows']),20)
        self.assertTrue(result['coverage']['complete'])
        self.assertEqual(result['source_sha256'],hashlib.sha256(raw).hexdigest())
        cursor=0;parts=[]
        for i,window in enumerate(result['windows']):
            self.assertLessEqual(window['token_count'],128)
            self.assertEqual(window['index'],i)
            self.assertEqual(window['start'],cursor)
            data=window['text'].encode('utf-8')
            self.assertEqual((window['end']-window['start']),len(data))
            self.assertEqual(raw[window['start']:window['end']],data)
            self.assertEqual(window['sha256'],hashlib.sha256(data).hexdigest())
            parts.append(data);cursor=window['end']
        self.assertEqual(cursor,len(raw));self.assertEqual(b''.join(parts),raw)
        self.assertEqual(''.join(window['text'] for window in result['windows']),text)
        self.assertIn('BEGIN-🧭',result['windows'][0]['text'])
        self.assertIn('line-0800', ''.join(window['text'] for window in result['windows']))
        self.assertIn('END-Ω',result['windows'][-1]['text'])

    def test_long_single_line_splits_only_on_unicode_boundaries(self):
        text='前置-'+('🧭漢字x'*12000)+'-終端'
        result=build_windows(text,512)
        self.assertGreater(len(result['windows']),10)
        self.assertTrue(result['coverage']['complete'])
        self.assertEqual(''.join(x['text'] for x in result['windows']),text)
        self.assertTrue(all(x['token_count']<=512 for x in result['windows']))

    def test_overlap_preserves_coverage_without_gaps(self):
        text=''.join(f'function_{i}() {{ return {i}; }}\n' for i in range(300))
        result=build_windows(text,120,lambda s:max(1,(len(s)+3)//4),overlap_bytes=24)
        self.assertGreater(len(result['windows']),2)
        self.assertTrue(result['coverage']['complete'])
        self.assertTrue(any(a['end']>b['start'] for a,b in zip(result['windows'],result['windows'][1:])))
        self.assertEqual(result['coverage'],coverage_report(result['windows'],len(text.encode())))

    def test_empty_source_has_complete_empty_coverage(self):
        result=build_windows('',16)
        self.assertEqual(result['coverage']['complete'],True)
        self.assertEqual(result['windows'],[])


if __name__=='__main__':unittest.main()
