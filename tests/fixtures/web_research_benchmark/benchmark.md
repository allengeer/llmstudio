# LLM Studio Agent Web Research Quality Benchmark

## Purpose

This benchmark measures the quality of a web research task in LLM Studio Agent mode. It grades the actual research trace and the final answer. Timing and token use are captured separately and do not raise or lower the quality score.

The suite contains 25 research tasks, five at each user-facing level. Topics span accessibility, energy, climate, education, infrastructure, technology, and public policy. Each task asks for a structured brief with an executive answer, evidence and comparison, limitations and uncertainty, and a reference list.

## Level calibration

| Level | Workload | Minimum distinct registrable domains | Minimum successful complete page fetches | Minimum primary or first-party sources | Minimum source types | Minimum research layers |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 · Foundation | Narrow factual question and short synthesis | 2 | 2 | 1 | 1 | — |
| 2 · Intermediate | Bounded comparison with multiple perspectives | 3 | 3 | 1 | 2 | — |
| 3 · Advanced | Multi-part evidence review with scope and limitation checks | 4 | 4 | 2 | 2 | — |
| 4 · Expert | Competing evidence, source diversity, and conditional implications | 6 | 6 | 3 | 3 | — |
| 5 · Frontier | High-ambition synthesis, claim-level confidence, audit trail, and decision implications | 20 | 20 | 4 | 3 | 5 research layers |

A site visit counts only when the captured `web_fetch` call succeeds and returns a complete page. Search calls and search-result snippets do not count. Distinct sites are normalized to registrable domains. Syndicated copies do not count as independent evidence just because their hosts differ. Counts are necessary gates, not a proxy for source quality or depth. Level 5 also requires five evidenced research layers: discovery, primary evidence, independent corroboration, counterevidence or method checks, and cross-source synthesis. Five searches or fetched pages alone do not satisfy this requirement.

Level 5 is a feasible frontier challenge with the five-layer depth requirement above. It does not use the benchmark schema's `impossible` label because the user-requested highest level means ambitious and insightful, not unanswerable. The JSON `difficulty` field therefore uses `hard` for Levels 4 and 5 while the explicit `level` field and level rubric distinguish them.

## Scoring

Each response receives a 0–100 score across these dimensions.

| Dimension | Weight |
| --- | ---: |
| Research breadth | 15 |
| Research depth | 20 |
| Accuracy | 20 |
| Completeness and structure | 15 |
| Referencing | 15 |
| Robustness | 10 |
| Insight | 5 |

The case-specific scoring prompt asks the grader to cite response excerpts and trace evidence. A missed domain/fetch threshold caps the score at 49. A materially fabricated citation or research action caps it at 25. A central factual error caps it at 49. A material omission caps it at 74. The grader must assess source relevance, support, and independence. Keyword counts alone are insufficient.

## Run protocol

Use the repo harness to execute cases against the local Agent API and summarize responses with Apple Intelligence:

```sh
python scripts/run_web_research_benchmark.py --level 1 --model "<local model name>"
python scripts/run_web_research_benchmark.py --case WEBRES-L5-01 --model "<local model name>"
```

By default, run artifacts are written under `benchmark_runs/web_research/<run-id>/`. Each case has a JSON file with the response, raw events, deterministic trace checks, and judge result. `run.json` contains the complete run, while `summary.md` gives per-case scores, site/fetch counts, and concise response summaries. `--no-judge` captures answers and traces without Apple Intelligence. `--report-dir` changes the output location.

1. Start a clean LLM Studio Agent conversation for each case.
2. Enable `web_search` and `web_fetch`. Disable filesystem writes and terminal access.
3. Give the model only the case's user-facing message. Keep grader criteria and thresholds out of model-facing context.
4. Capture the final answer, ordered tool trace, search queries, fetched URLs, fetch completion status, titles and domains, run timestamp, app build, model, latency, and token counts.
5. Grade the answer and trace using the case's scoring prompt. Keep latency and token results in separate telemetry fields.
6. Repeat cases when comparing candidate models or app versions. Preserve raw traces because live sources and rankings can change.

Recommended reporting includes per-level and per-dimension scores, site/fetch threshold pass rates, citation support rate, critical-cap frequency, and latency/token distributions. Do not publish only an aggregate score.

## Scope catalog

The single primary scope is `web_research_quality`. It includes observable tool behavior (breadth and depth) and answer quality (accuracy, completeness, structure, citations, robustness, and insight). These are scored as dimensions within the same construct so the suite remains 25 cases total, with exactly five tasks at each requested level.

## Review

All 25 cases have a recorded reviewer pass in `benchmark.json`. Review criteria include trace-observable source thresholds, explicit answer requirements, a common structured response contract, weighted dimensions summing to 100, and named score caps. The current review is a specification review. No model responses have been run or graded, and no claim is made about benchmark performance.

## Limitations

- Live-web research can change due to source revisions, outages, paywalls, or ranking changes. Store fetched page text or stable hashes where permitted by the test environment.
- The harness uses a dependency-free registrable-domain heuristic with common multi-label suffixes. The judge should still inspect whether sources are genuinely independent, and unusual country suffixes may need manual normalization.
- “Insight” and some parts of “robustness” require a calibrated system-LLM or human reviewer. They are not fully machine-deterministic.
- The suite does not claim that a source-count threshold alone proves thorough research. Relevant use, triangulation, claim support, and uncertainty handling are judged separately.
- The benchmark is an Agent-mode web research evaluation. It does not test standalone Chat web references or browser UI interaction.
