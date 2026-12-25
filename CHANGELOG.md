# Changelog

All notable changes to the **Arivu AI** (ಅರಿವು AI) project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

---

## [2.0.0] - 2026-12-24 (Sprint 2.4 — v2.0 Complete)

### Added
- **GPU Acceleration (`useGpuAcceleration` with Automatic CPU Fallback)**:
  - Added `useGpuAcceleration` (`gpuLayers: 99` vs `0`) in `InferenceConfig` (`inference_config.json`) and a **Hardware Backend** selector (`CPU Only (Safe)` vs `GPU Accelerated`) in **Settings → INFERENCE PARAMETERS**.
  - Added `_setModelWithGpuFallback(...)` in `LocalAiService` to offload layers to mobile GPU when enabled and automatically fall back to CPU (`gpuLayers: 0`) if a device lacks Vulkan/GPU support.
- **On-Device Multimodal Vision Assistant (`SmolVLM-500M Vision` + `mmproj`)**:
  - Extended `ModelSpec` with `supportsVision`, `mmprojFileName`, `mmprojDownloadUrl`, `mmprojSizeBytes`, and `totalSizeBytes`.
  - Updated `LocalAiService` to automatically download, verify, load (`LlamaModel(..., projector: ...)`), and clean up multimodal `mmproj` projector files, plus pass `LlamaImageContent` during `askStream(..., imagePath: ...)`.
  - Added Camera / Gallery photo attachment UI & thumbnail preview chip in `ChatScreen`: uses native on-device Vision when a vision model is active, and seamlessly falls back to offline ML Kit OCR on text-only models.
- **3 New 100% Ungated Apache 2.0 Models (8-Model Catalog)**:
  - Added **Qwen3 1.7B Instruct (Q4_K_M)** (~1.19 GB), **Qwen2.5 Coder 1.5B Instruct (Q4_K_M)** (~1.04 GB), and **SmolVLM 500M Vision (Q8_0 + mmproj)** (~595 MB total) to `assets/models/model_catalog.json` — zero Terms & Conditions gates or auth tokens required.

---

## [2.0.0-alpha.3] - 2026-12-23 (Sprint 2.3)

### Added
- **100% Air-Gapped Offline Speech-to-Text (`WhisperSttService`)**:
  - Added `WhisperSttService` (`lib/features/assistant/service/whisper_stt_service.dart`) powered by `whisper_ggml` (`whisper.cpp`) and 16 kHz mono PCM16 audio streaming (`record`).
  - Added `SttEngine` selector (`System On-Device` vs. `Offline Whisper`) in `VoiceConfig` and **Settings → VOICE & VISUALIZER → Speech Recognition Engine** with 1-tap SHA-256 verified **Download Whisper Tiny (~74.1 MB)** and **Delete** controls (protected by `KeepAliveService`).
  - Wired live Whisper streaming + PCM16 RMS equalizer animation into `VoiceAssistantScreen` with automatic graceful fallback to System STT if weights aren't downloaded yet.

---

## [2.0.0-alpha.2] - 2026-12-22 (Sprint 2.2)

### Added
- **100% Offline Camera & Image OCR (`OcrService`)**:
  - Added `OcrService` (`lib/features/document/service/ocr_service.dart`) powered by bundled on-device ML Kit Text Recognition (`google_mlkit_text_recognition`) and `image_picker`.
  - Added **Scan Photo / Receipt (Offline OCR)** actions (Camera & Gallery) in `DocumentIntelligenceScreen` that extract text locally, chunk it, and persist it directly into the SQLite Knowledge Shelf with purple `OCR` badges.
- **Hybrid Semantic RAG v3**:
  - Upgraded `DocumentService` single-doc and multi-doc retrieval with lightweight morphological stemming (`stemToken`), offline conceptual synonym cluster expansion (`expandQueryConcepts`, e.g. *"quit"* $\leftrightarrow$ *"termination notice"*), and multi-concept query coverage scoring.

---

## [2.0.0-alpha.1] - 2026-12-21 (Sprint 2.1)

### Added
- **Opt-In Local Long-Term Personal Memory (SQLite v6)**:
  - Upgraded SQLite schema to **v6** adding an indexed `memories` table (`idx_memories_created`) in `ChatDatabase`.
  - Added `MemoryTool` (`lib/tools/memory_tool.dart`) registered in `ToolRegistry` supporting `<1ms` Fast-Path and structured LLM calls to save (*"Remember that I am a Flutter developer"*), list (*"What do you remember about me?"*), forget specific facts, or clear all memories.
  - Automatically injects up to 10 recent local memories into chat prompts when enabled (`memoryEnabled` persisted in `memory_prefs.json`).
  - Added `MemoryManagerScreen` (**Settings → Personal Memory**) to toggle memory ON/OFF, add facts manually, delete individual facts, or wipe all memories.
