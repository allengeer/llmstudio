from http.server import BaseHTTPRequestHandler, HTTPServer
import json, os
from pathlib import Path
DATA=json.loads((Path(__file__).resolve().parents[1]/'fixtures'/'items.json').read_text())
class Handler(BaseHTTPRequestHandler):
    def send_json(self,status,payload):
        raw=json.dumps(payload).encode(); self.send_response(status); self.send_header('Content-Type','application/json'); self.send_header('Content-Length',str(len(raw))); self.send_header('Access-Control-Allow-Origin','http://127.0.0.1'); self.end_headers(); self.wfile.write(raw)
    def do_GET(self):
        if self.path=='/api/health': return self.send_json(200,{'status':'ok','source':'synthetic-local'})
        if self.path=='/api/items': return self.send_json(200,{'items':DATA})
        return self.send_json(404,{'error':'not found'})
    def do_POST(self):
        if self.path!='/api/items': return self.send_json(404,{'error':'not found'})
        try: item=json.loads(self.rfile.read(int(self.headers.get('Content-Length','0')))); DATA.append(item); return self.send_json(201,{'item':item})
        except Exception: return self.send_json(400,{'error':'invalid JSON'})
    def log_message(self,*args): pass
if __name__=='__main__': HTTPServer(('127.0.0.1',int(os.environ.get('API_PORT','8100'))),Handler).serve_forever()
