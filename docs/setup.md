# Using LLM Studio

Studio runs a Python engine on your Mac. You can use GGUF files with llama.cpp, compatible MLX models, a local OpenAI-compatible server or [GPU Pipeline](https://github.com/allengeer/gpupipeline). GPU Pipeline coordinates access to the GPU across apps.

## Install on Apple Silicon

Use macOS 14 or later and a signed-in desktop session with administrator access for Installer. Apple Intelligence features need a supported Mac with Apple Intelligence enabled and the on-device model available on macOS 26 or later. Basic local inference works independently.

1. Download the arm64 PKG and matching SHA-256 file from [Releases](https://github.com/allengeer/llmstudio/releases). In their folder run `shasum -a 256 -c *.pkg.sha256` and check for OK. Use the Developer ID signed and notarized installer from Releases. Check its signature with `pkgutil --check-signature <package-path>`. CI build artifacts are unsigned test builds.
2. Quit Studio before upgrading. Open the PKG to install **LLM Coding Studio** and **LLM Studio Setup** in Applications. Studio has its own Python. The graphical guide opens after installation, or you can launch it from Applications. Quit Studio before applying settings to avoid competing writes.
3. Review the walkthrough and Metal and RAM checks. Choose a GGUF for Agent, Code and Q&A, or keep existing models. Setup suggests the largest catalog weights within the smaller of Metal's recommended working set and physical RAM minus 4 GiB, less a further 1.5 GiB for runtime overhead. This estimates one model at a time. It cannot guarantee context capacity or tool reliability. The recommendations favor general instruction models for Q&A and code specialists for programming. Larger Macs also get a coding agent option. Review each linked model card and license.
4. Pick the **model folder**. Use the read test to check the actual volume. It writes, syncs and reads a temporary 128 MiB file with macOS caching disabled, then removes it. Setup shows free space and estimated time to read the largest weight file. Below 300 MB/s or above 15 seconds, explicitly accept slower switching or try a faster disk. The estimate excludes runtime startup. Leave room for other apps and future downloads.
5. Choose whether to use GPU Pipeline. If needed, open its bundled PKG from the Services screen, complete macOS Installer and click **Check again**. It installs a login service, menu bar app, private runtime and widget bridge for the current account. Back up the catalog and finish active jobs before upgrading. Setup can register new downloads and restart this shared service. Declining leaves it unchanged. Studio can still discover services that already run.
6. Optionally select HotModel if a compatible app or trusted installer is available. Otherwise Studio downloads from Hugging Face after confirmation. For direct inference install a Metal-enabled llama-server. If Homebrew exists under /opt/homebrew, setup offers to install llama.cpp with consent. Otherwise install [Homebrew](https://brew.sh/) first or configure your own runtime. Downloads can succeed without a runtime.
7. Confirm **Apply setup**. Direct downloads use the pinned revisions, sizes and checksums in [models.json](../packaging/models.json). Setup verifies existing files, never overwrites mismatches, and continues after individual failures. Review the summary. Retry failed models by reopening setup. In Studio, switch modes and check the toolbar model. A preferred path becomes active once discovered. If a service owns a path it takes precedence over the direct file.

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

Saved settings override initial values. Finder launches do not read shell profiles. To use environment variables, export them in Terminal and launch the executable directly. A sample shell configuration is in [.env.example](../.env.example).

Studio stores settings, logs, workspaces and conversation data under `~/Library/Application Support/LLM Coding Studio`. Development builds append ` Dev` to that folder name. GPU Pipeline uses `~/Library/Application Support/GPU Pipeline` for its Python environment, logs, `pipeline.sock` and `config.json`. The model assistant targets the standard service. For another service, configure its catalog separately.

Use trusted workspaces and review proposed commands and edits. Agent tools can change files and run processes with your account permissions. Web research sends queries and fetches external content. Keep private workspaces, logs, local settings and generated benchmark reports out of contributions.

## Troubleshooting and removal

- **Service unavailable** — Check `launchctl print "gui/$(id -u)/com.gpupipeline.service"` and the service log. After catalog edits restart with `launchctl kickstart -k "gui/$(id -u)/com.gpupipeline.service"`.
- **Checksum mismatch** — Setup leaves an existing file untouched. Move the conflicting file aside, check free space and rerun setup. Try the default local folder if a volume cannot perform exclusive renames.
- **Engine exits** — Check `native-engine.log` in Studio’s data folder and confirm the private Python or configured interpreter is executable.
- **Remove** — Quit Studio and remove the app and LLM Studio Setup from Applications. Keep the data directory and model files until backed up. GPU Pipeline is shared. If no other clients need it, review the bundled `/Library/Application Support/GPU Pipeline Installer/uninstall.sh` before using it.
