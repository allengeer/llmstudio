"""Small synchronous client for GPU Pipeline's private Unix-socket protocol.

Studio's API handlers run on worker threads and its native launcher may use a
Python environment without the GPU Pipeline SDK installed. Keeping this shim
stdlib-only avoids coupling Studio to the service's private venv.
"""
from __future__ import annotations

import json
import os
import socket
import uuid
from pathlib import Path
from typing import Any

MAX_MESSAGE_BYTES = 16 * 1024 * 1024
DEFAULT_SOCKET = Path.home() / "Library" / "Application Support" / "GPU Pipeline" / "pipeline.sock"


class GPUPipelineError(RuntimeError):
    pass


class GPUPipelineClient:
    def __init__(self, socket_path: str | Path | None = None, *, client_name: str = "llm-studio"):
        configured = socket_path or os.environ.get("STUDIO_GPUPIPELINE_SOCKET")
        self.socket_path = Path(configured).expanduser() if configured else DEFAULT_SOCKET
        self.client_name = client_name

    def _exchange(self, message: dict[str, Any], timeout: float) -> dict[str, Any]:
        payload = json.dumps(message, ensure_ascii=False, separators=(",", ":")).encode("utf-8") + b"\n"
        if len(payload) > MAX_MESSAGE_BYTES:
            raise GPUPipelineError("GPU Pipeline request exceeds the 16 MiB socket protocol limit.")
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
                connection.settimeout(timeout)
                connection.connect(str(self.socket_path))
                connection.sendall(payload)
                with connection.makefile("rb") as stream:
                    line = stream.readline(MAX_MESSAGE_BYTES + 1)
        except FileNotFoundError as exc:
            raise GPUPipelineError(f"GPU Pipeline is unavailable at {self.socket_path}. Start its per-user service and retry.") from exc
        except (ConnectionError, OSError, TimeoutError) as exc:
            raise GPUPipelineError(f"GPU Pipeline socket request failed: {exc}") from exc
        if len(line) > MAX_MESSAGE_BYTES:
            raise GPUPipelineError("GPU Pipeline returned an oversized socket response.")
        if not line:
            raise GPUPipelineError("GPU Pipeline closed the connection without a response.")
        try:
            response = json.loads(line)
        except (json.JSONDecodeError, UnicodeDecodeError) as exc:
            raise GPUPipelineError("GPU Pipeline returned invalid JSON.") from exc
        if not isinstance(response, dict):
            raise GPUPipelineError("GPU Pipeline returned an invalid response object.")
        if "error" in response:
            raise GPUPipelineError(str(response["error"]))
        return response

    def models(self, *, timeout: float = 2.0) -> list[dict[str, Any]]:
        response = self._exchange({"op": "models"}, timeout)
        rows = response.get("models")
        if not isinstance(rows, list):
            raise GPUPipelineError("GPU Pipeline model response is missing its models list.")
        return [row for row in rows if isinstance(row, dict)]

    def status(self, *, timeout: float = 2.0) -> dict[str, Any]:
        return self._exchange({"op": "status"}, timeout)

    def infer(self, model: str, context: dict[str, Any], *, priority: int = 1,
              timeout: float = 7200.0) -> dict[str, Any]:
        request_id = str(uuid.uuid4())
        message = {"op": "submit", "model": model, "context": context,
                   "priority": int(priority), "request_id": request_id,
                   "client": self.client_name}
        payload = json.dumps(message, ensure_ascii=False, separators=(",", ":")).encode("utf-8") + b"\n"
        if len(payload) > MAX_MESSAGE_BYTES:
            raise GPUPipelineError("GPU Pipeline request exceeds the 16 MiB socket protocol limit.")
        try:
            with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as connection:
                connection.settimeout(timeout)
                connection.connect(str(self.socket_path))
                connection.sendall(payload)
                with connection.makefile("rb") as stream:
                    accepted = self._read_response(stream)
                    if accepted.get("event") != "accepted":
                        raise GPUPipelineError("GPU Pipeline did not accept the inference request.")
                    request_id = str(accepted.get("request_id") or request_id)
                    try:
                        completed = self._read_response(stream)
                    except (GPUPipelineError, OSError, TimeoutError):
                        return self.wait(request_id, timeout=timeout)
        except GPUPipelineError:
            raise
        except (ConnectionError, OSError, TimeoutError) as exc:
            raise GPUPipelineError(f"GPU Pipeline inference request failed: {exc}") from exc
        if completed.get("event") != "completed" or not isinstance(completed.get("result"), dict):
            raise GPUPipelineError("GPU Pipeline returned an invalid completion event.")
        return self._require_success(completed["result"])

    def wait(self, request_id: str, *, timeout: float = 7200.0) -> dict[str, Any]:
        response = self._exchange({"op": "wait", "request_id": request_id}, timeout)
        result = response.get("result")
        if not isinstance(result, dict):
            raise GPUPipelineError("GPU Pipeline job finished without a result.")
        return self._require_success(result)

    @staticmethod
    def _read_response(stream: Any) -> dict[str, Any]:
        line = stream.readline(MAX_MESSAGE_BYTES + 1)
        if len(line) > MAX_MESSAGE_BYTES:
            raise GPUPipelineError("GPU Pipeline returned an oversized socket response.")
        if not line:
            raise GPUPipelineError("GPU Pipeline closed the connection before the job completed.")
        try:
            response = json.loads(line)
        except (json.JSONDecodeError, UnicodeDecodeError) as exc:
            raise GPUPipelineError("GPU Pipeline returned invalid JSON.") from exc
        if not isinstance(response, dict):
            raise GPUPipelineError("GPU Pipeline returned an invalid response object.")
        if "error" in response:
            raise GPUPipelineError(str(response["error"]))
        return response

    @staticmethod
    def _require_success(result: dict[str, Any]) -> dict[str, Any]:
        if result.get("status") != "succeeded":
            raise GPUPipelineError(str(result.get("error") or f"GPU Pipeline job ended with status {result.get('status', 'unknown')}"))
        return result


