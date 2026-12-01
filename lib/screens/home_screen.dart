import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';
import '../l10n/localization.dart';
import '../models/ai_provider.dart';
import '../models/chat_message.dart';
import '../models/memory_skill_models.dart';
import '../models/openjarvis_mode.dart';
import '../services/ai_service.dart';
import '../services/feature_parsers.dart';
import '../services/memory_skill_service.dart';
import '../services/reminder_notification_service.dart';
import '../services/secret_store.dart';
import '../services/voice_service.dart';
import '../theme/boss_theme.dart';
import '../widgets/antigem_surface.dart';
import '../widgets/glitter_overlay.dart';
import '../widgets/jarvis_voice_orb_hud.dart';
import 'memory_skills_screen.dart';
import 'reminders_monitors_screen.dart';
import 'settings_screen.dart';
import 'startup_screen.dart';
import 'video_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool showStartup;
  final MemorySkillService? memorySkillService;
  final VoiceService? voiceService;

  const HomeScreen({
    super.key,
    this.showStartup = true,
    this.memorySkillService,
    this.voiceService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _ai = AiService();
  final _store = SecretStore();
  late final VoiceService _voice = widget.voiceService ?? VoiceService();
  final _notifications = ReminderNotificationService();
  late final MemorySkillService _memoryService =
      widget.memorySkillService ?? MemorySkillService();
  final _speech = SpeechToText();
  final _picker = ImagePicker();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  late bool _showStartup = widget.showStartup;
  int _activeTab = 0; // 0: Chat, 1: OpenJarvis, 2: Video Studio, 3: Automation, 4: Settings
  bool _orbExpanded = false;

  bool _busy = false;
  bool _listening = false;
  bool _speaking = false;
  bool _autoSpeak = true;
  bool _wakeWordEnabled = true;
  bool _useElevenLabs = false;
  bool _geminiAutoFallback = true;
  bool _glitterEnabled = true;
  bool _useVectorRobot = true;
  bool _fullBodyInChat = false;
  bool _rawMode = false;

  AiProvider _provider = AiProvider.openRouter;
  late String _activeModel = AiProvider.openRouter.defaultModel;
  OpenJarvisMode _mode = OpenJarvisMode.chatSimple;
  AppUiLanguage _uiLang = AppUiLanguage.bilingual;
  AssistantLanguage _assistantLang = AssistantLanguage.auto;
  AnimationMode _animMode = AnimationMode.cinematic;
  String _speechLang = 'ta-IN';
  double _ttsSpeed = 1.0;
  double _ttsPitch = 1.0;

  List<ChatMessage> _messages = [];
  List<ReminderItem> _reminders = [];
  MemoryDocument _memory = MemoryDocument.empty();
  List<JarvisSkill> _skills = [];

  String _streamingText = '';
  Uint8List? _selectedImage;
  ParsedReminder? _pendingReminder;
  ParsedPhoneAction? _pendingPhoneAction;
  String? _hudOverrideStatus;

  @override
  void initState() {
    super.initState();
    try {
      _voice.configureHandlers(
        onStart: () {
          if (mounted) setState(() => _speaking = true);
        },
        onComplete: () {
          if (mounted) setState(() => _speaking = false);
        },
      );
    } catch (_) {}
    _loadPrefs();
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    _voice.stop();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final rawChat = prefs.getString('history');
    if (rawChat != null) {
      try {
        final decoded = jsonDecode(rawChat) as List;
        _messages = decoded
            .map((e) => ChatMessage.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    final rawRem = prefs.getString('reminders');
    if (rawRem != null) {
      try {
        final decoded = jsonDecode(rawRem) as List;
        _reminders = decoded
            .map((e) => ReminderItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    _autoSpeak = prefs.getBool('autoSpeak') ?? true;
    _wakeWordEnabled = prefs.getBool('wakeWordEnabled') ?? true;
    _useElevenLabs = prefs.getBool('useElevenLabs') ?? false;
    _geminiAutoFallback = prefs.getBool('geminiAutoFallback') ?? true;
    _glitterEnabled = prefs.getBool('glitterEnabled') ?? true;
    _useVectorRobot = prefs.getBool('useVectorRobot') ?? true;
    _speechLang = prefs.getString('speechLang') ?? 'ta-IN';
    _ttsSpeed = prefs.getDouble('ttsSpeed') ?? 1.0;
    _ttsPitch = prefs.getDouble('ttsPitch') ?? 1.0;

    try {
      final pName = await _store.read('provider');
      if (pName != null) {
        _provider = AiProvider.values.firstWhere(
          (e) => e.name == pName,
          orElse: () => AiProvider.openRouter,
        );
      }
      _activeModel = await _store.readProviderModel(_provider);
    } catch (_) {}

    _memory = await _memoryService.loadMemory();
    _skills = await _memoryService.loadSkills();
    if (mounted) {
      setState(() => _hudOverrideStatus = null);
    }
  }

  Future<void> _saveSettingsPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('autoSpeak', _autoSpeak);
    await prefs.setBool('wakeWordEnabled', _wakeWordEnabled);
    await prefs.setBool('useElevenLabs', _useElevenLabs);
    await prefs.setBool('geminiAutoFallback', _geminiAutoFallback);
    await prefs.setBool('glitterEnabled', _glitterEnabled);
    await prefs.setBool('useVectorRobot', _useVectorRobot);
    await prefs.setString('speechLang', _speechLang);
    await prefs.setDouble('ttsSpeed', _ttsSpeed);
    await prefs.setDouble('ttsPitch', _ttsPitch);
  }

  Future<void> _saveChat() async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = _messages.length > 120
        ? _messages.sublist(_messages.length - 120)
        : _messages;
    await prefs.setString(
      'history',
      jsonEncode(trimmed.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _saveReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'reminders',
      jsonEncode(_reminders.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> _startNewChat() async {
    await _voice.stop();
    setState(() {
      _messages = [];
      _streamingText = '';
      _selectedImage = null;
      _pendingReminder = null;
      _pendingPhoneAction = null;
      _hudOverrideStatus = 'New chat ready';
      _activeTab = 0;
    });
    await _saveChat();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Started a fresh Jarvis conversation.'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _switchProviderAndModel(AiProvider p, [String? model]) async {
    await _store.save('provider', p.name);
    final chosenModel =
        (model != null && model.trim().isNotEmpty)
            ? model.trim()
            : await _store.readProviderModel(p);
    if (model != null && model.trim().isNotEmpty) {
      await _store.save('model_${p.name}', chosenModel);
    }
    if (!mounted) return;
    setState(() {
      _provider = p;
      _activeModel = chosenModel;
      _hudOverrideStatus = null;
    });
  }

  Future<void> _addAndScheduleReminder(ReminderItem item) async {
    setState(() {
      _reminders = [item, ..._reminders];
    });
    await _saveReminders();
    try {
      await _notifications.requestPermission();
      await _notifications.scheduleReminder(item);
    } catch (_) {}
  }

  Future<void> _deleteReminder(int id) async {
    setState(() {
      _reminders = _reminders.where((r) => r.id != id).toList();
    });
    await _saveReminders();
    try {
      await _notifications.cancelReminder(id);
    } catch (_) {}
  }

  Future<void> _speak(
    String text, {
    double? speed,
    double? pitch,
    bool? overrideElevenLabs,
    String? overrideElKey,
    String? overrideElVoiceId,
  }) async {
    final elKey =
        overrideElKey ?? await _store.read('elevenlabs_api_key') ?? '';
    final elVoice =
        overrideElVoiceId ?? await _store.read('elevenlabs_voice_id') ?? '';
    await _voice.speak(
      text: text,
      speed: speed ?? _ttsSpeed,
      pitch: pitch ?? _ttsPitch,
      useElevenLabs: overrideElevenLabs ?? _useElevenLabs,
      elevenLabsApiKey: elKey,
      elevenLabsVoiceId: elVoice,
    );
  }

  Future<void> _toggleVoiceInput() async {
    if (_listening) {
      await _speech.stop();
      setState(() {
        _listening = false;
        _hudOverrideStatus = null;
      });
      return;
    }
    await _voice.stop();
    final available = await _speech.initialize();
    if (!available) {
      setState(() => _hudOverrideStatus = 'Speech mic unavailable');
      return;
    }
    setState(() {
      _listening = true;
      _hudOverrideStatus = _wakeWordEnabled
          ? 'Say Jarvis before command'
          : 'Listening for your voice';
    });
    await _speech.listen(
      localeId: _speechLang,
      onResult: (res) {
        final words = res.recognizedWords;
        setState(() => _input.text = words);
        if (res.finalResult) {
          setState(() => _listening = false);
          if (_wakeWordEnabled && !VoiceService.containsWakeWord(words)) {
            setState(() {
              _hudOverrideStatus = 'Say Jarvis wake-word first';
            });
            return;
          }
          final clean = _wakeWordEnabled
              ? VoiceService.stripWakeWord(words)
              : words.trim();
          if (clean.isNotEmpty) {
            _input.text = clean;
            _send(clean);
          }
        }
      },
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final xfile = await _picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 88,
    );
    if (xfile == null) return;
    final bytes = await xfile.readAsBytes();
    setState(() {
      _selectedImage = bytes;
      _hudOverrideStatus = 'Image attached and ready';
    });
  }

  Future<void> _executePhoneAction(ParsedPhoneAction action) async {
    Uri? uri;
    if (action is OpenSettingsAction) {
      uri = Uri.parse('app-settings:');
    } else if (action is OpenYouTubeAction) {
      uri = Uri.parse('https://www.youtube.com');
    } else if (action is OpenBrowserAction) {
      uri = Uri.parse('https://www.google.com');
    } else if (action is OpenMapsAction) {
      uri = Uri.parse('geo:0,0?q=');
    } else if (action is DialAction) {
      uri = Uri.parse('tel:${action.number}');
    } else if (action is SearchGoogleAction) {
      uri = Uri.parse(
        'https://www.google.com/search?q=${Uri.encodeComponent(action.query)}',
      );
    }

    var msg = 'Boss, ${action.describe()}';
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      msg = 'Boss, இந்த செயலியை திறக்க முடியவில்லை.';
    }
    setState(() {
      _messages.add(
        ChatMessage(
          role: 'assistant',
          content: msg,
          createdAt: DateTime.now(),
          modeId: _mode.name,
        ),
      );
      _pendingPhoneAction = null;
      _hudOverrideStatus = null;
    });
    await _saveChat();
    if (_autoSpeak) await _speak(msg);
  }

  Future<void> _send([String? overridePrompt]) async {
    final raw = (overridePrompt ?? _input.text).trim();
    if ((raw.isEmpty && _selectedImage == null) || _busy) return;
    if (_activeTab != 0) {
      setState(() => _activeTab = 0);
    }
    final prompt = raw.isEmpty ? 'இந்த படத்தைப் பார்த்து விளக்கவும்.' : raw;
    final img = _selectedImage;
    setState(() {
      _selectedImage = null;
      if (overridePrompt == null) _input.clear();
    });

    if (img == null) {
      final phoneAction = FeatureParsers.phoneAction(prompt);
      if (phoneAction != null) {
        setState(() {
          _messages.add(
            ChatMessage(
              role: 'user',
              content: prompt,
              createdAt: DateTime.now(),
              modeId: _mode.name,
            ),
          );
          if (phoneAction is InvalidDialAction) {
            _messages.add(
              ChatMessage(
                role: 'assistant',
                content: phoneAction.reason,
                createdAt: DateTime.now(),
                modeId: _mode.name,
              ),
            );
          } else {
            _pendingPhoneAction = phoneAction;
          }
          _hudOverrideStatus = null;
        });
        await _saveChat();
        _scrollToBottom();
        return;
      }

      final parsedRem = FeatureParsers.reminder(prompt);
      if (parsedRem != null) {
        setState(() {
          _messages.add(
            ChatMessage(
              role: 'user',
              content: prompt,
              createdAt: DateTime.now(),
              modeId: _mode.name,
            ),
          );
          _pendingReminder = parsedRem;
          _hudOverrideStatus = null;
        });
        await _saveChat();
        _scrollToBottom();
        return;
      }
    }

    final oldHistory = List<ChatMessage>.from(_messages);
    _memory = await _memoryService.learnFromMessage(prompt);
    final memoryCtx = _memoryService.buildPromptContext(_memory);

    setState(() {
      _messages.add(
        ChatMessage(
          role: 'user',
          content: img != null ? '📷 $prompt' : prompt,
          createdAt: DateTime.now(),
          hasImage: img != null,
          modeId: _mode.name,
        ),
      );
      _busy = true;
      _streamingText = '';
      _hudOverrideStatus = 'Thinking via ${_shortProviderName(_provider)}';
    });
    await _saveChat();
    _scrollToBottom();

    try {
      final key = await _store.readProviderKey(_provider);
      final model = await _store.readProviderModel(_provider);
      final base = await _store.readBaseUrl(_provider);

      final rawReply = await _ai.sendStream(
        provider: _provider,
        apiKey: key,
        model: model,
        history: oldHistory,
        prompt: prompt,
        assistantLanguage: _assistantLang,
        mode: _mode,
        memoryContext: memoryCtx,
        activeSkills: _skills,
        imageBytes: img,
        customBaseUrl: base,
        enableGeminiAutoFallback: _geminiAutoFallback,
        onStatus: (st) {
          if (mounted) {
            setState(() {
              _hudOverrideStatus = JarvisVoiceOrbHud.formatShortStatus(
                state: RobotState.thinking,
                providerShortName: _shortProviderName(_provider),
                customBanner: st,
              );
            });
          }
        },
        onPartial: (partial) {
          if (mounted) setState(() => _streamingText = partial);
        },
      );

      final parsedLlm = FeatureParsers.parseLlmReminders(rawReply);
      final reply =
          parsedLlm.cleanText.isEmpty ? rawReply : parsedLlm.cleanText;
      for (final r in parsedLlm.reminders) {
        await _addAndScheduleReminder(
          ReminderItem(
            id: r.at.millisecondsSinceEpoch ~/ 1000,
            title: r.title,
            at: r.at,
            source: 'ai',
          ),
        );
      }

      final citations = _mode == OpenJarvisMode.deepResearch
          ? FeatureParsers.extractCitations(reply)
          : const <String>[];

      await _memoryService.recordTrace(
        mode: _mode,
        prompt: prompt,
        response: reply,
        toolsUsed: [
          _provider.name,
          _mode.presetId,
          if (parsedLlm.reminders.isNotEmpty) 'reminder',
        ],
      );

      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            role: 'assistant',
            content: reply,
            createdAt: DateTime.now(),
            modeId: _mode.name,
            citations: citations,
          ),
        );
        _streamingText = '';
        _busy = false;
        _activeModel = model;
        _hudOverrideStatus = null;
      });
      await _saveChat();
      _scrollToBottom();
      if (_autoSpeak) await _speak(reply);
    } catch (e) {
      await _memoryService.recordTrace(
        mode: _mode,
        prompt: prompt,
        response: e.toString(),
        succeeded: false,
      );
      if (!mounted) return;
      setState(() {
        _messages.add(
          ChatMessage(
            role: 'assistant',
            content: '$e',
            createdAt: DateTime.now(),
            modeId: _mode.name,
          ),
        );
        _streamingText = '';
        _busy = false;
        _hudOverrideStatus = 'Check AI key settings';
      });
      await _saveChat();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  RobotState get _robotState {
    if (_listening) return RobotState.listening;
    if (_busy) return RobotState.thinking;
    if (_speaking) return RobotState.speaking;
    if (_pendingReminder != null || _pendingPhoneAction != null) {
      return RobotState.waitingApproval;
    }
    if (_hudOverrideStatus == 'Check AI key settings') return RobotState.error;
    return RobotState.idle;
  }

  static String _shortProviderName(AiProvider p) => switch (p) {
        AiProvider.openRouter => 'OpenRouter',
        AiProvider.gemini => 'Gemini',
        AiProvider.groq => 'Groq',
        AiProvider.openAi => 'OpenAI',
        AiProvider.anthropic => 'Claude',
        AiProvider.ollama => 'Ollama',
        AiProvider.custom => 'Custom AI',
      };

  static String _compactModelName(String model) {
    final trimmed = model.trim();
    if (trimmed.isEmpty) return 'default';
    final slashIdx = trimmed.lastIndexOf('/');
    final base = slashIdx >= 0 ? trimmed.substring(slashIdx + 1) : trimmed;
    return base.replaceAll(':free', '');
  }

  void _openSettingsScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          initialProvider: _provider,
          uiLanguage: _uiLang,
          assistantLanguage: _assistantLang,
          animationMode: _animMode,
          glitterEnabled: _glitterEnabled,
          useVectorRobot: _useVectorRobot,
          autoSpeak: _autoSpeak,
          wakeWordEnabled: _wakeWordEnabled,
          useElevenLabs: _useElevenLabs,
          geminiAutoFallback: _geminiAutoFallback,
          speechLang: _speechLang,
          ttsSpeed: _ttsSpeed,
          ttsPitch: _ttsPitch,
          onTestVoice: _handleTestVoice,
          onSaved: _handleSettingsSaved,
        ),
      ),
    );
  }

  void _handleTestVoice(
    double spd,
    double ptc,
    AssistantLanguage lang,
    bool useEl,
    String elKey,
    String elVoice,
  ) {
    _speak(
      'வணக்கம் Boss! I am Kettvan Jarvis, online and ready.',
      speed: spd,
      pitch: ptc,
      overrideElevenLabs: useEl,
      overrideElKey: elKey,
      overrideElVoiceId: elVoice,
    );
  }

  Future<void> _handleSettingsSaved({
    required AiProvider provider,
    required AppUiLanguage uiLanguage,
    required AssistantLanguage assistantLanguage,
    required AnimationMode animationMode,
    required bool glitterEnabled,
    required bool useVectorRobot,
    required bool autoSpeak,
    required bool wakeWordEnabled,
    required bool useElevenLabs,
    required bool geminiAutoFallback,
    required String speechLang,
    required double ttsSpeed,
    required double ttsPitch,
  }) async {
    final updatedModel = await _store.readProviderModel(provider);
    if (!mounted) return;
    setState(() {
      _provider = provider;
      _activeModel = updatedModel;
      _uiLang = uiLanguage;
      _assistantLang = assistantLanguage;
      _animMode = animationMode;
      _glitterEnabled = glitterEnabled;
      _useVectorRobot = useVectorRobot;
      _autoSpeak = autoSpeak;
      _wakeWordEnabled = wakeWordEnabled;
      _useElevenLabs = useElevenLabs;
      _geminiAutoFallback = geminiAutoFallback;
      _speechLang = speechLang;
      _ttsSpeed = ttsSpeed;
      _ttsPitch = ttsPitch;
      _hudOverrideStatus = null;
    });
    await _saveSettingsPrefs();
  }

  void _openProviderModelSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return AntiGemBottomSheetShell(
            title: 'AI Brain & Model',
            subtitle: 'Switch provider or pick a model preset',
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(ctx).height * 0.68,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: AiProvider.values.map((p) {
                      final active = _provider == p;
                      return AntiGemPill(
                        leading: AntiGemStatusDot(
                          color: active
                              ? BossColors.amberGlow
                              : BossColors.blueCore,
                        ),
                        label: _shortProviderName(p),
                        active: active,
                        accentColor: BossColors.amberGlow,
                        onTap: () async {
                          await _switchProviderAndModel(p);
                          setSheetState(() {});
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Suggested Models (${_provider.label})',
                    style: const TextStyle(
                      color: BossColors.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ..._provider.suggestedModels.map((m) {
                    final selected = _activeModel == m;
                    return AntiGemGlassCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      borderRadius: 14,
                      borderColor: selected
                          ? BossColors.amberGlow.withValues(alpha: 0.65)
                          : BossColors.borderCrisp,
                      onTap: () async {
                        await _switchProviderAndModel(_provider, m);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: selected
                                ? BossColors.amberGlow
                                : BossColors.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              m,
                              style: const TextStyle(
                                color: BossColors.textPrimary,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      setState(() => _activeTab = 4);
                    },
                    icon: const Icon(Icons.vpn_key_outlined, size: 17),
                    label: const Text('Configure API Keys & Custom Model'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openModeSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AntiGemBottomSheetShell(
        title: 'OpenJarvis Modes',
        subtitle: 'Select an agent preset or run its starter prompt',
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.65,
          ),
          child: ListView(
            shrinkWrap: true,
            children: OpenJarvisMode.values.map((m) {
              final selected = _mode == m;
              return AntiGemGlassCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                borderRadius: 16,
                borderColor: selected
                    ? BossColors.amberGlow.withValues(alpha: 0.65)
                    : BossColors.borderCrisp,
                onTap: () {
                  setState(() {
                    _mode = m;
                    _hudOverrideStatus = null;
                  });
                  Navigator.pop(ctx);
                },
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              AntiGemStatusDot(
                                color: selected
                                    ? BossColors.amberGlow
                                    : BossColors.blueCore,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                m.label,
                                style: const TextStyle(
                                  color: BossColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13.5,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            m.description,
                            style: const TextStyle(
                              color: BossColors.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Run Starter Prompt',
                      icon: const Icon(
                        Icons.play_circle_fill,
                        color: BossColors.amberGlow,
                      ),
                      onPressed: () {
                        setState(() {
                          _mode = m;
                          _hudOverrideStatus = null;
                        });
                        Navigator.pop(ctx);
                        _send(m.starterPrompt);
                      },
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  void _openAttachmentSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AntiGemBottomSheetShell(
        title: 'Attachments & Quick Actions',
        subtitle: 'Add media or insert a learned Jarvis skill',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: AntiGemGlassCard(
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.gallery);
                    },
                    child: const Column(
                      children: [
                        Icon(Icons.photo_library_outlined,
                            color: BossColors.blueCore, size: 24),
                        SizedBox(height: 6),
                        Text('Gallery', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AntiGemGlassCard(
                    onTap: () {
                      Navigator.pop(ctx);
                      _pickImage(ImageSource.camera);
                    },
                    child: const Column(
                      children: [
                        Icon(Icons.camera_alt_outlined,
                            color: BossColors.amberGlow, size: 24),
                        SizedBox(height: 6),
                        Text('Camera', style: TextStyle(fontSize: 12.5)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (_skills.isNotEmpty) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Insert Skill (${_skills.length})',
                  style: const TextStyle(
                    color: BossColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _skills
                      .take(6)
                      .map(
                        (sk) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: AntiGemPill(
                            leading: const Icon(
                              Icons.auto_awesome,
                              size: 13,
                              color: BossColors.amberGlow,
                            ),
                            label: sk.name,
                            onTap: () {
                              Navigator.pop(ctx);
                              _input.text =
                                  'Use skill "${sk.name}": ${sk.description}';
                            },
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_showStartup) {
      return StartupScreen(
        animationMode: _animMode,
        glitterEnabled: _glitterEnabled,
        useVectorRobot: _useVectorRobot,
        onInitVault: () async {
          await SharedPreferences.getInstance();
          return 'Encrypted vault ready (${_messages.length} msgs, ${_reminders.length} reminders)';
        },
        onCheckMemory: () async {
          final doc = await _memoryService.loadMemory();
          final sk = await _memoryService.loadSkills();
          return 'memory.json (${doc.facts.length} facts) • ${sk.length} skills';
        },
        onCheckProvider: () async {
          final k = await _store.readProviderKey(_provider);
          if (!_provider.requiresApiKey) {
            return '${_provider.label} ready (No API key needed)';
          }
          return k.isEmpty
              ? '${_provider.label} (Add API key in Settings)'
              : '${_provider.label} (Key configured)';
        },
        onFinished: () => setState(() => _showStartup = false),
      );
    }

    final s = BossStrings.forLang(_uiLang);
    final isWide = MediaQuery.sizeOf(context).width >= 780;

    return Scaffold(
      backgroundColor: BossColors.bgCanvas,
      drawer: _buildDrawer(s),
      body: Stack(
        children: [
          GlitterOverlay(
            enabled: _glitterEnabled,
            animationMode: _animMode,
            particleCount: 20,
            intensity: 0.36,
          ),
          Column(
            children: [
              _buildCompactTopBar(),
              Expanded(
                child: IndexedStack(
                  index: _activeTab,
                  children: [
                    isWide
                        ? Row(
                            children: [
                              SizedBox(
                                width: 330,
                                child: SingleChildScrollView(
                                  child: _buildVoiceOrbHud(isWide: true),
                                ),
                              ),
                              const VerticalDivider(
                                width: 1,
                                color: BossColors.borderSubtle,
                              ),
                              Expanded(child: _buildChatColumn(s)),
                            ],
                          )
                        : Column(
                            children: [
                              _buildVoiceOrbHud(isWide: false),
                              Expanded(child: _buildChatColumn(s)),
                            ],
                          ),
                    MemorySkillsScreen(
                      service: _memoryService,
                      embedded: true,
                      showOpenJarvisModes: true,
                      activeMode: _mode,
                      onSelectMode: (m) => setState(() {
                        _mode = m;
                        _hudOverrideStatus = null;
                      }),
                      onRunModeStarter: (m) {
                        setState(() {
                          _mode = m;
                          _activeTab = 0;
                        });
                        _send(m.starterPrompt);
                      },
                      onSwitchToChat: () => setState(() => _activeTab = 0),
                      onRunPromptInChat: (prompt) => _send(prompt),
                    ),
                    VideoEditorScreen(
                      memorySkillService: _memoryService,
                      embedded: true,
                      onSwitchToChat: () => setState(() => _activeTab = 0),
                      onAskAiInChat: (prompt) => _send(prompt),
                    ),
                    RemindersMonitorsScreen(
                      reminders: _reminders,
                      memorySkillService: _memoryService,
                      embedded: true,
                      onSwitchToChat: () => setState(() => _activeTab = 0),
                      onAddReminder: _addAndScheduleReminder,
                      onDeleteReminder: _deleteReminder,
                      onQuickAutomationCommand: (cmd) => _send(cmd),
                      onRunMonitorInChat: (prompt) {
                        setState(() => _mode = OpenJarvisMode.scheduledMonitor);
                        _send(prompt);
                      },
                    ),
                    SettingsScreen(
                      initialProvider: _provider,
                      uiLanguage: _uiLang,
                      assistantLanguage: _assistantLang,
                      animationMode: _animMode,
                      glitterEnabled: _glitterEnabled,
                      useVectorRobot: _useVectorRobot,
                      autoSpeak: _autoSpeak,
                      wakeWordEnabled: _wakeWordEnabled,
                      useElevenLabs: _useElevenLabs,
                      geminiAutoFallback: _geminiAutoFallback,
                      speechLang: _speechLang,
                      ttsSpeed: _ttsSpeed,
                      ttsPitch: _ttsPitch,
                      embedded: true,
                      onSavedDone: () => setState(() => _activeTab = 0),
                      onTestVoice: _handleTestVoice,
                      onSaved: _handleSettingsSaved,
                    ),
                  ],
                ),
              ),
              _buildBottomQuickSwitchRail(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCompactTopBar() {
    final providerText =
        '${_shortProviderName(_provider)} • ${_compactModelName(_activeModel)}';
    return Container(
      decoration: BoxDecoration(
        color: BossColors.bgCanvas.withValues(alpha: 0.94),
        border: const Border(
          bottom: BorderSide(color: BossColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Builder(
                  builder: (ctx) => IconButton(
                    tooltip: 'Open Menu',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.menu_rounded,
                      color: BossColors.textPrimary,
                      size: 22,
                    ),
                    onPressed: () => Scaffold.of(ctx).openDrawer(),
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Image.asset(
                    'assets/images/kettvan_logo.png',
                    width: 24,
                    height: 24,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        AntiGemPill(
                          key: const ValueKey('top_provider_pill'),
                          leading: const AntiGemStatusDot(
                            color: BossColors.blueCore,
                            size: 6.5,
                          ),
                          label: providerText,
                          trailing: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 15,
                            color: BossColors.textMuted,
                          ),
                          maxWidth: 185,
                          onTap: _openProviderModelSheet,
                        ),
                        const SizedBox(width: 6),
                        AntiGemPill(
                          key: const ValueKey('top_mode_pill'),
                          leading: const Icon(
                            Icons.auto_awesome,
                            size: 13,
                            color: BossColors.amberGlow,
                          ),
                          label: _mode.shortTag,
                          active: _mode != OpenJarvisMode.chatSimple,
                          accentColor: BossColors.amberGlow,
                          trailing: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 15,
                            color: BossColors.textMuted,
                          ),
                          maxWidth: 130,
                          onTap: _openModeSheet,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                AntiGemPill(
                  key: const ValueKey('top_new_chat_btn'),
                  leading: const Icon(
                    Icons.edit_square,
                    size: 14,
                    color: BossColors.amberGlow,
                  ),
                  label: 'New',
                  accentColor: BossColors.amberGlow,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  maxWidth: 80,
                  onTap: _startNewChat,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceOrbHud({required bool isWide}) {
    final shortStatus = JarvisVoiceOrbHud.formatShortStatus(
      state: _robotState,
      providerShortName: _shortProviderName(_provider),
      wakeWordEnabled: _wakeWordEnabled,
      hasImage: _selectedImage != null,
      customBanner: _hudOverrideStatus,
    );
    final subtitle =
        '${_shortProviderName(_provider)} • ${_mode.label} • ${_wakeWordEnabled ? 'Wake ON' : 'Mic Direct'}';

    return JarvisVoiceOrbHud(
      robotState: _robotState,
      statusText: shortStatus,
      subtitleText: subtitle,
      animationMode: _animMode,
      glitterEnabled: _glitterEnabled,
      useVectorRobot: _useVectorRobot,
      fullBody: _fullBodyInChat,
      rawMode: _rawMode,
      wakeWordEnabled: _wakeWordEnabled,
      autoSpeak: _autoSpeak,
      busy: _busy,
      activeMode: _mode,
      expanded: _orbExpanded,
      isWide: isWide,
      onToggleExpanded: () => setState(() => _orbExpanded = !_orbExpanded),
      onOrbTap: _toggleVoiceInput,
      onToggleWakeWord: () {
        setState(() => _wakeWordEnabled = !_wakeWordEnabled);
        _saveSettingsPrefs();
      },
      onToggleAutoSpeak: () {
        setState(() => _autoSpeak = !_autoSpeak);
        _saveSettingsPrefs();
      },
      onToggleFullBody: () =>
          setState(() => _fullBodyInChat = !_fullBodyInChat),
      onToggleRawMode: () => setState(() => _rawMode = !_rawMode),
      onSelectMode: (m) => setState(() {
        _mode = m;
        _hudOverrideStatus = null;
      }),
      onRunModeStarter: () => _send(_mode.starterPrompt),
    );
  }

  Widget _buildBottomQuickSwitchRail() {
    const items = [
      (0, 'Chat', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
      (1, 'OpenJarvis', Icons.auto_awesome_outlined, Icons.auto_awesome_rounded),
      (2, 'Video Studio', Icons.movie_creation_outlined, Icons.movie_creation_rounded),
      (3, 'Automation', Icons.bolt_outlined, Icons.bolt_rounded),
      (4, 'Settings', Icons.settings_outlined, Icons.settings_rounded),
    ];

    return Container(
      decoration: BoxDecoration(
        color: BossColors.bgCanvas.withValues(alpha: 0.96),
        border: const Border(
          top: BorderSide(color: BossColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 60,
          child: Row(
            children: items.map((item) {
              final active = _activeTab == item.$1;
              return Expanded(
                child: InkWell(
                  key: ValueKey('rail_tab_${item.$1}'),
                  onTap: () => setState(() => _activeTab = item.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 5,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? BossColors.amberGlow.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: active
                              ? BossColors.amberGlow.withValues(alpha: 0.45)
                              : Colors.transparent,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            active ? item.$4 : item.$3,
                            size: 19,
                            color: active
                                ? BossColors.amberGlow
                                : BossColors.textMuted,
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              item.$2,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: active
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                                color: active
                                    ? BossColors.textPrimary
                                    : BossColors.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildDrawer(BossStrings s) {
    return Drawer(
      backgroundColor: BossColors.bgCanvas,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          children: [
            AntiGemGlassCard(
              borderRadius: 18,
              borderColor: BossColors.amberGlow.withValues(alpha: 0.35),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/images/kettvan_logo.png',
                      width: 40,
                      height: 40,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'KETTVAN JARVIS',
                          style: TextStyle(
                            color: BossColors.amberGlow,
                            fontWeight: FontWeight.bold,
                            fontSize: 14.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_provider.label} • ${_mode.presetId}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: BossColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _drawerNavTile(
              icon: Icons.hub,
              color: BossColors.blueCore,
              title: s.navChat,
              selected: _activeTab == 0,
              onTap: () {
                Navigator.pop(context);
                setState(() => _activeTab = 0);
              },
            ),
            _drawerNavTile(
              icon: Icons.psychology,
              color: BossColors.blueCore,
              title: s.navMemorySkills,
              subtitle:
                  '${_memory.facts.length} facts • ${_skills.length} skills',
              selected: _activeTab == 1,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MemorySkillsScreen(
                      service: _memoryService,
                      onRunPromptInChat: (prompt) => _send(prompt),
                    ),
                  ),
                ).then((_) => _loadPrefs());
              },
            ),
            _drawerNavTile(
              icon: Icons.movie_creation,
              color: BossColors.amberGlow,
              title: s.navVideoStudio,
              subtitle: '8-Stage Pipeline (PDF 4)',
              selected: _activeTab == 2,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VideoEditorScreen(
                      memorySkillService: _memoryService,
                      onAskAiInChat: (prompt) => _send(prompt),
                    ),
                  ),
                );
              },
            ),
            _drawerNavTile(
              icon: Icons.alarm,
              color: BossColors.amberGlow,
              title: s.navReminders,
              subtitle: '${_reminders.length} reminders',
              selected: _activeTab == 3,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RemindersMonitorsScreen(
                      reminders: _reminders,
                      memorySkillService: _memoryService,
                      onAddReminder: _addAndScheduleReminder,
                      onDeleteReminder: _deleteReminder,
                      onRunMonitorInChat: (prompt) {
                        setState(() => _mode = OpenJarvisMode.scheduledMonitor);
                        _send(prompt);
                      },
                    ),
                  ),
                );
              },
            ),
            _drawerNavTile(
              icon: Icons.settings,
              color: BossColors.blueBright,
              title: s.navSettings,
              selected: _activeTab == 4,
              onTap: () {
                Navigator.pop(context);
                _openSettingsScreen();
              },
            ),
            const Divider(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'UI Language',
                    style: TextStyle(
                      color: BossColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: AppUiLanguage.values
                        .map(
                          (l) => AntiGemPill(
                            label: l.label,
                            active: _uiLang == l,
                            accentColor: BossColors.amberGlow,
                            onTap: () => setState(() => _uiLang = l),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('Raw Monospace Output', style: TextStyle(fontSize: 13)),
              value: _rawMode,
              onChanged: (v) => setState(() => _rawMode = v),
            ),
            SwitchListTile(
              title: const Text('Vector Armor Core', style: TextStyle(fontSize: 13)),
              value: _useVectorRobot,
              onChanged: (v) {
                setState(() => _useVectorRobot = v);
                _saveSettingsPrefs();
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _startNewChat();
              },
              icon: const Icon(Icons.edit_square, color: BossColors.amberGlow, size: 17),
              label: const Text('New Chat Session'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerNavTile({
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final radius = BorderRadius.circular(14);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: selected
            ? BossColors.surfaceGlass
            : Colors.transparent,
        borderRadius: radius,
        border: Border.all(
          color: selected ? BossColors.borderCrisp : Colors.transparent,
          width: 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          leading: Icon(icon, color: color, size: 21),
          title: Text(
            title,
            style: const TextStyle(
              color: BossColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle,
                  style: const TextStyle(
                    color: BossColors.textMuted,
                    fontSize: 11,
                  ),
                ),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildChatColumn(BossStrings s) {
    return Column(
      children: [
        if (_pendingReminder != null)
          AntiGemGlassCard(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            borderColor: BossColors.amberGlow.withValues(alpha: 0.55),
            glowColor: BossColors.amberGlow,
            child: Row(
              children: [
                const Icon(Icons.alarm, color: BossColors.amberGlow),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Confirm Reminder: ${_pendingReminder!.title}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${_pendingReminder!.at.toLocal()}',
                        style: const TextStyle(
                          color: BossColors.textMuted,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _pendingReminder = null),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: BossColors.amberGlow,
                    foregroundColor: BossColors.bgDark,
                  ),
                  onPressed: () async {
                    final r = _pendingReminder!;
                    setState(() => _pendingReminder = null);
                    await _addAndScheduleReminder(
                      ReminderItem(
                        id: r.at.millisecondsSinceEpoch ~/ 1000,
                        title: r.title,
                        at: r.at,
                      ),
                    );
                  },
                  child: const Text('Confirm'),
                ),
              ],
            ),
          ),
        if (_pendingPhoneAction != null)
          AntiGemGlassCard(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            borderColor: BossColors.blueCore.withValues(alpha: 0.55),
            glowColor: BossColors.blueCore,
            child: Row(
              children: [
                const Icon(Icons.phone_android, color: BossColors.blueCore),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _pendingPhoneAction!.describe(),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _pendingPhoneAction = null),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => _executePhoneAction(_pendingPhoneAction!),
                  child: const Text('Open'),
                ),
              ],
            ),
          ),
        Expanded(
          child: _messages.isEmpty && _streamingText.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(18),
                    child: AntiGemGlassCard(
                      borderRadius: 22,
                      padding: const EdgeInsets.all(20),
                      borderColor: BossColors.borderCrisp,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              'assets/images/kettvan_logo.png',
                              width: 48,
                              height: 48,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            s.readyHeadline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: BossColors.amberGlow,
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.9,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            s.readySubtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: BossColors.textMuted,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              AntiGemPill(
                                leading: const Icon(
                                  Icons.wb_sunny,
                                  size: 14,
                                  color: BossColors.amberGlow,
                                ),
                                label: 'Morning Briefing',
                                onTap: () {
                                  setState(() =>
                                      _mode = OpenJarvisMode.morningBriefing);
                                  _send(OpenJarvisMode
                                      .morningBriefing.starterPrompt);
                                },
                              ),
                              AntiGemPill(
                                leading: const Icon(
                                  Icons.travel_explore,
                                  size: 14,
                                  color: BossColors.blueCore,
                                ),
                                label: 'Deep Research',
                                onTap: () {
                                  setState(
                                      () => _mode = OpenJarvisMode.deepResearch);
                                  _send(OpenJarvisMode
                                      .deepResearch.starterPrompt);
                                },
                              ),
                              AntiGemPill(
                                leading: const Icon(
                                  Icons.movie_edit,
                                  size: 14,
                                  color: BossColors.amberGlow,
                                ),
                                label: '8-Stage Video Studio',
                                onTap: () => setState(() => _activeTab = 2),
                              ),
                              AntiGemPill(
                                leading: const Icon(
                                  Icons.psychology,
                                  size: 14,
                                  color: BossColors.blueBright,
                                ),
                                label: 'Memory & Skills',
                                onTap: () => setState(() => _activeTab = 1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
                  itemCount: _messages.length + (_busy ? 1 : 0),
                  itemBuilder: (_, idx) {
                    if (_busy && idx == _messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: AntiGemGlassCard(
                          margin: const EdgeInsets.only(bottom: 12, right: 32),
                          padding: const EdgeInsets.all(14),
                          borderRadius: 18,
                          borderColor:
                              BossColors.amberGlow.withValues(alpha: 0.55),
                          glowColor: BossColors.amberGlow,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AntiGemStatusDot(
                                      color: BossColors.amberGlow, size: 6.5),
                                  SizedBox(width: 6),
                                  Text(
                                    'KETTVAN • STREAMING',
                                    style: TextStyle(
                                      color: BossColors.amberBright,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.7,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _streamingText.isEmpty
                                    ? s.thinkingLabel
                                    : _streamingText,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.48,
                                  color: BossColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }
                    final m = _messages[idx];
                    final isUser = m.role == 'user';
                    return Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: EdgeInsets.only(
                          bottom: 12,
                          left: isUser ? 36 : 0,
                          right: isUser ? 0 : 28,
                        ),
                        constraints: const BoxConstraints(maxWidth: 480),
                        child: AntiGemGlassCard(
                          padding: const EdgeInsets.all(14),
                          borderRadius: 18,
                          surfaceColor: isUser
                              ? const Color(0xFF13223D).withValues(alpha: 0.92)
                              : BossColors.surfaceGlass.withValues(alpha: 0.92),
                          borderColor: isUser
                              ? BossColors.blueCore.withValues(alpha: 0.45)
                              : BossColors.borderCrisp,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AntiGemStatusDot(
                                        color: isUser
                                            ? BossColors.blueCore
                                            : BossColors.amberGlow,
                                        size: 6,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        isUser
                                            ? 'BOSS'
                                            : 'KETTVAN • ${m.modeId.toUpperCase()}',
                                        style: TextStyle(
                                          color: isUser
                                              ? BossColors.blueBright
                                              : BossColors.amberBright,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 0.6,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (!isUser)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: () => _speak(m.content),
                                          child: const Padding(
                                            padding: EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.volume_up_rounded,
                                              size: 16,
                                              color: BossColors.amberGlow,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        InkWell(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          onTap: () {
                                            Clipboard.setData(
                                              ClipboardData(text: m.content),
                                            );
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              const SnackBar(
                                                content: Text('Copied reply'),
                                                duration: Duration(seconds: 1),
                                              ),
                                            );
                                          },
                                          child: const Padding(
                                            padding: EdgeInsets.all(4),
                                            child: Icon(
                                              Icons.copy_rounded,
                                              size: 15,
                                              color: BossColors.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SelectableText(
                                m.content,
                                style: TextStyle(
                                  fontFamily: _rawMode ? 'monospace' : null,
                                  fontSize: 14,
                                  height: 1.48,
                                  color: BossColors.textPrimary,
                                ),
                              ),
                              if (m.citations.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: m.citations
                                      .map(
                                        (url) => AntiGemPill(
                                          leading: const Icon(
                                            Icons.link,
                                            size: 12,
                                            color: BossColors.blueBright,
                                          ),
                                          label: url,
                                          maxWidth: 240,
                                          onTap: () async {
                                            final u = Uri.tryParse(url);
                                            if (u != null &&
                                                await canLaunchUrl(u)) {
                                              await launchUrl(
                                                u,
                                                mode: LaunchMode
                                                    .externalApplication,
                                              );
                                            }
                                          },
                                        ),
                                      )
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        _buildFloatingComposerDock(s),
      ],
    );
  }

  Widget _buildFloatingComposerDock(BossStrings s) {
    return AntiGemGlassCard(
      blur: true,
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      borderRadius: 24,
      surfaceColor: BossColors.surfaceGlass.withValues(alpha: 0.94),
      borderColor: _listening
          ? BossColors.amberGlow.withValues(alpha: 0.70)
          : BossColors.borderCrisp,
      glowColor: _listening ? BossColors.amberGlow : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_selectedImage != null)
            Container(
              margin: const EdgeInsets.fromLTRB(4, 0, 4, 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: BossColors.surfaceElevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BossColors.borderCrisp, width: 1),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.memory(
                      _selectedImage!,
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Image attached (${(_selectedImage!.length / 1024).round()} KB)',
                      style: const TextStyle(
                        color: BossColors.blueBright,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: BossColors.textMuted,
                    ),
                    onPressed: () => setState(() {
                      _selectedImage = null;
                      _hudOverrideStatus = null;
                    }),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                tooltip: 'Attach Photo / Skill',
                visualDensity: VisualDensity.compact,
                icon: const Icon(
                  Icons.add_circle_outline_rounded,
                  color: BossColors.blueCore,
                  size: 22,
                ),
                onPressed: _openAttachmentSheet,
              ),
              IconButton(
                tooltip: 'Voice Input',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _listening ? Icons.mic : Icons.mic_none_rounded,
                  color: _listening ? BossColors.amberGlow : BossColors.blueCore,
                  size: 22,
                ),
                onPressed: _toggleVoiceInput,
              ),
              Expanded(
                child: TextField(
                  controller: _input,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _busy ? null : _send(),
                  style: const TextStyle(
                    fontSize: 14,
                    color: BossColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: s.inputPlaceholder,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 10,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              SizedBox(
                width: 40,
                height: 40,
                child: IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: BossColors.amberGlow,
                    foregroundColor: BossColors.bgDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: BossColors.bgDark,
                          ),
                        )
                      : const Icon(Icons.arrow_upward_rounded, size: 20),
                  onPressed: _busy ? null : () => _send(),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
