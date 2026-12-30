import json
import socket
import tempfile
import threading
import unittest
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "App" / "Contents" / "Resources"))
from gpu_pipeline_client import GPUPipelineClient, GPUPipelineError, openai_response, service_model_rows
import studio


class FakeService:
    def __init__(self, handler):
        self.temp = tempfile.TemporaryDirectory()
        self.path = str(Path(self.temp.name) / "pipeline.sock")
        self.handler = handler
        self.server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.server.bind(self.path)
        self.server.listen()
        self.thread = threading.Thread(target=self.serve, daemon=True)
        self.thread.start()

    def serve(self):
        try:
            while True:
                conn, _ = self.server.accept()
                threading.Thread(target=self.handle, args=(conn,), daemon=True).start()
        except OSError:
            pass

    def handle(self, conn):
        with conn:
            stream = conn.makefile("rb")
            request = json.loads(stream.readline())
            self.handler(request, conn)

    def close(self):
        self.server.close()
        self.temp.cleanup()


class GPUPipelineClientTests(unittest.TestCase):
    def setUp(self):
        self.service = FakeService(self.respond)
        self.client = GPUPipelineClient(self.service.path)
        self.requests = []

    def tearDown(self):
        self.service.close()

    def respond(self, request, conn):
        self.requests.append(request)
        if request["op"] == "models":
            response = {"models": [{"name": "qwen3-8b", "runtime": "llama.cpp", "path": "/models/qwen.gguf", "memory_bytes": 100, "context_size": 4096}]}
            conn.sendall(json.dumps(response).encode() + b"\n")
        elif request["op"] == "status":
            conn.sendall(b'{"queued":0,"jobs":0}\n')
        elif request["op"] == "submit":
            conn.sendall(json.dumps({"event":"accepted","request_id":request["request_id"]}).encode()+b"\n")
            result = {"status":"succeeded","request_id":request["request_id"],"model":request["model"],"output":"ok","input_tokens":12,"output_tokens":3,"total_tokens":15,"queued_seconds":0.1,"model_load_seconds":1.0,"inference_seconds":0.5,"execution_seconds":1.5,"total_seconds":1.6}
            conn.sendall(json.dumps({"event":"completed","result":result}).encode()+b"\n")
        else:
            conn.sendall(b'{"error":"unexpected operation"}\n')

    def test_catalog_status_and_infer(self):
        self.assertEqual(self.client.models()[0]["name"], "qwen3-8b")
        self.assertEqual(self.client.status()["jobs"], 0)
        result = self.client.infer("qwen3-8b", {"messages": [{"role":"user","content":"hi"}]})
        self.assertEqual(result["output"], "ok")
        self.assertEqual(self.requests[-1]["context"]["messages"][0]["content"], "hi")

    def test_rows_preserve_other_providers_and_hide_duplicate(self):
        rows = service_model_rows(self.client.models(), [
            {"id":"local-copy","path":"/models/qwen.gguf","kind":"GGUF"},
            {"id":"other","path":"/models/other.gguf","kind":"GGUF"},
            {"id":"remote","kind":"API"},
        ])
        self.assertEqual([row["id"] for row in rows], ["other", "remote", "gpupipeline:qwen3-8b"])
        self.assertEqual(rows[-1]["context_size"], 4096)

    def test_openai_and_sse_shape_include_usage_and_timing(self):
        result = self.client.infer("qwen3-8b", {"messages": []})
        normal = json.loads(openai_response(result))
        self.assertEqual(normal["choices"][0]["message"]["content"], "ok")
        self.assertEqual(normal["usage"]["completion_tokens"], 3)
        self.assertEqual(normal["timings"]["tokens_per_second"], 6)
        lines = openai_response(result, stream=True).decode().splitlines()
        self.assertTrue(lines[0].startswith("data: "))
        self.assertIn("data: [DONE]", lines)

    def test_service_error_propagates(self):
        old = self.service.handler
        self.service.handler = lambda req, conn: conn.sendall(b'{"error":"busy"}\n')
        with self.assertRaisesRegex(GPUPipelineError, "busy"):
            self.client.models()
        self.service.handler = old

    def test_studio_complete_routes_service_model_without_private_runtime(self):
        old_models, old_client, old_stop = studio.models, studio.gpu_pipeline, studio.stop_runtime
        old_context = studio.last_context
        old_generation = studio.last_generation.copy()
        old_settings = studio.settings.copy()
        studio.models = {"gpupipeline:qwen3-8b": {"id":"gpupipeline:qwen3-8b", "name":"qwen3-8b · GPU Pipeline", "kind":"GPU Pipeline", "pipeline_alias":"qwen3-8b", "context_size":4096}}
        studio.gpu_pipeline = self.client
        stopped = []
        studio.stop_runtime = lambda: stopped.append(True)
        try:
            with studio.complete("gpupipeline:qwen3-8b", [{"role":"user","content":"hello"}], True) as response:
                payload = response.read().decode()
            self.assertIn('"content": "ok"', payload)
            self.assertEqual(self.requests[-1]["model"], "qwen3-8b")
            self.assertEqual(studio.last_context["capacity"], 4096)
            self.assertEqual(studio.last_generation["gpu_pipeline"]["inference_seconds"], 0.5)
            self.assertIsNone(studio.proc)
            self.assertEqual(stopped, [True])
        finally:
            studio.models, studio.gpu_pipeline, studio.stop_runtime = old_models, old_client, old_stop
            studio.last_context, studio.last_generation, studio.settings = old_context, old_generation, old_settings


if __name__ == "__main__":
    unittest.main()


class LoopbackStartupTests(unittest.TestCase):
    def test_startup_does_not_require_reverse_dns(self):
        from unittest.mock import patch
        with patch("socket.getfqdn", side_effect=AssertionError("Unexpected DNS lookup")):
            with studio.StudioHTTPServer(("127.0.0.1", 0), studio.Handler) as server:
                self.assertEqual(server.server_name, "127.0.0.1")
                self.assertGreater(server.server_port, 0)