def service_model_rows(service_models: list[dict[str, Any]], local_models: list[dict[str, Any]]) -> list[dict[str, Any]]:
    """Build Studio model rows and hide local duplicates owned by the service."""
    def canonical(value: Any) -> str | None:
        if not isinstance(value, str) or not value:
            return None
        try:
            return str(Path(value).expanduser().resolve())
        except OSError:
            return str(Path(value).expanduser())

    owned_paths = {canonical(row.get("path")) for row in service_models}
    owned_paths.discard(None)
    rows = [row for row in local_models if canonical(row.get("path")) not in owned_paths]
    aliases: set[str] = set()
    for item in service_models:
        alias = item.get("name")
        runtime = item.get("runtime")
        if not isinstance(alias, str) or not alias or alias in aliases or not isinstance(runtime, str):
            continue
        aliases.add(alias)
        rows.append({
            "id": "gpupipeline:" + alias,
            "name": alias + " · GPU Pipeline",
            "pipeline_alias": alias,
            "path": str(item.get("path") or ""),
            "kind": "GPU Pipeline",
            "runtime": runtime,
            "bytes": int(item.get("memory_bytes") or 0),
            "memory_bytes": int(item.get("memory_bytes") or 0),
            "context_size": max(512, int(item.get("context_size") or 8192)),
            "note": "Inference is queued through the shared GPU Pipeline scheduler.",
        })
    return rows


def openai_response(result: dict[str, Any], *, stream: bool = False) -> bytes:
    output = result.get("output")
    text = output if isinstance(output, str) else "" if output is None else str(output)
    timings = {key: result.get(key) for key in (
        "queued_seconds", "model_load_seconds", "inference_seconds", "execution_seconds", "total_seconds"
    )}
    count = result.get("output_tokens")
    inference_seconds = result.get("inference_seconds")
    if isinstance(count, (int, float)) and isinstance(inference_seconds, (int, float)) and inference_seconds > 0:
        timings["tokens_per_second"] = count / inference_seconds
    packet: dict[str, Any] = {
        "choices": [{"delta": {"content": text}}] if stream else [{"message": {"role": "assistant", "content": text}}],
        "usage": {
            "prompt_tokens": result.get("input_tokens"),
            "completion_tokens": result.get("output_tokens"),
            "total_tokens": result.get("total_tokens"),
        },
        "timings": timings,
        "gpu_pipeline": {"request_id": result.get("request_id"), "model": result.get("model"), **timings},
    }
    if stream:
        return ("data: " + json.dumps(packet, ensure_ascii=False) + "\n\ndata: [DONE]\n\n").encode("utf-8")
    return json.dumps(packet, ensure_ascii=False).encode("utf-8")
