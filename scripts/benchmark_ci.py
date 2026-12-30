"""Measure context preparation on a fixed multilingual source file."""
import json
import statistics
import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "App/Contents/Resources"))
from source_windows import build_windows

source = "".join(f"line {i}: 🧭 漢字 context window\n" for i in range(30000))
samples = []
for i in range(8):
    start = time.perf_counter()
    result = build_windows(source, 4096)
    elapsed = time.perf_counter() - start
    if not result["coverage"]["complete"] or "".join(w["text"] for w in result["windows"]) != source:
        raise SystemExit("Source coverage failed")
    if i:
        samples.append(elapsed)
print(json.dumps(dict(benchmark="source_windows", source_bytes=len(source.encode()),
                      windows=len(result["windows"]), seconds=samples,
                      median_seconds=statistics.median(samples)), indent=2))
