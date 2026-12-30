"""Probe the extracted service with the packaged client and a disposable catalog."""
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time

root = Path(sys.argv[1]).resolve()
apps = root / "studio.pkg/Payload/Applications"
pipeline = root.parent / "optional/core.pkg/Payload/Library/Application Support/GPU Pipeline Installer"
resources = apps / "LLM Coding Studio.app/Contents/Resources"
sys.path[:0] = [str(resources), str(apps / "LLM Studio Setup.app/Contents/Resources")]
from gpu_pipeline_client import GPUPipelineClient
from model_setup import register

with tempfile.TemporaryDirectory(dir="/tmp") as tmp:
    folder = Path(tmp)
    socket = folder / "test.sock"
    config = folder / "config.json"
    shutil.copyfile(pipeline / "config.template.json", config)
    model = folder / "fixture.gguf"
    model.write_bytes(b"GGUF")
    register(config, model)
    env = dict(os.environ, HOME=tmp, STUDIO_DATA=tmp, STUDIO_GPUPIPELINE_SOCKET=str(socket))
    subprocess.run([sys.executable, "-B", str(resources / "studio.py"), "--help"], env=env, check=True)
    wheel, = (pipeline / "wheels").glob("*.whl")
    command = [sys.executable, "-IB", "-c",
               "import sys; sys.path.insert(0,sys.argv.pop(1)); from gpu_pipeline.service import main; main()",
               str(wheel), "serve", "--config", str(config), "--socket", str(socket)]
    service = subprocess.Popen(command, env=env, cwd=tmp)
    try:
        for _ in range(200):
            if service.poll() is not None:
                raise SystemExit("Service exited before startup")
            if socket.exists():
                break
            time.sleep(0.05)
        client = GPUPipelineClient(socket)
        if [entry["name"] for entry in client.models()] != ["fixture"]:
            raise SystemExit("Service did not expose the setup catalog")
        print("Packaged GPU Pipeline catalog verified")
    finally:
        service.terminate()
        service.wait(timeout=10)
