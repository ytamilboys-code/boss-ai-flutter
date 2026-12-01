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
import '../widgets/glitter_overlay.dart';
import '../widgets/kettvan_armor_robot.dart';
import 'memory_skills_screen.dart';
import 'reminders_monitors_screen.dart';
import 'settings_screen.dart';
import 'startup_screen.dart';
import 'video_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool showStartup;
  final MemorySkillService? memorySkillService;

  const HomeScreen({
    super.key,
    this.showStartup = true,
    this.memorySkillService,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _ai = AiService();
  final _store = SecretStore();
  final _voice = VoiceService();
  final _notifications = ReminderNotificationService();
  late final MemorySkillService _memoryService =
      widget.memorySkillService ?? MemorySkillService();
  final _speech = SpeechToText();
  final _picker = ImagePicker();
  final _input = TextEditingController();
  final _scroll = ScrollController();

  late bool _showStartup = widget.showStartup;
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
  String _statusBanner = 'JARVIS CORE • READY';

  @override
  void initState() {
    super.initState();
    _voice.configureHandlers(
      onStart: () {
        if (mounted) setState(() => _speaking = true);
      },
      onComplete: () {
        if (mounted) setState(() => _speaking = false);
      },
    );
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

    final pName = await _store.read('provider');
    if (pName != null) {
      _provider = AiProvider.values.firstWhere(
        (e) => e.name == pName,
        orElse: () => AiProvider.openRouter,
      );
    }

    _memory = await _memoryService.loadMemory();
    _skills = await _memoryService.loadSkills();
    if (mounted) {
      setState(() => _statusBanner = '${_provider.label} • ${_mode.shortTag}');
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
        _statusBanner = '${_provider.label} • READY';
      });
      return;
    }
    await _voice.stop();
    final available = await _speech.initialize();
    if (!available) {
      setState(() => _statusBanner = 'SPEECH RECOGNITION UNAVAILABLE');
      return;
    }
    setState(() {
      _listening = true;
      _statusBanner = _wakeWordEnabled
          ? 'LISTENING (SAY "JARVIS ...")'
          : 'LISTENING...';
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
              _statusBanner = 'WAKE-WORD NEEDED ("Jarvis ...")';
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
      _statusBanner = 'IMAGE READY (${(bytes.length / 1024).round()} KB)';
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
    });
    await _saveChat();
    if (_autoSpeak) await _speak(msg);
  }

  Future<void> _send([String? overridePrompt]) async {
    final raw = (overridePrompt ?? _input.text).trim();
    if ((raw.isEmpty && _selectedImage == null) || _busy) return;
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
        });
        await _saveChat();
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
        });
        await _saveChat();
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
      _statusBanner = '${_provider.label} • THINKING...';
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
          if (mounted) setState(() => _statusBanner = st);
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
        _statusBanner = '${_provider.label} • ${_mode.shortTag}';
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
        _statusBanner = 'ERROR • CHECK SETTINGS';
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
    if (_statusBanner.startsWith('ERROR')) return RobotState.error;
    return RobotState.idle;
  }

  void _openSettings() {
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
          onTestVoice: (spd, ptc, lang, useEl, elKey, elVoice) {
            _speak(
              'வணக்கம் Boss! I am Kettvan Jarvis, online and ready.',
              speed: spd,
              pitch: ptc,
              overrideElevenLabs: useEl,
              overrideElKey: elKey,
              overrideElVoiceId: elVoice,
            );
          },
          onSaved: ({
            required provider,
            required uiLanguage,
            required assistantLanguage,
            required animationMode,
            required glitterEnabled,
            required useVectorRobot,
            required autoSpeak,
            required wakeWordEnabled,
            required useElevenLabs,
            required geminiAutoFallback,
            required speechLang,
            required ttsSpeed,
            required ttsPitch,
          }) async {
            setState(() {
              _provider = provider;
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
              _statusBanner = '${_provider.label} • ${_mode.shortTag}';
            });
            await _saveSettingsPrefs();
          },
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
      drawer: _buildDrawer(s),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'BOSS AI • KETTVAN',
              style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.bold),
            ),
            Text(
              _statusBanner,
              style: const TextStyle(fontSize: 10.5, color: BossColors.amberGlow),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _wakeWordEnabled ? 'Wake-word "Jarvis" ON' : 'Wake-word OFF',
            icon: Icon(
              _wakeWordEnabled ? Icons.record_voice_over : Icons.voice_over_off,
              color: _wakeWordEnabled ? BossColors.blueCore : BossColors.textMuted,
            ),
            onPressed: () {
              setState(() => _wakeWordEnabled = !_wakeWordEnabled);
              _saveSettingsPrefs();
            },
          ),
          IconButton(
            tooltip: _autoSpeak ? 'Voice Reply ON' : 'Voice Reply Muted',
            icon: Icon(
              _autoSpeak ? Icons.volume_up : Icons.volume_off,
              color: _autoSpeak ? BossColors.amberGlow : BossColors.textMuted,
            ),
            onPressed: () {
              setState(() => _autoSpeak = !_autoSpeak);
              _saveSettingsPrefs();
            },
          ),
          IconButton(
            tooltip: s.navSettings,
            icon: const Icon(Icons.settings, color: BossColors.blueBright),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: Stack(
        children: [
          GlitterOverlay(
            enabled: _glitterEnabled,
            animationMode: _animMode,
            particleCount: 24,
            intensity: 0.45,
          ),
          isWide
              ? Row(
                  children: [
                    SizedBox(
                      width: 340,
                      child: _buildCorePanel(isWide: true),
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
                    _buildCorePanel(isWide: false),
                    Expanded(child: _buildChatColumn(s)),
                  ],
                ),
        ],
      ),
    );
  }

  Widget _buildDrawer(BossStrings s) {
    return Drawer(
      backgroundColor: BossColors.bgDrawer,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            ListTile(
              leading: Image.asset('assets/images/kettvan_logo.png', width: 38),
              title: const Text(
                'KETTVAN JARVIS',
                style: TextStyle(
                  color: BossColors.amberGlow,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${_provider.label} • ${_mode.presetId}',
                style: const TextStyle(fontSize: 11, color: BossColors.textMuted),
              ),
            ),
            const Divider(color: BossColors.borderSubtle),
            ListTile(
              leading: const Icon(Icons.hub, color: BossColors.blueCore),
              title: Text(s.navChat),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.movie_creation, color: BossColors.amberGlow),
              title: Text(s.navVideoStudio),
              subtitle: const Text('8-Stage Pipeline (PDF 4)', style: TextStyle(fontSize: 11)),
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
            ListTile(
              leading: const Icon(Icons.psychology, color: BossColors.blueCore),
              title: Text(s.navMemorySkills),
              subtitle: Text(
                '${_memory.facts.length} facts • ${_skills.length} skills',
                style: const TextStyle(fontSize: 11),
              ),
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
            ListTile(
              leading: const Icon(Icons.alarm, color: BossColors.amberGlow),
              title: Text(s.navReminders),
              subtitle: Text(
                '${_reminders.length} reminders',
                style: const TextStyle(fontSize: 11),
              ),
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
            ListTile(
              leading: const Icon(Icons.settings, color: BossColors.blueBright),
              title: Text(s.navSettings),
              onTap: () {
                Navigator.pop(context);
                _openSettings();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCorePanel({required bool isWide}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: isWide ? 18 : 6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () =>
                    setState(() => _fullBodyInChat = !_fullBodyInChat),
                child: Text(
                  _useVectorRobot
                      ? (_fullBodyInChat ? 'Compact' : 'Expand')
                      : (_fullBodyInChat ? 'Torso' : 'Full Body'),
                  style: const TextStyle(fontSize: 11, color: BossColors.blueBright),
                ),
              ),
              KettvanArmorRobot(
                state: _robotState,
                animationMode: _animMode,
                glitterEnabled: _glitterEnabled,
                useVectorRobot: _useVectorRobot,
                fullBody: _fullBodyInChat,
                size: isWide ? 220 : (_fullBodyInChat ? 176 : 132),
                onTap: _toggleVoiceInput,
              ),
              TextButton(
                onPressed: () => setState(() => _rawMode = !_rawMode),
                child: Text(
                  _rawMode ? 'Raw' : 'Clean',
                  style: const TextStyle(fontSize: 11, color: BossColors.amberBright),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: OpenJarvisMode.values.map((m) {
                final selected = _mode == m;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: ChoiceChip(
                    label: Text(
                      m.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            selected ? FontWeight.bold : FontWeight.normal,
                        color: selected
                            ? BossColors.amberBright
                            : BossColors.textMuted,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) => setState(() {
                      _mode = m;
                      _statusBanner = '${_provider.label} • ${m.shortTag}';
                    }),
                  ),
                );
              }).toList(),
            ),
          ),
          if (isWide) ...[
            const SizedBox(height: 12),
            Text(
              _mode.description,
              textAlign: TextAlign.center,
              style: const TextStyle(color: BossColors.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _send(_mode.starterPrompt),
              icon: const Icon(Icons.play_arrow, color: BossColors.amberGlow),
              label: Text('Run ${_mode.label}'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildChatColumn(BossStrings s) {
    return Column(
      children: [
        if (_pendingReminder != null)
          Card(
            color: BossColors.cardElevated,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.alarm, color: BossColors.amberGlow),
              title: Text('Confirm Reminder: ${_pendingReminder!.title}'),
              subtitle: Text('${_pendingReminder!.at.toLocal()}'),
              trailing: Wrap(
                spacing: 6,
                children: [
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
          ),
        if (_pendingPhoneAction != null)
          Card(
            color: BossColors.cardElevated,
            margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: ListTile(
              leading: const Icon(Icons.phone_android, color: BossColors.blueCore),
              title: Text(_pendingPhoneAction!.describe()),
              trailing: Wrap(
                spacing: 6,
                children: [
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
          ),
        Expanded(
          child: _messages.isEmpty && _streamingText.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          s.readyHeadline,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: BossColors.amberGlow,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.readySubtitle,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: BossColors.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.wb_sunny, size: 16, color: BossColors.amberGlow),
                              label: const Text('Morning Briefing'),
                              onPressed: () {
                                setState(() => _mode = OpenJarvisMode.morningBriefing);
                                _send(OpenJarvisMode.morningBriefing.starterPrompt);
                              },
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.travel_explore, size: 16, color: BossColors.blueCore),
                              label: const Text('Deep Research'),
                              onPressed: () {
                                setState(() => _mode = OpenJarvisMode.deepResearch);
                                _send(OpenJarvisMode.deepResearch.starterPrompt);
                              },
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.movie_edit, size: 16, color: BossColors.amberGlow),
                              label: const Text('8-Stage Video Studio'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => VideoEditorScreen(
                                      memorySkillService: _memoryService,
                                      onAskAiInChat: (p) => _send(p),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(12),
                  itemCount: _messages.length + (_busy ? 1 : 0),
                  itemBuilder: (_, idx) {
                    if (_busy && idx == _messages.length) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BossColors.cardDark,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: BossColors.amberGlow.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Text(
                            _streamingText.isEmpty
                                ? s.thinkingLabel
                                : _streamingText,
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
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: const EdgeInsets.all(12),
                        constraints: const BoxConstraints(maxWidth: 420),
                        decoration: BoxDecoration(
                          color: isUser
                              ? BossColors.blueDeep.withValues(alpha: 0.35)
                              : BossColors.cardDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isUser
                                ? BossColors.blueCore.withValues(alpha: 0.45)
                                : BossColors.borderSubtle,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SelectableText(
                              m.content,
                              style: TextStyle(
                                fontFamily: _rawMode ? 'monospace' : null,
                                fontSize: 13.5,
                              ),
                            ),
                            if (m.citations.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: m.citations
                                    .map(
                                      (url) => ActionChip(
                                        label: Text(
                                          url,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: BossColors.blueBright,
                                          ),
                                        ),
                                        onPressed: () async {
                                          final u = Uri.tryParse(url);
                                          if (u != null && await canLaunchUrl(u)) {
                                            await launchUrl(
                                              u,
                                              mode: LaunchMode.externalApplication,
                                            );
                                          }
                                        },
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            if (!isUser)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    iconSize: 16,
                                    icon: const Icon(
                                      Icons.volume_up,
                                      color: BossColors.amberGlow,
                                    ),
                                    onPressed: () => _speak(m.content),
                                  ),
                                  IconButton(
                                    iconSize: 16,
                                    icon: const Icon(
                                      Icons.copy,
                                      color: BossColors.textMuted,
                                    ),
                                    onPressed: () => Clipboard.setData(
                                      ClipboardData(text: m.content),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.photo, color: BossColors.blueCore),
                  onPressed: () => _pickImage(ImageSource.gallery),
                ),
                IconButton(
                  icon: const Icon(Icons.camera_alt, color: BossColors.blueCore),
                  onPressed: () => _pickImage(ImageSource.camera),
                ),
                IconButton(
                  icon: Icon(
                    Icons.mic,
                    color:
                        _listening ? BossColors.amberGlow : BossColors.blueCore,
                  ),
                  onPressed: _toggleVoiceInput,
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    onSubmitted: (_) => _busy ? null : _send(),
                    decoration: InputDecoration(
                      hintText: s.inputPlaceholder,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filled(
                  style: IconButton.styleFrom(
                    backgroundColor: BossColors.amberGlow,
                    foregroundColor: BossColors.bgDark,
                  ),
                  icon: const Icon(Icons.send),
                  onPressed: _busy ? null : () => _send(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
