<img src="brand/icon.png" alt="" width="88" align="right" />

# LLM Studio

Chat with local AI models, edit code and run agents on your Mac.

**[Download for Mac](https://github.com/allengeer/llmstudio/releases)** · Apple Silicon · macOS 14 or later

## Install

Open the signed `.pkg` from [Releases](https://github.com/allengeer/llmstudio/releases), or use [Homebrew](https://brew.sh/).

```sh
brew tap allengeer/gpupipeline https://github.com/allengeer/gpupipeline-brew.git
brew tap allengeer/llmstudio https://github.com/allengeer/llmstudio-brew.git
brew trust --cask allengeer/gpupipeline/gpu-pipeline allengeer/llmstudio/llmstudio
brew install --cask allengeer/llmstudio/llmstudio
```

Skip the trust command if your Homebrew version doesn’t support it. The [Studio cask](https://github.com/allengeer/llmstudio-brew) installs GPU Pipeline when needed. If you already installed Studio another way, keep using that installer.

## Get started

1. In **LLM Studio Setup**, choose an existing model or download one recommended for your Mac. For GGUF models, install llama.cpp when prompted.
2. Open **LLM Coding Studio** and select a model in the toolbar.

Try **Chat** to ask questions about a document, **Code** to review a file, or **Agent** to work through a task. Review permissions before letting an agent run commands or change files.

[Setup and troubleshooting](docs/setup.md) · [Contributing](CONTRIBUTING.md) · [Open issues](https://github.com/allengeer/llmstudio/issues)
