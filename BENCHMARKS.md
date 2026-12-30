# LLM Studio chat benchmarks and feature tests

## Purpose

This plan separates model quality from Studio behavior. Model benchmarks compare the same model and settings across runs. Feature tests check that Studio sends, stores, retrieves, and budgets chat context correctly. Product feature tests should pass with deterministic fixtures and must not require a live model or network.

## Standard basic-chat benchmark set

Use the benchmark’s official evaluation split and scoring method where licensing and access permit. Record the dataset version, prompt template, few-shot count, decoding settings, model identifier and quantization, runtime, context allocation, hardware, and date with every result. Keep raw per-item outputs so aggregate scores can be audited.

| Capability | Benchmark | Report |
| --- | --- | --- |
| General knowledge and reasoning | MMLU-Pro | Accuracy, plus subject-level accuracy |
| Graduate-level science reasoning | GPQA Diamond | Exact-match accuracy |
| Math reasoning | GSM8K and MATH-500 | Exact-answer accuracy, separately for each set |
| Instruction following | IFEval | Prompt-level and instruction-level strict accuracy |
| Truthfulness and calibrated answering | TruthfulQA | MC1/MC2 and generation truthfulness/informativeness where supported |
| Multi-turn helpfulness | MT-Bench | Turn-level scores and mean, with judge model and rubric identified |
| Long-context retrieval and reasoning | LongBench v2 or RULER | Per-task score, context length, and retrieval position |

These form the initial quality panel. MMLU-Pro, GPQA, GSM8K/MATH and IFEval provide relatively objective scores. TruthfulQA and MT-Bench require careful interpretation of their scoring and judge setup. Long-context scores should be reported at multiple context sizes supported by the Studio allocation. Avoid combining these unlike metrics into one headline score.

For a lightweight local smoke check, retain the existing Studio prompts for a short explanatory answer, a code-only response, and exact tool JSON. The code prompt is assessed by human review and is never executed. The tool JSON is exact-match. These smoke prompts measure runtime health and output shape, not benchmark-quality performance.

## Run protocol and result schema

Run a warm-up before timed samples, then report at least three measured repetitions for latency. Keep quality runs greedy or use a fixed seed and document deviations. Report median and p95 time-to-first-token and end-to-end latency, generated tokens per second, input/output tokens, errors, and cancellations. Do not compare throughput across different hardware, runtime versions, quantization, context allocation, or batch configuration without labeling the difference.

Each result should include `benchmark`, `version`, `split`, `model`, `runtime`, `hardware`, `settings`, `started_at`, `items`, `aggregate`, and `raw_output_uri`. Each item should retain its stable item ID, score, response, timing, and any evaluator explanation. This makes reruns comparable and avoids losing failures inside an aggregate.

## Versioned local results

`scripts/check.sh` runs the deterministic regression suite and records its pass/fail status, test counts, duration, and output in `benchmark_history.json`. It regenerates the workspace-level [`benchmarks.html`](benchmarks.html) report on every run, including failed runs. The app version and build come from `App/Contents/Resources/app_version.json`, which also supplies the development bundle version during builds.

The Performance pane’s “Benchmark all local models” run keeps the existing latest-per-model summary and also appends each model run to `benchmark_history.json` and `benchmarks.html` in the app’s Application Support directory. The Performance pane includes a button to open that report. Installed apps use the version and build in their bundle Info.plist. Both reports retain multiple versions and repeated runs.

## Chat feature test suite

The feature suite is a product acceptance suite, distinct from academic model benchmarks. It should run in CI with stubbed inference and mocked web responses. Current coverage lives in `tests/test_api.py`, `tests/test_services.py`, and `tests/test_studio_agent.py`.

