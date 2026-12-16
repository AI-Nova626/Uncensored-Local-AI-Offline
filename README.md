# Uncensored Local AI

An offline-first **Android** Flutter application for running local GGUF Large Language Models natively on-device using `llamadart` (`llama.cpp`), with a built-in model manager, Markdown chat UI, collapsible reasoning display, and an OpenAI-compatible local HTTP API server.

---

## Features

- **100% On-Device Inference**
  - Runs GGUF models locally via `llamadart` (`llama.cpp`) with zero external API keys or cloud dependencies.
  - Supports **CPU**, **Vulkan**, and **OpenCL** backends on `android-arm64`, with automatic SoC core-based configuration and manual GPU layer override (`0`–`99`).
  - Automatically adapts context size (`2048` tokens for models under `3.5 GB`, `1024` tokens for larger models) to balance capability and Android memory limits.

- **GGUF Chat Templates & Reasoning Support**
  - Uses each GGUF model's embedded chat template via `LlamaEngine.create(...)` (supporting Qwen3, Gemma, Llama 3, Phi-3, and custom models).
  - Supports `<think>...</think>` reasoning models with a collapsible **Thought process** block in chat bubbles while keeping final answers clean for reading and copying.

- **Model Library & Custom Imports**
  - Filterable catalog (**All**, **Downloaded**, **Uncensored**, **Custom**).
  - Resumable HTTP model downloads with real-time progress percentage, speed, remaining size, and ETA.
  - Import local `.gguf` files, scan an entire folder for `.gguf` models, or add custom models from a direct download URL.
  - RAM/file-size warning dialogs for large models (`>= 3.5 GB`) and cache cleanup tools.

- **Chat & Personalization**
  - Persistent local chat history stored with **Hive** (`chats`, `settings`, `models_meta`).
  - Live token-per-second (`t/s`) generation speed, Markdown rendering with syntax-styled code blocks, and one-tap message copy.
  - Configurable **Global System Prompt** and **Temperature** (`0.0`–`2.0`).
  - Adaptive Android phone (bottom navigation + drawer) and tablet/foldable (collapsible sidebar) layouts, with **Dark** and **Light** themes.

- **OpenAI-Compatible Local API Server**
  - Built-in local HTTP server (default `http://127.0.0.1:4891/v1`) exposing:
    - `GET /healthz`
    - `GET /v1/models`
    - `POST /v1/chat/completions` (streaming SSE and non-streaming)
  - Configurable port (`1024`–`65535`), optional LAN exposure (`0.0.0.0`), and an in-app **Sample Endpoints & Testing** screen.

- **Android Background Reliability & Diagnostics**
  - Foreground service + wake lock (`wakelock_plus`, `flutter_foreground_task`) to keep long downloads and inference alive.
  - Battery optimization check and settings prompt (`disable_battery_optimization`).
  - Built-in **App Logs** screen with level filters (`All`, `Info`, `Warnings`, `Errors`) and clipboard export.

---

## Included Model Catalog

Configured in [`assets/models_catalog.json`](assets/models_catalog.json):

| Model | File | Size | Min RAM | Category |
| --- | --- | --- | --- | --- |
| Gemma 2 2B Abliterated | `gemma-2-2b-it-abliterated-Q4_K_M.gguf` | 1.6 GB | 4 GB | `UNCENSORED` |
| Qwen3.0 SpaceAgent Claude 4B Uncensored | `Qwen3.0-SpaceAgent-Claude-4B-Uncensored.Q3_K_S.gguf` | 2.05 GB | 6 GB | `UNCENSORED` |
| Phi-3.5 Mini 3.8B | `Phi-3.5-mini-instruct-Q4_K_M.gguf` | 2.2 GB | 6 GB | `STANDARD` |
| Qween3_4B_thinking_finetune | `qwen3-4b-thinking-2507.Q4_K_M.gguf` | 2.5 GB | 6 GB | `STANDARD` |
| Dolphin 2.9 Llama 3 8B | `dolphin-2.9-llama3-8b-Q4_K_M.gguf` | 4.9 GB | 8 GB | `UNCENSORED` |
| Gemma 4 E4B Heretic | `gemma-4-E4B-it-ultra-uncensored-heretic-Q4_K_M.gguf` | 5.34 GB | 8 GB | `UNCENSORED` |

---

## Tech Stack

- **Framework:** Flutter (Android-only, `android-arm64`)
- **LLM Engine:** [`llamadart`](https://pub.dev/packages/llamadart) (`^0.6.10`) with `cpu`, `vulkan`, and `opencl` native backends
- **State Management & Routing:** `get` (`GetX`)
- **Local Persistence:** `hive` / `hive_flutter`
- **UI & Markdown:** `flutter_markdown`, `flutter_animate`, `percent_indicator`
- **Background & Files:** `wakelock_plus`, `flutter_foreground_task`, `disable_battery_optimization`, `file_picker`, `http`

---

## Project Structure

```text
├── android/                        # Android native project & manifest
├── assets/
│   └── models_catalog.json         # Built-in downloadable GGUF catalog
├── lib/
│   ├── bindings/                   # GetX dependency injection bindings
│   ├── controllers/                # Chat, model, and theme controllers
│   ├── models/                     # Hive models & catalog/download data classes
│   ├── routes/                     # Named route configuration
│   ├── screens/                    # Splash, Home, Models, Settings, API Endpoints, Logs
│   ├── services/                   # LLM, ModelManager, Storage, Local API, Wakelock, Logs
│   ├── theme/                      # Color tokens and Material 3 light/dark themes
│   └── widgets/                    # ChatBubble, ChatSidebar, ModelCard, TypingIndicator
├── test/                           # Unit and widget tests
└── pubspec.yaml
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** (`>= 3.41.0`) and **Dart SDK** (`^3.11.4`)
- **Android SDK / NDK** (for building `android-arm64` native backends)
- An **ARM64 Android device** (recommended 4 GB+ RAM for 2B models, 6 GB+ RAM for 4B models, 8 GB+ RAM for 8B/E4B models)

### Installation & Build

```bash
# 1. Install dependencies
flutter pub get

# 2. Run on a connected Android device
flutter run

# 3. Build a release APK (arm64)
flutter build apk --release --target-platform android-arm64
```

### Running Tests

```bash
flutter analyze
flutter test
```

---

## Local API Usage

1. Load any model in the **Models** tab.
2. Open **Settings → Local API Server** and enable **Local API server** (default port `4891`).
3. Send OpenAI-compatible requests to `http://127.0.0.1:4891/v1`:

```bash
curl http://127.0.0.1:4891/v1/models

curl http://127.0.0.1:4891/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "local",
    "messages": [
      {"role": "user", "content": "Hello!"}
    ]
  }'
```

> Enable **Allow External Connections** in Settings only on trusted networks, as it binds the server to `0.0.0.0`.
