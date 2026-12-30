# Contributing to LLM Studio

Start with an [open issue](https://github.com/allengeer/llmstudio/issues). A reproducible bug report, a failing test or a correction to the setup guide is a useful contribution. For a large change, describe the proposed behavior in an issue first so others can flag related work.

## Pick a task

- [Validation](https://github.com/allengeer/llmstudio/labels/validation) issues need a test or evidence from a running Mac. Report what you tried, what you saw and what you could not verify.
- [Design](https://github.com/allengeer/llmstudio/labels/design) issues need a decision about how a feature should behave. Include failure and recovery cases.
- P0 marks a safety or data integrity requirement for a specific feature. P1 covers foundations, P2 covers follow-on workflows and P3 covers later additions. Check linked dependencies before starting.

## Report a bug

Include the version and build from **About LLM Studio**, macOS version, Mac chip and memory, steps to reproduce, expected behavior and actual behavior. For inference problems, include the model, quantization, runtime and whether you used GPU Pipeline. A small synthetic example is ideal.

Remove prompts, private source files, usernames, local paths and credentials from logs and screenshots. Report sensitive vulnerabilities privately to the maintainer. Avoid posting exploit details or live credentials in public issues.

## Build and verify

Use an Apple Silicon Mac with full Xcode 26 or later selected, Git and Python 3.12+ on PATH. The example uses Homebrew to install Python. The engine uses the Python standard library. The React fixture projects have [separate optional setup](tests/fixtures/context_projects/README.md).

```sh
git clone https://github.com/allengeer/llmstudio.git
cd llmstudio
brew install python@3.12
export PATH="$(brew --prefix python@3.12)/libexec/bin:$PATH"
scripts/setup.sh
scripts/check.sh
python3 scripts/benchmark_ci.py
open "build/LLM Coding Studio.app"
```

Building first enables the native OCR test. The checks cover the Python engine and the Swift release checker. To run just one test file, use `python3 -m unittest discover -s tests -p test_model_setup.py`.

## Benchmarks

The [macOS workflow](.github/workflows/macos.yml) builds and inspects the package, runs unit and integration tests, then measures UTF-8 source window preparation on a fixed input. Seven timed passes follow a warm-up. Each pass must reconstruct the original text. Compare medians on similar hardware. This measure excludes model generation and GPU throughput.

For live evaluation, configure models and Apple Intelligence first. Run `python3 scripts/run_feature_benchmarks.py --help` to select cases, models and output directory. The web research runner uses the network. Review [benchmark methodology](BENCHMARKS.md) and inspect reports for private data before sharing.

Pull requests, main pushes and manual runs build an unsigned test artifact. Release signing stays on a trusted Mac. The tag workflow rebuilds the source, runs tests and benchmarks, and verifies the signed draft installer before making it public. The repository variable `APPLE_TEAM_ID` selects the expected Developer ID team. No signing credentials are required on GitHub.

## Where to make changes

| Area | Starting point |
| --- | --- |
| Native UI and menu commands | [StudioNative.swift](App/Contents/Resources/StudioNative.swift) |
| Python engine and local API | [studio.py](App/Contents/Resources/studio.py) |
| Model setup and download verification | [Setup.swift](packaging/Setup.swift) and [model_setup.py](packaging/model_setup.py) |
| Desktop shortcuts | [StudioWidget.swift](Widget/StudioWidget.swift) |
| Tests and sample projects | [tests](tests/) |
| Installer and signing | [Release guide](docs/releases.md) |

Development builds use `codes.lonestar.llmstudio.dev` and keep their data in `~/Library/Application Support/LLM Coding Studio Dev`. The release app uses `codes.lonestar.llmstudio` and the setup assistant uses `codes.lonestar.llmstudio.setup`. See [configuration and data](docs/setup.md#configuration-and-data) for runtime overrides. Use a disposable workspace when exercising file writes or shell commands.

For artwork, follow the [visual identity guide](brand/LLM-Studio.pdf). Edit the [vector sources](brand/) and run `scripts/build-icon.sh` with librsvg and macOS iconutil installed. Check small icon sizes as well as the full-size mark.

## Send a pull request

1. Fork the repository if needed. Create a branch from the current `main` and keep it focused on one change.
2. Add a regression test for fixes. Use synthetic fixtures and local test doubles so the default suite works without downloading models or contacting a provider.
3. Rebuild after Swift changes. Run `scripts/check.sh` and `git diff --check`. For UI changes, include a screenshot and describe what you tested in the running app.
4. Review the diff for private data, generated files and model weights. Keep signing material out of Git. Contributors can use the development build without release credentials.
5. Open a pull request against `main`. Link the issue, describe the user-visible result and list tests, limitations and any migration steps. Use `Closes #123` only when the change meets all of that issue’s acceptance criteria.