- **Multilingual Voice & Chat Support (`AppLanguage`)**:
  - Added `AppLanguage` presets (*English*, *ಕನ್ನಡ Kannada*, *हिन्दी Hindi*, *தமிழ் Tamil*, *తెలుగు Telugu*, *Español Spanish*) inside `VoiceConfig` (`voice_config.json`).
  - Wired preferred language across `ChatScreen` (response language instruction), `VoiceAssistantScreen` (STT `localeId` + response language), `FlutterTts` locale, and **Settings → VOICE & VISUALIZER → Preferred Language**.

---

## [1.3.0] - 2026-11-24

### Added
- **Android Foreground Keep-Alive Service**:
  - Added pure native Kotlin `InferenceKeepAliveService` (`foregroundServiceType="dataSync"`) and `MainActivity` `MethodChannel` bridge (`com.subramanya.arivu_ai/keep_alive`) with silent, low-priority ongoing notifications.
  - Added reference-counted Dart `KeepAliveService` wired automatically into `LocalAiService` to protect long GGUF model downloads and LLM generations when switching apps or locking the screen.

- **TTS Voice Customization & Voice Visualizer Themes**:
  - Added `VoiceConfig` & 5 `VoiceVisualizerTheme` presets (*Indigo Pulse*, *Neon Cyan*, *Sunset Amber*, *Cyberpunk Green*, *OLED Mono*) persisted locally to `voice_config.json`.
  - Added **VOICE & VISUALIZER** controls in Settings: Speech Rate slider (`0.25x–1.0x`), Voice Pitch slider (`0.5x–1.5x`), offline system voice selector, live **"Preview Voice"** audio sample, and visualizer theme swatches.
  - Wired `voiceConfig.applyToTts()` across both `VoiceAssistantScreen` and `ChatScreen`, plus a 1-tap palette button in the Voice Assistant AppBar to cycle themes live.

- **Custom AI Personas & Auto Smart Routing**:
  - Added `AiPersona` & `<1ms` offline `PersonaRouter` (`lib/features/chat/models/ai_persona.dart`) supporting **Auto (Smart Router)**, **Arivu Default**, **Code Mentor** (`temp: 0.2`), **Executive Assistant** (`temp: 0.3`), **Socratic Tutor** (`temp: 0.4`), **Creative Writer** (`temp: 0.75`), and user-defined **Custom Persona** (always preserving non-overridable core safety rules).
  - Persisted active persona and custom system instructions locally in `persona_config.json` via `LocalAiService`.
  - Added 1-tap **AI Persona** selector sheet in the `ChatScreen` AppBar and live **`Handled by <Persona>`** delegation badges above auto-routed assistant replies.

- **Multi-Document Cross-Referencing (Document Intelligence v2)**:
  - Added `SourcedDocumentChunk` model tagging every excerpt with its originating document ID, filename, and citation badge (`filename • Excerpt N`).
  - Added global cross-document BM25 retrieval (`retrieveRelevantChunksAcrossDocuments`) with balanced round-robin lead chunk selection for comparison queries.
  - Added **Compare / Multi-Select Mode** in `DocumentIntelligenceScreen` (AppBar button + card long-press) to select 2+ documents and launch `DocumentWorkspaceScreen` in Cross-Document Analysis mode.
  - Added multi-doc one-tap workflows (*Compare Docs*, *Synthesize All*, *All Action Items*), filename-tagged tappable citation chips, and per-document filter chips in the Document Viewer tab.

- **In-App "Benchmark My Phone" Diagnostics**:
  - Added `BenchmarkScreen` (`lib/features/settings/presentation/benchmark_screen.dart`) accessible from **Settings → Benchmark My Phone**.
  - Runs a standardized offline prompt (`maxTokens: 120, temperature: 0.1`) measuring live **Tokens/sec**, **Words/sec**, **Time-to-First-Token (TTFT)**, **Model Load Time**, and device speed rating (*Blazing Fast*, *Smooth*, *Moderate*, *Lightweight Model Recommended*).
  - Added one-tap **Copy Report** exporting a Markdown table aligned with `docs/BENCHMARKS.md`.

- **Pin & Rename Chat Sessions**:
  - Upgraded SQLite schema to **v5** adding `is_pinned` column to `conversations`, ordering both normal history and search results by `is_pinned DESC, updated_at DESC`.
  - Added `togglePinConversation` and `renameConversation` in `ChatDatabase` plus a 3-dot drawer menu (*Pin to top / Unpin*, *Rename*, *Delete*).

