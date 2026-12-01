# BOSS AI • KETTVAN (Flutter Android App)

Production-structured Flutter (Dart) Android application (`com.kettvan.bossai.flutter`) built from `BOSS_AI_Starter_Source-1` and incorporating the visual design, multi-brain architecture, OpenJarvis workflows, voice loop, and 8-stage AI Video Editor studio from all four reference guides:

1. **`Jarvis_AI_Assistant_Guide_aryannn.tech.pdf`** — `#040812` dark sci-fi UI with Glowing Amber (`#FFB300`) and Deep Blue (`#29B6F6`) accents (zero green colors), large pulsing circular AI core, `Idle` / `Listening` / `Thinking` / `Speaking` status badges, responsive right-side chat log on wide screens, bottom voice/media input bar, top-corner settings, ElevenLabs voice option, `memory.json`, and 401/429/404/503 error diagnostics.
2. **`Aryan_Patel_JARVIS_Phone_Guide.pdf`** — `"Jarvis"` wake-word voice loop, OpenRouter free (`google/gemma-4-31b-it:free`), Google Gemini, and Local Ollama (`llama3.2:3b`) brains, `REMIND|YYYY-MM-DD HH:MM|what` protocol + Tamil/English/Tanglish/Hinglish reminders, and confirmation-gated phone actions.
3. **`Aryan_Patel_OpenJarvis_Setup_Guide.pdf`** — OpenJarvis modes (`Morning Briefing`, `Deep Research` with citations, `Code Assistant`, `Scheduled Monitor`, `Chat Simple`), local trace recording (`traces.json`), self-learning `memory.json`, skill discovery (`discoverSkills`), and DSPy-style skill optimization (`optimizeSkills`).
4. **`Build-Your-Own-AI-Video-Editor.pdf`** — Interactive 8-Stage AI Video Editor Studio (`1. Bring in footage`, `2. Clean the voice`, `3. Transcribe`, `4. Cut`, `5. Find B-roll`, `6. Motion graphics & captions`, `7. Sound`, `8. Render & check`) with cut/filler analysis, 2-word caption chunking, Pexels B-roll search, `SKILL.md` export, and FFmpeg render pipeline generation.

---

## Implemented Project Files

### Core App & Theme
- [`lib/main.dart`](lib/main.dart) — Application entry point (`BossAiApp`).
- [`lib/theme/boss_theme.dart`](lib/theme/boss_theme.dart) — `#040812` sci-fi palette (`BossColors`: Amber `#FFB300`, Deep Blue `#29B6F6`, zero green).
- [`lib/l10n/localization.dart`](lib/l10n/localization.dart) — Bilingual (`EN + தமிழ்`), English, and Tamil UI strings, `AssistantLanguage`, `AnimationMode`, and `RobotState`.

### Models
- [`lib/models/ai_provider.dart`](lib/models/ai_provider.dart) — 7 AI providers: `openRouter` (`google/gemma-4-31b-it:free`), `gemini` (with 503/404 fallback list), `groq` (`llama-3.3-70b-versatile`), `openAi`, `anthropic`, `ollama`, `custom`.
- [`lib/models/chat_message.dart`](lib/models/chat_message.dart) — `ChatMessage` (with mode & citations) and `ReminderItem`.
- [`lib/models/openjarvis_mode.dart`](lib/models/openjarvis_mode.dart) — 5 OpenJarvis presets (`morning-digest-minimal`, `deep-research`, `code-assistant`, `scheduled-monitor`, `chat-simple`).
- [`lib/models/memory_skill_models.dart`](lib/models/memory_skill_models.dart) — `MemoryDocument`, `MemoryFact`, `ExecutionTrace`, `JarvisSkill`, and `ScheduledMonitorTask`.
- [`lib/models/video_editor_models.dart`](lib/models/video_editor_models.dart) — 8-stage `kVideoEditorStages`, `VideoProjectState`, `TranscriptCutAnalysis`, and `StockMediaMatch`.

### Services
- [`lib/services/ai_service.dart`](lib/services/ai_service.dart) — Multi-provider SSE streaming client, Gemini 503/404 auto-retry & model fallback, friendly 401/429/404/503 error messages, and `memory.json` + OpenJarvis mode + skill prompt injection.
- [`lib/services/secret_store.dart`](lib/services/secret_store.dart) — Encrypted key storage via `flutter_secure_storage` (`AndroidOptions(encryptedSharedPreferences: true)`).
- [`lib/services/memory_skill_service.dart`](lib/services/memory_skill_service.dart) — Persistent `memory.json`, `traces.json`, `skills.json`, and `monitors.json` management + automatic fact learning, `discoverSkills()`, and `optimizeSkills()`.
- [`lib/services/voice_service.dart`](lib/services/voice_service.dart) — Wake-word detection (`jarvis`, `kettvan`, `ஜார்விஸ்`), ElevenLabs REST TTS + `audioplayers` playback, and automatic `FlutterTts` fallback.
- [`lib/services/feature_parsers.dart`](lib/services/feature_parsers.dart) — Tamil/English/Tanglish/Hinglish reminder parser, LLM `REMIND|...` parser, citation URL extractor, and safe phone intents.
- [`lib/services/reminder_notification_service.dart`](lib/services/reminder_notification_service.dart) — Local Android notification scheduling (`flutter_local_notifications` + `timezone`).
- [`lib/services/video_editor_service.dart`](lib/services/video_editor_service.dart) — Transcript cut/filler analysis, caption chunking, B-roll keyword/Pexels search, `my-reel-editor/SKILL.md` generator, and FFmpeg pipeline generator.

