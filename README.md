<img src="brand/icon.png" alt="" width="88" align="right" />

# LLM Studio

Chat with local AI models, edit code and run agents on your Mac.

**[Download for Mac](https://github.com/allengeer/llmstudio/releases)** · Apple Silicon · macOS 14 or later

## Install

Open the signed `.pkg` from [Releases](https://github.com/allengeer/llmstudio/releases), or use [Homebrew](https://brew.sh/).

Use the [shared Homebrew tap](https://github.com/allengeer/brews) on Apple Silicon with macOS 14 or later.

```sh
brew tap allengeer/brews https://github.com/allengeer/brews.git
brew trust --cask allengeer/brews/gpu-pipeline allengeer/brews/llmstudio
brew install --cask allengeer/brews/llmstudio
```

Skip the trust command if your Homebrew version doesn’t support it. If you already installed LLM Studio outside Homebrew, keep using the original installer. For a previous tap, see the [migration guide](https://github.com/allengeer/brews#moving-from-separate-taps). On a clean Mac, Homebrew installs GPU Pipeline before LLM Studio.

### Manage the Homebrew installation

The cask currently tracks the development release. If other apps rely on a Homebrew-managed GPU Pipeline, run `brew tab --installed-on-request --cask gpu-pipeline` before removing Studio.

To upgrade, run

```sh
brew update
brew upgrade --cask allengeer/brews/llmstudio
```

To uninstall, run `brew uninstall --cask allengeer/brews/llmstudio`. Keep the [shared tap](https://github.com/allengeer/brews) if you use its other casks. [View the cask definition](https://github.com/allengeer/brews/blob/main/Casks/llmstudio.rb).

## Get started

1. In **LLM Studio Setup**, choose an existing model or download one recommended for your Mac. For GGUF models, install llama.cpp when prompted.
2. Open **LLM Coding Studio** and select a model in the toolbar.

Try **Chat** to ask questions about a document, **Code** to review a file, or **Agent** to work through a task. Review permissions before letting an agent run commands or change files.

[Setup and troubleshooting](docs/setup.md) · [Contributing](CONTRIBUTING.md) · [Open issues](https://github.com/allengeer/llmstudio/issues)
