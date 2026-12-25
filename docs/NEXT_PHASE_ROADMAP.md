# Arivu AI — Next Phase Roadmap & Feature Specification (v2.0+)

This document defines the architectural plan, feature enhancements, and new capabilities for the upcoming development phases of **Arivu AI (ಅರಿವು AI)**.

---

## 1. Executive Summary & Vision

With **Version 1.0** established as a rock-solid, 100% air-gapped offline AI assistant with 7 device tools, local RAG document chat, multi-model management, and responsible AI safety guardrails, **Version 2.0+** focuses on three strategic pillars:

1. **User Experience & Interaction Polish**: Seamless conversational ergonomics, auto-scrolling, generation control, and persistent knowledge libraries.
2. **Performance & Hardware Acceleration**: Leveraging mobile GPUs (Vulkan/OpenCL) for 2x–4x faster token throughput and embedding an offline STT engine (Whisper/Vosk).
3. **Agentic Capabilities & Personalization**: Multi-document cross-referencing, custom AI personas, and local vision/multimodal inference.

---

## 2. Enhancements to Existing Features

### A. Chat Screen & Conversational Ergonomics
| Improvement | Current Behavior (v1.0) | Planned Enhancement (v2.0) | Technical Approach |
| :--- | :--- | :--- | :--- |
| **Streaming Auto-Scroll** | User must manually drag down to read incoming streaming text. | **Implemented in v1.1**: Screen smoothly follows the streaming token output with intelligent pause if the user scrolls up. | Attached `ScrollController` with threshold check (`extentAfter < 160`) and post-frame smooth animation. |
| **Stop / Cancel Generation** | User must wait for generation to complete or exit the screen. | **Implemented in v1.1**: Send button transitions into an interactive red square **"Stop"** button during inference. | Aborts active `askStream` loop via `_isCancelled` and finalizes partial response to SQLite. |
| **Regenerate & Edit Prompt** | Messages are immutable once submitted. | **Implemented in v1.1**: Tapping a user message allows editing and resubmitting; assistant responses feature a "Regenerate" button. | Delete downstream messages from SQLite (`deleteMessage`, `deleteMessagesFrom`) and re-feed context to `askStream`. |
| **Database Indexing & Pagination** | Full table scan on `SELECT` queries across all messages. | **Implemented in v1.1**: Added B-tree indices on `messages(conversation_id, created_at)`, `conversations(updated_at)`, and `reminders(is_completed, scheduled_at)`. | Added `CREATE INDEX IF NOT EXISTS` in SQLite schema migration (v3). |
| **Pin & Organize Chats** | Chronological ordering only. | **Implemented in v1.3**: Pin important conversations to the top and custom rename chat sessions via the drawer menu. | Added `is_pinned INTEGER NOT NULL DEFAULT 0` column in SQLite schema migration (v5), pinned-first ordering, and `PopupMenuButton` actions. |

---

### B. Voice Assistant & Hands-Free Mode
| Improvement | Current Behavior (v1.0) | Planned Enhancement (v2.0) | Technical Approach |
| :--- | :--- | :--- | :--- |
| **TTS Voice & Tone Customization** | Uses default system TTS voice and fixed speech rate. | **Implemented in v1.3**: Settings UI with Speech Rate (`0.25x–1.0x`), Voice Pitch (`0.5x–1.5x`), offline system voice picker, and live "Preview Voice" sample applied to Chat & Voice Assistant. | Added `VoiceConfig` persisted to `voice_config.json` and wired `applyToTts` across `ChatScreen`, `VoiceAssistantScreen`, and `SettingsScreen`. |
| **Visualizer Themes** | Standard dynamic purple/indigo center-weighted bars. | **Implemented in v1.3**: User-selectable visualizer themes (*Indigo Pulse*, *Neon Cyan*, *Sunset Amber*, *Cyberpunk Green*, *OLED Mono*) in Settings and via 1-tap Palette cycler in Voice Assistant. | Added `VoiceVisualizerTheme` enum presets wired into `VoiceUtils.getGradients` and `getPrimaryColor`. |
| **True Offline Wake-Word** | Requires manual button tap to initiate listening. | Hands-free wake phrase activation (*"Hey Arivu"* or *"Wake Up"*). | Integrate lightweight, zero-cloud wake-word engine (e.g. Porcupine or openWakeWord ONNX). |

---