### Widgets & Screens
- [`lib/widgets/kettvan_armor_robot.dart`](lib/widgets/kettvan_armor_robot.dart) — `JarvisCorePainter` (pulsing circular Amber/Deep Blue AI core) + `KettvanRobotPainter` (`CustomPainter` KETTVAN armored robot for Idle, Listening, Thinking, Speaking) + 3D sprite toggle.
- [`lib/widgets/glitter_overlay.dart`](lib/widgets/glitter_overlay.dart) — Amber & Deep Blue sci-fi particle overlay.
- [`lib/screens/startup_screen.dart`](lib/screens/startup_screen.dart) — Boot diagnostics screen.
- [`lib/screens/home_screen.dart`](lib/screens/home_screen.dart) — Responsive Jarvis Command Center (wide split-pane & mobile layout, Drawer, OpenJarvis modes, voice/camera/chat).
- [`lib/screens/video_editor_screen.dart`](lib/screens/video_editor_screen.dart) — Interactive 8-Stage AI Video Editor Studio.
- [`lib/screens/memory_skills_screen.dart`](lib/screens/memory_skills_screen.dart) — `memory.json` editor, Discovered/Optimized Skills, and Traces viewer.
- [`lib/screens/reminders_monitors_screen.dart`](lib/screens/reminders_monitors_screen.dart) — Reminders & Scheduled Monitors manager.
- [`lib/screens/settings_screen.dart`](lib/screens/settings_screen.dart) — Encrypted API keys, connection tester, ElevenLabs + wake-word voice config, and UI preferences.

### Android Configuration, Tests & CI/CD
- [`android/app/build.gradle`](android/app/build.gradle), [`android/build.gradle`](android/build.gradle), [`android/settings.gradle`](android/settings.gradle), [`android/gradle.properties`](android/gradle.properties), [`android/gradle/wrapper/gradle-wrapper.properties`](android/gradle/wrapper/gradle-wrapper.properties) — Gradle 8.9 / AGP 8.6.0 / Kotlin 2.0.21 / Java 17 / Core Library Desugaring (`com.kettvan.bossai.flutter`).
- [`android/app/src/main/AndroidManifest.xml`](android/app/src/main/AndroidManifest.xml) — `INTERNET`, `RECORD_AUDIO`, `CAMERA`, `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `WAKE_LOCK` permissions, `<queries>`, and `network_security_config.xml` for localhost Ollama.
- [`android/app/src/main/kotlin/com/kettvan/bossai/flutter/MainActivity.kt`](android/app/src/main/kotlin/com/kettvan/bossai/flutter/MainActivity.kt) — Android Embedding v2 `FlutterActivity`.
- [`test/feature_parsers_test.dart`](test/feature_parsers_test.dart), [`test/ai_service_test.dart`](test/ai_service_test.dart), [`test/memory_skill_video_test.dart`](test/memory_skill_video_test.dart), [`test/widget_test.dart`](test/widget_test.dart) — Comprehensive unit and widget tests.
- [`.gitignore`](.gitignore) & [`.github/workflows/flutter-apk.yml`](.github/workflows/flutter-apk.yml) — Automated GitHub Actions test & APK build workflow.

---

## Building the APK via GitHub Actions

Because Flutter SDK is not installed in the local Termux environment, APK compilation is automated in [`.github/workflows/flutter-apk.yml`](.github/workflows/flutter-apk.yml):

1. Push the contents of `boss-ai-flutter/` to a GitHub repository (`main` or `master` branch) — or if pushing the parent monorepo, copy `.github/workflows/flutter-apk.yml` to the repository root with `defaults.run.working-directory: boss-ai-flutter`.
2. GitHub Actions automatically runs:
   - `actions/setup-java@v4` (Temurin Java 17 + Gradle cache)
   - `subosito/flutter-action@v2` (`channel: stable`)
   - `flutter pub get`
   - `flutter analyze --no-fatal-infos`
   - `flutter test`
   - `flutter build apk --debug`
   - `flutter build apk --release`
3. Download **`boss-ai-flutter-apks`** (`app-debug.apk` and `app-release.apk`) from the **Actions → Workflow Run → Artifacts** panel.

### Local Build Commands (on a machine with Flutter SDK 3.27+)
```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
```