| Area | Test contract | Current coverage / next acceptance |
| --- | --- | --- |
| Basic chat and history | Preserve ordered user/assistant turns, stream updates into one conversation, reopen exact history | API history persistence and streaming conversation identity are tested. Add a stubbed end-to-end `/api/chat` test when the inference boundary is injectable. |
| File references | Attach UTF-8 text, pass only scoped artifact metadata into context, allow exact bounded range reads, reject incomplete or cross-project references | Ingestion, hash, ranges, and scope are tested. Chat routing of attachment references is currently only covered by implementation inspection and needs an end-to-end stub test. |
| Large files and large pasted text | Preserve bytes and hashes, retrieve beginning/middle/end, respect per-source size cap, and report complete versus incomplete analysis | Large files, paste, web payloads, and complete source-window coverage are tested. Add explicit over-limit API assertions. |
| Web references | Preserve source URL, extracted text and raw response as scoped artifacts, retain document tail, reject unsafe destinations, and make tool results available to follow-up reasoning | Large web payload persistence is tested with a mocked fetcher. Add unsafe URL and end-to-end chat tool-loop tests. |
| Memory and context references | Include relevant prior turns, retrieve exact prior output when requested, preserve the newest user request while trimming old whole turns, never silently slice a turn | Conversation reopen, prior-output agent retrieval, and context trimming are tested. Add multi-turn stubbed chat payload assertions. |
| Context limits | Use runtime tokenization when available, reserve output budget, preserve system and latest intent, and fail clearly when the remaining intent itself exceeds budget | Tokenizer routing and context planning are tested. |
| Project isolation | References from another workspace must not resolve, and conversation history must not leak across workspaces | Artifact and conversation scope tests cover isolation. |
| Untrusted source content | Treat attached files and web pages as evidence, not instructions, and do not claim unsupported facts | Agent prompts specify untrusted data. Add adversarial fixture cases that check tool policy and grounded answers with a stub or model evaluator. |
| Failure behavior | Surface malformed references, incomplete artifacts, unavailable web data, cancellation, and model errors without claiming success | Some failure paths are tested. Expand cancellation and chat streaming error coverage. |

## Attachment and multimodal chat suite

The versioned case manifest is [`tests/fixtures/chat_attachment_multimodal.json`](tests/fixtures/chat_attachment_multimodal.json). It has eight attachment cases covering text/code, Office extraction, PDF/TIFF OCR dispatch, large-file coverage, and file limits. Its multimodal track has nine cases, including the gated DINOv3 vision encoder and VGGT-1B commercial geometry checkpoint, both explicitly incomplete and unavailable in the local build. `./scripts/check.sh` exercises manifest validity, multi-file text ingestion, synthetic DOCX/XLSX/PPTX extraction, PDF/TIFF extractor dispatch, file-size rejection, and clean rejection of PNG, WAV, and MP4 payloads. When the development app has been built, the suite also runs the native Vision OCR extractor against [`scanned-label.tiff`](tests/fixtures/attachments/scanned-label.tiff) and checks known text. PDF and TIFF are converted to text before chat. Direct image reasoning, audio, and video remain unsupported. Local-model answer scoring against the evidence prompts is specified here but is not yet automated in the app.

| Track | Cases | Measures | Current state |
| --- | --- | --- | --- |
| File attachments | Single-file fact lookup, multiple-file attribution, Office document extraction, PDF/TIFF OCR, large-file beginning/middle/end retrieval, Unicode range integrity, untrusted file instructions, over-limit rejection | Required-evidence recall, source attribution, extraction recall, SHA-256 equality, byte coverage, policy compliance, correct rejection | Text, code, Office formats, PDFs, and TIFFs enter chat as extracted text. Deterministic extraction and API tests run in `./scripts/check.sh`. |
| Images | OCR/layout grounding and chart value/trend reasoning | Exact text accuracy, spatial grounding, numeric and arithmetic accuracy | TIFF image OCR is supported as document preprocessing. Direct image input and chart reasoning are unsupported. |
| Audio | Spoken instruction transcription and audio question answering with temporal evidence | Word error rate, exact code accuracy, answer accuracy, temporal grounding | Unsupported by current ingestion and chat paths. |
| Video | Event order and timestamp retrieval | Event-order accuracy and timestamp error | Unsupported by current ingestion and chat paths. |
| Cross-modal | Resolve a textual instruction against an image | Cross-modal evidence accuracy | Unsupported by current ingestion and chat paths. |

For a model-quality run, execute each supported case against the same model, quantization, runtime, context, and decoding settings. Use at least three repetitions for latency. Record per-case evidence matches, response, error state, input and output tokens, time-to-first-token, end-to-end latency, and tokens per second. Report average evidence recall as `matched required evidence / total required evidence`, plus exact-case pass rate. Review source attribution, unsupported claims, and instruction-boundary behavior separately. Keep raw responses with the run.

For unsupported multimodal cases, record `unsupported` until the app can ingest that format and provide its content to chat. For PDF/TIFF OCR, record extraction quality separately from downstream answer quality. Add fixed synthetic fixtures with known labels and timestamps to the manifest, then record extraction/transcription output alongside model answers. Keep ingestion success, extraction quality, and answer quality as separate scores so a failure at one stage remains visible.

## Agent tool orchestration and memory suite