### Fixed & Hardened
- **P0 & P1 Stability Guardrails**:
  - Added an async `Completer` concurrency mutex lock (`_acquireEngineLock` / `_releaseEngineLock`) in `LocalAiService` preventing concurrent native `llama.cpp` calls across Chat, Voice, Document AI, and Settings.
  - Added dynamic context window budgeting (`ChatUtils.computeMaxInputCharacters`) aligned with `InferenceConfig.contextSize` (`1K`, `2K`, `4K`) to prevent KV-cache overflows on 1K Eco and unlock full history on 4K Deep.
  - Offloaded PDF text extraction and semantic chunking to a background Dart `Isolate.run()` in `DocumentService.pickDocument()` to eliminate UI freezes / ANRs on large PDFs.
  - Upgraded model downloads in `LocalAiService` to support **HTTP `Range` (`206 Partial Content`) resumable downloads**, `CancelToken` **Pause / Resume** UI in `ModelSetupScreen`, and automatic corruption cleanup.
  - Added OS memory pressure observer (`WidgetsBindingObserver.didHaveMemoryPressure`) in `ArivuAiApp` and Low-RAM advisory banners in Settings.
- **Production Release Hardening (P2)**:
  - Enabled R8 code shrinking, obfuscation, and resource shrinking (`isMinifyEnabled`, `isShrinkResources`) with dedicated `android/app/proguard-rules.pro`.
  - Added `android/key.properties.example` release signing template and `.gitignore` protection for keystores/credentials.
  - Added Android 11+ `<queries>` package visibility in `AndroidManifest.xml` for `AppLauncherTool` and `AlarmTimerTool`.

---

## [1.2.0] - 2026-11-21

### Added
- **Dedicated Document Intelligence Workspace**:
  - Added persistent offline **Knowledge Shelf** (`DocumentIntelligenceScreen`) backed by SQLite schema v4 (`documents` table with `idx_documents_created`).
  - Added 2-tab **Document Workspace** (`DocumentWorkspaceScreen`) featuring an **Ask Arivu** RAG Q&A tab and a **Document Viewer** tab with live offline keyword search.
  - Added one-tap specialized AI document workflows: *Executive Summary*, *Key Takeaways*, *Generate Q&A*, and *Action Items*.
  - Added interactive **tappable source citation chips** (`Source: Excerpt N`) below AI answers opening a verbatim preview bottom sheet.
  - Integrated direct navigation shortcuts in the `ChatScreen` AppBar and Drawer.

- **Two-Tier Hybrid Tool Calling Engine**:
  - Added `NlpNormalizer` (`lib/tools/nlp_normalizer.dart`) converting written number words, colloquial durations (*"half an hour"*, *"an hour and a half"*), and relative clock times (*"half past six"*, *"quarter to eight"*) for `<1ms` Tier 1 Fast-Path matching.
  - Added `ToolCallParser` (`lib/tools/tool_call_parser.dart`) supporting `<tool_call>` XML blocks, Markdown fences, raw JSON, and lenient auto-repair for small model formatting quirks.
  - Added `executeWithArgs` structured argument execution across all 8 `PocketTool` implementations and Tier 2 local LLM fallback in `ToolRegistry.dispatch` and `LocalAiService.askOnce`.

- **Full Offline Reminder Management**:
  - Upgraded `ReminderTool` and `NotificationService` to support **listing upcoming reminders** with relative time formatting (*"give me the list of reminders"*), **cancelling specific reminders** by title or number (*"cancel reminder to drink water"*), and **cancelling all reminders** (*"cancel all reminders"*).
  - Automatically marks expired past reminders as completed in SQLite and added cross-platform safety guards for unit testing.

- **Chat Ergonomics & SQLite Indexing**:
  - Added intelligent **Streaming Auto-Scroll** and an interactive **Stop Generation** button during token streaming.
  - Added **Regenerate Response** for the latest assistant reply and **Edit Prompt** for user messages with automatic downstream SQLite history truncation (`deleteMessage`, `deleteMessagesFrom`).
  - Added SQLite B-tree database indexing (schema v3) across `messages`, `conversations`, and `reminders`.

---

## [1.0.0] - 2026-11-10

