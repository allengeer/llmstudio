# LLM Coding Studio

<img src="brand/icon.png" alt="LLM Studio" width="112" />

[Visual identity](brand/LLM-Studio.pdf) · [Vector artwork](brand/)

The release bundle ID is `codes.lonestar.llmstudio`. The setup and development builds use `.setup` and `.dev` suffixes. To rebuild the checked-in Mac icon from `brand/icon.svg`, run `scripts/build-icon.sh` with librsvg and macOS iconutil installed.

A native Mac workspace for local chat, code review and agent tasks. The Swift app starts a Python engine on loopback. Choose a local GGUF, a compatible MLX model, an OpenAI-compatible loopback server or a model managed by [GPU Pipeline](https://github.com/allengeer/gpupipeline). GPU Pipeline coordinates GPU use across clients.

## Install on Apple Silicon

Use macOS 14 or later and a signed-in desktop session with administrator access for Installer. Apple Intelligence features need a supported Mac with Apple Intelligence enabled and the on-device model available on macOS 26 or later. Basic local inference works independently.

1. Download the arm64 PKG and matching SHA-256 file from [Releases](https://github.com/allengeer/llmstudio/releases) when a preview is available. In their folder run `shasum -a 256 -c *.pkg.sha256` and check for OK. Use the Developer ID signed and notarized installer from Releases. Check its signature with `pkgutil --check-signature <package-path>`. CI build artifacts are unsigned test builds.
2. Quit Studio before upgrading. Open the PKG to install **LLM Coding Studio** and **LLM Studio Setup** in Applications. Studio has its own Python. The graphical guide opens after installation, or you can launch it from Applications. Quit Studio before applying settings to avoid competing writes.
3. Review the walkthrough and Metal and RAM checks. Choose a GGUF for Agent, Code and Q&A, or keep existing models. Setup suggests the largest catalog weights within the smaller of Metal's recommended working set and physical RAM minus 4 GiB, less a further 1.5 GiB for runtime overhead. This estimates one model at a time. It cannot guarantee context capacity or tool reliability. The recommendations favor general instruction models for Q&A and code specialists for programming. Larger Macs also get a coding agent option. Review each linked model card and license.
4. Pick the **model folder**. Use the read test to check the actual volume. It writes, syncs and reads a temporary 128 MiB file with macOS caching disabled, then removes it. Setup shows free space and estimated time to read the largest weight file. Below 300 MB/s or above 15 seconds, explicitly accept slower switching or try a faster disk. The estimate excludes runtime startup. Leave room for other apps and future downloads.
5. Choose whether to use GPU Pipeline. If needed, open its bundled PKG from the Services screen, complete macOS Installer and click **Check again**. It installs a login service, menu bar app, private runtime and widget bridge for the current account. Back up the catalog and finish active jobs before upgrading. Setup can register new downloads and restart this shared service. Declining leaves it unchanged. Studio can still discover services that already run.
6. Optionally select HotModel if a compatible app or trusted installer is available. Otherwise Studio downloads from Hugging Face after confirmation. For direct inference install a Metal-enabled llama-server. If Homebrew exists under /opt/homebrew, setup offers to install llama.cpp with consent. Otherwise install [Homebrew](https://brew.sh/) first or configure your own runtime. Downloads can succeed without a runtime.
7. Confirm **Apply setup**. Direct downloads use the pinned revisions, sizes and checksums in [models.json](packaging/models.json). Setup verifies existing files, never overwrites mismatches, and continues after individual failures. Review the summary. Retry failed models by reopening setup. In Studio, switch modes and check the toolbar model. A preferred path becomes active once discovered. If a service owns a path it takes precedence over the direct file.

### HotModel integration status

HotModel is a separate project. This build supports a proposed file handoff. It does not include a HotModel release or guarantee import. Select a trusted PKG in the wizard or set `HOTMODEL_PKG_PATH` to a local PKG at packaging time. Only bundle an installer you are authorized to redistribute.

When selected, setup writes a private JSON file to `~/Library/Application Support/HotModel/Imports/studio-<uuid>.json` before opening the installer or installed app. Schema `studio.model-import.v1` carries the absolute `directory`, mode-to-file map `roles` (agent, coding, chat), `gpuPipeline` preference and unique `models` entries with HTTPS URL, repo, revision, file, size in bytes and SHA-256 digest. A compatible receiver must validate paths, sources and checksums and confirm import. Until a receiver is implemented, leave HotModel off for direct downloads. If an install is canceled, remove the pending file before retrying to prevent duplicate imports.

## About and updates

Choose **About LLM Studio** from the application menu or Studio’s menu bar icon to see the installed version and build. **Check for Updates…** contacts the public [GitHub releases](https://github.com/allengeer/llmstudio/releases) API only on request. No project or conversation data is sent. Stable builds check stable releases. Builds with a version suffix such as `-dev` also check previews. Studio compares version tags, skips drafts and ignores build metadata. Publish a new version tag for each update.

When an update is available, **View Release** opens the release page in your browser. Review the notes and download the installer there. Studio never automatically replaces the app. Offline errors, rate limits and an empty channel are reported separately from an up-to-date result.

## Menu bar and desktop shortcuts

While Studio is running, click the double chevron and star in the Mac menu bar to return to Studio, change modes or open Settings. Closing the last window quits Studio and removes the menu item. The monochrome menu icon uses the simplified mark for contrast at 18 points.

On macOS 14 or later, launch Studio once, then choose **Edit Widgets → LLM Studio** on the desktop. The small and medium widgets link to Chat, Code and Agent. They do not display prompts, start jobs or read model files. Mode switching is disabled during active work. GPU Pipeline has its own independent status widget. Development builds use ad hoc signing. Release packages sign the extension with Developer ID.

## Configuration and data

Use Settings to select a model folder, workspace, local endpoint or runtime executable. Studio scans subdirectories and leaves existing settings intact. Use absolute paths. A disconnected disk can delay discovery. The model folder defaults to `~/Models`.

| Environment variable | Use |
| --- | --- |
| `STUDIO_MODEL_ROOT` | Initial model directory for the engine and live benchmarks. The wizard reads saved settings or uses ~/Models |
| `STUDIO_ENDPOINT` | Initial HTTP loopback API base, normally `http://127.0.0.1:11434/v1` |
| `STUDIO_GPUPIPELINE_SOCKET` | Client socket override for a separately configured service |
| `STUDIO_PYTHON` | Absolute interpreter path tried first by the native launcher |
| `STUDIO_DATA` | Data directory when running the Python engine directly |
| `STUDIO_MODEL_SCAN_TIMEOUT` | Direct engine inventory timeout in seconds, default 30 |
| `STUDIO_INTELLIGENCE` | Direct engine path to the optional compiled Foundation Models helper |

Saved settings override initial values. Finder launches do not read shell profiles. To use environment variables, export them in Terminal and launch the executable directly. A sample shell configuration is in [.env.example](.env.example).

Studio stores settings, logs, workspaces and conversation data under `~/Library/Application Support/LLM Coding Studio`. Development builds append ` Dev` to that folder name. GPU Pipeline uses `~/Library/Application Support/GPU Pipeline` for its Python environment, logs, `pipeline.sock` and `config.json`. The model assistant targets the standard service. For another service, configure its catalog separately.

Use trusted workspaces and review proposed commands and edits. Agent tools can change files and run processes with your account permissions. Web research sends queries and fetches external content. Keep private workspaces, logs, local settings and generated benchmark reports out of contributions.

## Build and verify

Use an Apple Silicon Mac with full Xcode 26 or later selected, Git, Python 3.12+ on PATH. The engine uses the Python standard library. The React fixture projects have [separate optional setup](tests/fixtures/context_projects/README.md).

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

The development build compiles the Swift UI, Vision document extractor and optional Foundation Models helper. Building before testing enables the OCR acceptance test. For a combined installer run `scripts/setup.sh release` from a clean checkout. It fetches the notarized GPU Pipeline 0.3.3 release pinned in [prepare-pipeline.sh](scripts/prepare-pipeline.sh) and checks its SHA-256, signature and stapled ticket. [package.sh](scripts/package.sh) combines both components, checks package contents, probes the packaged service over a temporary socket and generates a checksum in `dist/`. The smoke test runs a temporary process without installing any login services.

## Benchmarks and releases

The [macOS workflow](.github/workflows/macos.yml) builds and inspects the package, runs unit and integration tests, then measures UTF-8 source window preparation on a fixed input. Seven timed passes follow a warm-up. Each pass must reconstruct the original text. Compare medians on similar hardware. This measure excludes model generation and GPU throughput.

For live evaluation, configure models and Apple Intelligence first. Run `python3 scripts/run_feature_benchmarks.py --help` to select cases, models and output directory. The web research runner uses the network. Review [benchmark methodology](BENCHMARKS.md) and inspect reports for private data before sharing.

Pull requests, main pushes and manual runs build an unsigned test artifact. Release signing stays on a trusted Mac. The tag workflow rebuilds the source, runs tests and benchmarks, and verifies the signed draft installer before making it public. The repository variable `APPLE_TEAM_ID` selects the expected Developer ID team. No signing credentials are required on GitHub.

### Publish a release

1. Update `App/Contents/Resources/app_version.json`, merge the reviewed changes and check out the exact main commit to release. Use a clean build directory.
2. Set `APP_SIGN_ID` and `INSTALLER_SIGN_ID` to the Developer ID Application and Installer identities in your keychain. Set `NOTARY_PROFILE` to a notarytool keychain profile, or set `ASC_PRIVATE_KEY_PATH`, `ASC_KEY_ID` and `ASC_ISSUER_ID` locally. Never commit certificates, keys or credential files.
3. Run the commands below. Prepare the draft before pushing the tag. The release job requires the draft and publishes versions with suffixes as prereleases. If verification fails, the draft stays private. Inspect the Actions log, correct the cause and rerun the failed job.

```sh
scripts/setup.sh release
scripts/check.sh
scripts/notarize.sh
scripts/verify-release.sh
version=$(plutil -extract version raw App/Contents/Resources/app_version.json)
pkg="dist/LLM-Studio-$version-arm64.pkg"
gh release create "v$version" --draft --target "$(git rev-parse HEAD)" --title "LLM Studio $version" --generate-notes "$pkg" "$pkg.sha256"
git tag "v$version"
git push origin "v$version"
```

Before tagging, test a fresh install and an upgrade on a disposable Mac. Verify skip, small and large selections, offline failure, rerunning setup without duplicates, preservation of existing entries, a queued prompt after login and a launch without Apple Intelligence.

## Troubleshooting and removal

- **Service unavailable** — Check `launchctl print "gui/$(id -u)/com.gpupipeline.service"` and the service log. After catalog edits restart with `launchctl kickstart -k "gui/$(id -u)/com.gpupipeline.service"`.
- **Checksum mismatch** — Setup leaves an existing file untouched. Move the conflicting file aside, check free space and rerun setup. Try the default local folder if a volume cannot perform exclusive renames.
- **Engine exits** — Check `native-engine.log` in Studio’s data folder and confirm the private Python or configured interpreter is executable.
- **Remove** — Quit Studio and remove the app and LLM Studio Setup from Applications. Keep the data directory and model files until backed up. GPU Pipeline is shared. If no other clients need it, review the bundled `/Library/Application Support/GPU Pipeline Installer/uninstall.sh` before using it.
