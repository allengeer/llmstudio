"""Unprivileged setup for the signed-in desktop user."""
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import tempfile

import fcntl
import sys
import time

CATALOG = {r["name"]: r for r in json.loads(Path(__file__).with_name("models.json").read_text())}
SUPPORT = Path.home() / "Library/Application Support"
SETTINGS = SUPPORT / "LLM Coding Studio/settings.json"
PIPELINE = SUPPORT / "GPU Pipeline/config.json"
INBOX = SUPPORT / "HotModel/Imports"
RESERVE = 512_000_000


def measure(root, size=128 * 1024**2):
    if not root.is_dir():
        raise ValueError("Select a connected folder.")
    if shutil.disk_usage(root).free < size + RESERVE:
        raise ValueError("Choose a volume with more free space.")
    with tempfile.TemporaryFile(dir=root, buffering=0) as probe:
        # Darwin F_NOCACHE bypasses the unified buffer cache for this descriptor.
        fcntl.fcntl(probe, 48, 1)
        block = os.urandom(1024**2)
        for _ in range(size // len(block)):
            if probe.write(block) != len(block):
                raise IOError("Incomplete test write")
        os.fsync(probe)
        probe.seek(0)
        start = time.monotonic()
        count = 0
        while chunk := probe.read(4 * 1024**2):
            count += len(chunk)
        elapsed = time.monotonic() - start
        if count != size:
            raise IOError("Incomplete test read")
    return dict(speed=count / elapsed / 1e6, free=shutil.disk_usage(root).free)


def url(row):
    return f"https://huggingface.co/{row['repo']}/resolve/{row['revision']}/{row['file']}"


def verify(path, size, digest):
    with path.open("rb") as stream:
        if path.stat().st_size != size or hashlib.file_digest(stream, "sha256").hexdigest() != digest:
            raise ValueError(f"Unexpected size or checksum for {path}. No model registered.")


def download(root, choice):
    row = CATALOG[choice]
    size, digest = row["size"], row["digest"]
    dest = root / row["file"]
    if dest.exists():
        verify(dest, size, digest)
        return dest
    if not root.is_dir(): raise ValueError("Model volume disconnected")
    if shutil.disk_usage(root).free < size + 256_000_000:
        raise OSError("Insufficient disk space for model and 256 MB reserve")
    with tempfile.TemporaryDirectory(dir=root) as directory:
        temp = Path(directory) / "download"
        subprocess.run(["/usr/bin/curl", "-q", "--proto", "=https", "-fL", "--retry", "2",
                        "--silent", "--show-error", "--connect-timeout", "20", "--speed-limit", "1024", "--speed-time", "60", "-o", temp, url(row)], check=True)
        verify(temp, size, digest)
        # Exclusive rename works on external volumes without hard-link support.
        import ctypes
        libc = ctypes.CDLL(None, use_errno=True)
        if libc.renamex_np(os.fsencode(temp), os.fsencode(dest), 4) != 0:
            raise OSError(ctypes.get_errno(), "Could not publish verified file", dest)
    return dest


def register(config, path):
    original = config.read_bytes()
    data = json.loads(original)
    for entry in data["models"]:
        if entry["name"] == path.stem:
            if entry["path"] != str(path):
                raise ValueError("Name already registered to another file. Check GPU Pipeline config.")
            return
    data["models"].append(dict(name=path.stem, runtime="llama.cpp", path=str(path),
                               memory_bytes=path.stat().st_size + 1536 * 1024**2,
                               context_size=8192, gpu_layers=99, max_tokens=2048))
    with tempfile.TemporaryDirectory(dir=config.parent) as directory:
        temp = Path(directory) / "config.json"
        temp.write_text(json.dumps(data, indent=2) + "\n")
        temp.chmod(0o600)
        if config.read_bytes() != original:
            raise ValueError("Catalog changed during setup. Please retry.")
        temp.replace(config)


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=path.parent) as folder:
        temp = Path(folder) / "data"
        temp.write_text(json.dumps(data, indent=2) + "\n")
        temp.chmod(0o600)
        temp.replace(path)


def plan(root, roles, pipeline):
    if not root.is_dir():
        raise ValueError("Reconnect the model volume and retry.")
    rows = [CATALOG[name] for name in sorted(set(roles.values())) if name]
    files = {key: str(root / CATALOG[value]["file"]) for key, value in roles.items() if value}
    return dict(schema="studio.model-import.v1", directory=str(root), roles=files,
                gpuPipeline=pipeline, models=[dict(row, url=url(row)) for row in rows])


def execute(request):
    action = request["action"]
    root = Path(request["root"])
    if action == "probe":
        return measure(root)
    pipeline = request["pipeline"]
    selection = plan(root, request["roles"], pipeline)
    if action == "save":
        settings = json.loads(SETTINGS.read_text()) if SETTINGS.exists() else {}
        settings.update(root=str(root), mode_models=selection["roles"],
                        model_read_mbps=request["speed"])
        write_json(SETTINGS, settings)
    elif action == "handoff":
        import uuid
        dest = INBOX / f"studio-{uuid.uuid4()}.json"
        write_json(dest, selection)
        return dict(path=str(dest))
    elif action == "download":
        path = download(root, request["name"])
        if pipeline:
            register(PIPELINE, path)
    elif action == "restart":
        subprocess.run(["/bin/launchctl", "kickstart", "-k",
                        f"gui/{os.getuid()}/com.gpupipeline.service"], check=True, timeout=20)
    elif action == "runtime":
        subprocess.run(["/opt/homebrew/bin/brew", "install", "llama.cpp"],
                       check=True, stdin=subprocess.DEVNULL, stdout=sys.stderr)
    else:
        raise ValueError("Unknown setup step")
    return {}


if __name__ == "__main__":
    try:
        print(json.dumps(execute(json.load(sys.stdin))))
    except Exception as error:
        print(json.dumps(dict(error=str(error))))
        sys.exit(1)