### Added
- **Core On-Device AI Engine**:
  - Embedded `llama.cpp` machine learning runtime via `llamadart` executing quantized GGUF language models directly on mobile CPU with zero cloud dependencies.
  - Decoupled single-source-of-truth model catalog ([`assets/models/model_catalog.json`](assets/models/model_catalog.json)) supporting 5 open-weight models:
    - *SmolLM2 360M Instruct* (386 MB, Ultra-Fast & Voice)
    - *SmolLM2 1.7B Instruct* (1.05 GB, 4-bit Edge Intelligence)
    - *Qwen2.5 0.5B Instruct* (524 MB, Compact & Multilingual)
    - *Qwen3 0.6B Q8_0* (639 MB, Default boot model)
    - *Qwen2.5 1.5B Instruct* (1.03 GB, High Intelligence & Code)
  - Supply-chain security verification with GGUF binary magic header check (`0x47, 0x47, 0x55, 0x46`) and streaming SHA-256 cryptographic digest matching.
  - Multi-model storage manager with on-device hot-swapping and one-tap inactive model deletion in Settings to reclaim phone storage.

- **Inference Parameter Tuning in Settings**:
  - Configurable CPU generation threads (`1`, `2`, `4`, `6`, `8`) with dynamic live reload on active models without app restart.
  - Continuous sampling temperature slider (`0.0`–`1.0`) with real-time semantic badges (*Strict*, *Balanced*, *Creative*).
  - Context window size selection chips (`1K Eco`, `2K Default`, `4K Deep`).
  - Max generation token caps (`128`, `256`, `512`, `1024`).
  - Persistent storage in `inference_config.json` and a one-tap *Reset Defaults* action.

- **Full-Duplex Conversational Voice Assistant**:
  - Sentence-by-sentence streaming audio playback queue with delimiter-based buffering (`.`, `?`, `!`, `\n`) minimizing voice latency to `<1.5s`.
  - Auto-continuous hands-free dialogue loop with automatic microphone reactivation, silence timeout, and voice exit commands (*"stop"*, *"exit"*, *"quit"*).
  - Tap-to-interrupt (barge-in) instantly terminating audio playback and switching back to speech listening.
  - Live audio visualizer featuring 24-band animated waveform bars and responsive glowing orb dynamically scaled by real-time microphone RMS volume via `onSoundLevelChange` with exponential smoothing.
  - Enforced on-device speech recognition (`onDevice: true`).

- **Central Tool Registry & Deterministic Offline Tools**:
  - Central dispatcher `ToolRegistry` and extensible `PocketTool` contract executing device commands in `<1ms` without LLM latency or hallucination.
  - Native Android Clock alarms and countdown timers via `android_intent_plus` intents (`ACTION_SET_ALARM`, `ACTION_SET_TIMER`, `ACTION_DISMISS_ALARM`).
  - Exact scheduled reminders with `flutter_local_notifications` and timezone support, persisted to internal SQLite.
  - Deterministic offline arithmetic calculator with recursive descent parser evaluating PEMDAS operations, floating points, percentages, powers, and roots.
  - Application launcher for common Android apps (Camera, YouTube, Maps, WhatsApp, Chrome, Gallery, Email, Dialer, Messages, Spotify).
  - System settings shortcuts (Wi-Fi, Bluetooth, Display, Sound, Battery, Location, Airplane Mode).
  - Hardware camera flashlight control via `torch_light` and live battery diagnostics via `battery_plus`.

- **Offline Document Chat (Local RAG)**:
  - Local document ingestion supporting `.pdf`, `.txt`, and `.md` attachments directly in chat.
  - Pure Dart PDF text extraction via `syncfusion_flutter_pdf` with zero cloud or OS PDF dependencies.
  - Overlapping semantic boundary chunking (~600 chars with 80-char overlap).
  - Fast in-memory BM25 relevance retrieval (<2ms) with English stopword filtering.
  - Grounded anti-hallucination system prompt injection with interactive attachment chip displaying name, size, and chunk count.

- **Conversation Search & Chat Export**:
  - Full-text keyword search across chat titles and message history in the drawer with live query filtering and matching snippet previews.
  - Formatted Markdown (`.md`) transcript generation via `ChatExportService`.
  - Native Android share sheet integration (`share_plus`) and one-tap clipboard copy.

- **Zero-Cloud Privacy & Security**:
  - Sandboxed local SQLite database (`chat_history.db`) in private internal storage.
  - `android:allowBackup="false"` in `AndroidManifest.xml` preventing automated cloud extraction.
  - One-tap permanent *Wipe All Chat History* in Settings.
  - Zero telemetry, analytics SDKs, or ad tracking.

- **Licensing & Legal**:
  - Apache License, Version 2.0 with a 4-part Supplemental AI & Hardware Safety Addendum covering AI hallucination disclaimers, hardware automation actions, third-party model weights, and air-gapped security.