### C. Offline Document Intelligence (Local RAG)
| Improvement | Current Behavior (v1.0) | Planned Enhancement (v2.0) | Technical Approach |
| :--- | :--- | :--- | :--- |
| **Dedicated Document Workspace & Knowledge Shelf** | Documents are attached per-chat and discarded when closed. | **Implemented in v1.2**: Dedicated Document Intelligence screen with persistent SQLite Knowledge Shelf, 2-tab Ask/Viewer workspace, and one-tap AI workflows (*Summarize*, *Key Takeaways*, *Q&A*, *Action Items*). | Added `documents` table in SQLite schema migration (v4), `DocumentIntelligenceScreen`, and `DocumentWorkspaceScreen`. |
| **Source Citation Previews** | Response answers based on chunks without direct source preview. | **Implemented in v1.2**: Interactive tappable citation chips (`Source: Excerpt N`) below answers; tapping opens a bottom sheet displaying the verbatim document excerpt. | Attached retrieved `DocumentChunk` citations to each Q&A response with interactive modal preview. |
| **Multi-Document Ingestion** | Single document analysis per workspace session. | **Implemented in v1.3**: Multi-select Compare mode in Knowledge Shelf for cross-document Q&A, *Compare Docs*, *Synthesize All*, filename-tagged citations, and Viewer document filter chips. | Added `SourcedDocumentChunk`, `retrieveRelevantChunksAcrossDocuments`, and multi-document `DocumentWorkspaceScreen`. |

---

### D. Multi-Model Manager & Hardware Diagnostics
| Improvement | Current Behavior (v1.0) | Planned Enhancement (v2.0) | Technical Approach |
| :--- | :--- | :--- | :--- |
| **On-Device Benchmark Tool** | User has to estimate model speed from debug logs. | **Implemented in v1.3**: Built-in "Benchmark My Phone" screen in Settings measuring real-world tokens/sec, words/sec, TTFT, and model load time with Markdown report copy. | Created `BenchmarkScreen` and `BenchmarkResult` running a standardized 120-token offline prompt. |
| **Quantization Selectors** | Fixed single quantization per catalog model (Q8_0 or 4-bit). | Allow users to pick between `Q4_K_M` (Fastest/Lowest RAM) and `Q8_0` (Highest precision) per model. | Add alternate `downloadUrl` and size parameters in `assets/models/model_catalog.json`. |

---

## 3. Breakthrough Next-Phase Features (v2.0+)

### 1. Hardware Acceleration (Vulkan / NPU / OpenCL)
- **Goal**: Accelerate on-device inference speed from ~8–12 tokens/sec on CPU to **20–40+ tokens/sec** on mobile GPU.
- **Implementation**:
  - Compile `llama.cpp` native shared libraries (`libllama.so`) with `GGML_VULKAN=ON` for Android (supporting Adreno 600+ and Mali G-series).
  - Add fallback logic to CPU when GPU memory is constrained.

### 2. 100% Offline Speech-to-Text (Local Whisper / Vosk)
- **Goal**: Eliminate reliance on Google Speech Services or Apple Dictation so voice dictation works on custom Android ROMs (GrapheneOS, CalyxOS) without Google Play Services.
- **Implementation**:
  - Integrate on-device quantized `whisper-tiny` or `vosk-android` via Dart FFI.
  - Process 16kHz PCM audio buffers in local RAM with zero network connectivity.

### 3. Custom AI Personas & Role Selector *(Implemented in v1.3)*
- **Status**: **Completed** (`lib/features/chat/models/ai_persona.dart`, `persona_config.json`, `ChatScreen` AppBar selector & delegation badges).
- **Capabilities**:
  - ✨ **Auto (Smart Router)**: `<1ms` offline intent router that automatically delegates coding, executive, creative, and study prompts to the right specialist persona and shows a `Handled by <Persona>` badge.
  - 💼 **Executive Assistant**, 💻 **Code Mentor**, 🎓 **Socratic Tutor**, ✍️ **Creative Writer**, and 🛠️ **Custom Persona** (persisted locally while enforcing non-overridable safety guardrails).

### 4. Background Keep-Alive & Long Inference Execution *(Implemented in v1.3)*
- **Status**: **Completed** (`InferenceKeepAliveService.kt`, `MainActivity.kt` `MethodChannel`, `lib/features/chat/service/keep_alive_service.dart`).
- **Implementation**:
  - Pure native Kotlin foreground service (`FOREGROUND_SERVICE_DATA_SYNC`) with a silent low-priority notification (*"Arivu AI — Generating offline response..."* / *"Downloading Model..."*).
  - Reference-counted Dart `KeepAliveService` automatically starts during `LocalAiService` downloads & generations and releases cleanly in `finally`.

### 5. Multimodal Vision Assistant (Local VLM)
- **Goal**: Enable offline image understanding (reading receipts, describing diagrams, analyzing photos).
- **Implementation**:
  - Integrate compact multimodal vision models (such as `SmolVLM-500M` or `Moondream2 GGUF`).
  - Add camera and gallery picker directly in chat; image is processed locally on CPU/GPU without cloud egress.

---

## 4. Architecture & Technical Refinement