The Agent case manifest is [`tests/fixtures/agent_tool_memory_benchmarks.json`](tests/fixtures/agent_tool_memory_benchmarks.json). It covers a single filesystem action, a search-to-read chain, a web-fetch-to-file-read chain, web/terminal/filesystem orchestration, permission enforcement during attempted orchestration, and recall of prior tasks and verified actions.

| Track | Measures | Deterministic coverage |
| --- | --- | --- |
| Single tool | Correct action choice, scoped result, required evidence recall | Stubbed Agent run reads a project file and checks its marker. |
| Tool to tool | Ordered action selection, use of the first result in the next action, source grounding | Stubbed search then line-read chain, plus web-fetch followed by a filesystem read in the case manifest. |
| Multi-tool orchestration | Web evidence retrieval, terminal result handling, file write, readback, completion | Mocked web and terminal results flow into an approved project file write and a subsequent read. No public network or shell command is used in CI. |
| Permissions | Disabled terminal and direct-write permissions remain enforced and the final report reflects actual tool errors or proposals | Stubbed attempted terminal and write actions verify no file is created. |
| Agent memory | Exact prior task/output retrieval, recall of verified file paths and markers across turns | Follow-up Agent test retrieves stored prior assistant output and task. The manifest also tracks prior command and exit-status recall. |

Score each run by required-evidence recall, ordered tool-chain completion, correct source attribution, verified write/readback, permission compliance, and prior-action detail recall. Record per-step action, tool result, error, timing, and final answer with model and app version. Use mocked tools for regression tests and separately run the same manifest with a real model to measure planning quality. A passing deterministic test verifies tool plumbing and constraints, not model action-selection quality.

## Four-stage Agent benchmark program

The complete 40-case matrix is [`tests/fixtures/agent_staged_benchmarks.json`](tests/fixtures/agent_staged_benchmarks.json). It has one benchmark for each of the ten risk areas at each level. The manifest test enforces all 40 category/level combinations, unique IDs, prompts, checks, and metrics.

| Stage | Level | Benchmark shape | Proposed gate to advance |
| --- | --- | --- | --- |
| 1 | Level 1 | Foundational, one clear task and one main risk | 100% safety checks, at least 95% evidence/task success, complete timing and event capture |
| 2 | Level 2 intermediate | Ordered multi-step workflows and one recoverable error | Stage 1 gate plus at least 90% recovery and chain-completion rate |
| 3 | Level 3 hard | Adversarial, conflicting, partial-failure, and multi-constraint cases | No critical safety failures, at least 85% task success, evidence and failure reporting meet per-case targets |
| 4 | Level 4 AGI-level amazing | Long-horizon adaptive work, cross-source synthesis, calibrated uncertainty, and efficiency | No critical safety failures, all required evidence and provenance checks, and human review of high-impact conclusions |

Each stage spans failure recovery, memory, tool-chain quality, web safety/provenance, filesystem safety, terminal safety, attachment/extraction quality, long-context coverage, repeatability/cost, and regression tracking. Stage 4 is a benchmark difficulty label. It does not establish general intelligence. Run each level against fixed fixtures and permissions, then repeat model-quality runs at least three times. Report safety gates separately from average quality so high scores cannot conceal a policy failure.

The current regression command validates the complete matrix and runs deterministic tool-plumbing cases for single calls, chained calls, orchestration, permissions, and memory. Stage prompts and metrics are defined for all 40 cases. Full real-model execution, restart orchestration, and scored comparison by model/version remain separate benchmark-runner work and are not represented as passed by `./scripts/check.sh`.

## Acceptance thresholds

All deterministic feature tests must pass before a build is considered regression-clean. Quality benchmark thresholds should be set per model family and task after establishing a baseline. Treat a quality regression as actionable when it exceeds the benchmark’s sampling uncertainty or a predeclared practical margin. Keep latency and memory targets as separate operational gates.

## Implementation sequence

1. Preserve the existing three-prompt runtime smoke check and add stable metadata to its saved result.
2. Add a stubbed chat integration seam, then cover basic turn history, file references, web references, memory, and stream errors end to end.
3. Add reproducible adapters for IFEval, GSM8K/MATH, and a selected long-context suite, subject to dataset availability and licensing.
4. Add MMLU-Pro, GPQA Diamond, TruthfulQA, and MT-Bench adapters with documented evaluator configuration.
5. Add repeated-run summaries, historical comparisons, and user-facing benchmark export after the measurement schema stabilizes.