| Layer | Current State | Target Architecture |
| :--- | :--- | :--- |
| **State Management** | Hybrid (`StatefulWidget` + `ChangeNotifier` + `Riverpod`) | **Unified Riverpod 3.x**: Migrate `LocalAiService` to `NotifierProvider`, introducing clean `ChatState` and `InferenceState`. |
| **Data Layer** | Single SQLite helper (`ChatDatabase`) | **Repository Pattern**: `IChatRepository`, `IDocumentRepository`, `IModelRepository` for testability and mock injection. |
| **Tool Calling** | **Implemented in v1.2 (Hybrid Two-Tier Engine)**: `<1ms` Fast-Path with `NlpNormalizer` + structured `<tool_call>` LLM fallback & `ToolCallParser` auto-repair, plus full Reminder CRUD (create, list, cancel). | **GBNF Constrained Decoding**: Add native llama.cpp JSON grammar constraints for zero-hallucination multi-tool chaining. |

---

## 5. Phased Roadmap Delivery Matrix

```
                     ARIVU AI ROADMAP (v1.0 -> v2.2)
========================================================================
[Phase 1-8] COMPLETED (v1.0)
  ├── On-Device GGUF Inference (SmolLM2 / Qwen)
  ├── Sentence-Streaming TTS & Continuous Voice Loop
  ├── 7 Offline Device Tools & Central Tool Registry
  ├── Offline RAG (PDF/TXT/MD with BM25)
  ├── Search, Markdown Export & Theme Engine
  ├── Error Boundary & Crash Recovery Screen
  └── Responsible AI Safety Interceptor & Policy
------------------------------------------------------------------------
[Phase 9] PERFORMANCE, ERGONOMICS & HYBRID TOOLS (v1.1 - v1.2) ◄── COMPLETED
  ├── [x] Chat Streaming Auto-Scroll & Stop Generation Button
  ├── [x] Regenerate Response & Edit Prompt (with SQLite history truncation)
  ├── [x] SQLite B-Tree Database Indexing (schema v3)
  ├── [x] Two-Tier Hybrid Tool Calling (NlpNormalizer + ToolCallParser LLM fallback)
  ├── [x] Full Reminder Management (Create, List Upcoming, Cancel Specific / All)
  └── [x] Dedicated Document Intelligence Workspace (SQLite v4 Knowledge Shelf,
          2-Tab Viewer & Q&A, One-Tap Actions, Tappable Source Citations)
------------------------------------------------------------------------
[Phase 10] EXTENDED CAPABILITIES & PERSONAS (v1.3) ◄── COMPLETED
  ├── [x] Multi-Document Cross-Referencing in Knowledge Shelf
  ├── [x] On-Device "Benchmark My Phone" Diagnostics Screen
  ├── [x] Pin & Rename Chat Sessions in Drawer (SQLite v5)
  ├── [x] P0/P1 Stability Guardrails & P2 R8 Release Hardening
  ├── [x] Custom AI Personas & Smart Auto-Router
  ├── [x] TTS Voice Selector, Pitch & Speech Rate Controls in Settings
  ├── [x] Voice Visualizer Color Themes
  └── [x] Android Foreground Keep-Alive Service
------------------------------------------------------------------------
[Phase 11] v2.0 FOUNDATION, OFFLINE OCR, STT, GPU & VISION (v2.0) ◄── COMPLETED
  ├── [x] Sprint 2.1: Opt-In Local Long-Term Memory (SQLite v6) & Multilingual Support
  ├── [x] Sprint 2.2: Offline Camera/Photo OCR + Hybrid Semantic RAG v3 (Stemming & Synonyms)
  ├── [x] Sprint 2.3: 100% Air-Gapped Offline Whisper STT (`whisper_ggml` + `record`)
  └── [x] Sprint 2.4: GPU Acceleration (CPU Fallback), Local Vision (SmolVLM-500M) & 8-Model Catalog
------------------------------------------------------------------------
[Phase 12] ON-DEVICE MULTIMODAL VISION (v2.2)
  ├── Camera & Photo Ingestion via SmolVLM / Moondream2 GGUF
  └── Offline Visual Question Answering (VQA)
========================================================================
```

---

## 6. Priority Recommendations for v2.0 (Phase 11 & Beyond)

With **Phases 1–10 100% completed in v1.3.0**, the highest-impact roadmap items for **Arivu AI v2.0** are:

1. **100% Offline Speech-to-Text (`whisper.cpp` / Vosk)**: Remove Google Speech Services dependency for true air-gapped voice dictation on all Android ROMs.
2. **Vulkan / OpenCL GPU Acceleration**: Achieve 20–40+ tokens/sec on mobile GPUs.
3. **Hybrid Semantic Vector RAG + Scanned PDF OCR**: Combine BM25 with tiny local embeddings (`bge-micro` / `all-MiniLM`) and OCR for scanned documents.
4. **On-Device Multimodal Vision (`SmolVLM` / `Moondream2` GGUF)**: Offline camera & photo understanding for receipts, notes, and diagrams.
