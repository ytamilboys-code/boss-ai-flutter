import 'package:flutter/material.dart';
import '../l10n/localization.dart';
import '../models/ai_provider.dart';
import '../services/ai_service.dart';
import '../services/secret_store.dart';
import '../theme/boss_theme.dart';
import '../widgets/antigem_surface.dart';

class SettingsScreen extends StatefulWidget {
  final AiProvider initialProvider;
  final AppUiLanguage uiLanguage;
  final AssistantLanguage assistantLanguage;
  final AnimationMode animationMode;
  final bool glitterEnabled;
  final bool useVectorRobot;
  final bool autoSpeak;
  final bool wakeWordEnabled;
  final bool useElevenLabs;
  final bool geminiAutoFallback;
  final String speechLang;
  final double ttsSpeed;
  final double ttsPitch;
  final bool embedded;
  final VoidCallback? onSavedDone;
  final void Function({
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
  }) onSaved;
  final void Function(
    double speed,
    double pitch,
    AssistantLanguage lang,
    bool useElevenLabs,
    String elKey,
    String elVoiceId,
  ) onTestVoice;

  const SettingsScreen({
    super.key,
    required this.initialProvider,
    required this.uiLanguage,
    required this.assistantLanguage,
    required this.animationMode,
    required this.glitterEnabled,
    required this.useVectorRobot,
    required this.autoSpeak,
    required this.wakeWordEnabled,
    required this.useElevenLabs,
    required this.geminiAutoFallback,
    required this.speechLang,
    required this.ttsSpeed,
    required this.ttsPitch,
    this.embedded = false,
    this.onSavedDone,
    required this.onSaved,
    required this.onTestVoice,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _store = SecretStore();
  final _aiService = AiService();

  late AiProvider _provider = widget.initialProvider;
  late AppUiLanguage _uiLang = widget.uiLanguage;
  late AssistantLanguage _assistantLang = widget.assistantLanguage;
  late AnimationMode _animMode = widget.animationMode;
  late bool _glitter = widget.glitterEnabled;
  late bool _useVectorRobot = widget.useVectorRobot;
  late bool _autoSpeak = widget.autoSpeak;
  late bool _wakeWordEnabled = widget.wakeWordEnabled;
  late bool _useElevenLabs = widget.useElevenLabs;
  late bool _geminiFallback = widget.geminiAutoFallback;
  late String _speechLang = widget.speechLang;
  late double _ttsSpeed = widget.ttsSpeed;
  late double _ttsPitch = widget.ttsPitch;

  late final Map<AiProvider, TextEditingController> _keys = {
    for (final p in AiProvider.values) p: TextEditingController(),
  };
  late final Map<AiProvider, TextEditingController> _models = {
    for (final p in AiProvider.values) p: TextEditingController(),
  };
  late final Map<AiProvider, TextEditingController> _baseUrls = {
    for (final p in AiProvider.values) p: TextEditingController(),
  };
  final _elevenLabsKey = TextEditingController();
  final _elevenLabsVoiceId = TextEditingController();
  final _pexelsKey = TextEditingController();

  bool _loaded = false;
  bool _obscureKey = true;
  bool _testingConnection = false;
  String? _testResult;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant SettingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialProvider != widget.initialProvider) {
      _provider = widget.initialProvider;
      _reloadProviderModel(_provider);
    }
    if (oldWidget.uiLanguage != widget.uiLanguage) _uiLang = widget.uiLanguage;
    if (oldWidget.assistantLanguage != widget.assistantLanguage) {
      _assistantLang = widget.assistantLanguage;
    }
    if (oldWidget.autoSpeak != widget.autoSpeak) _autoSpeak = widget.autoSpeak;
    if (oldWidget.wakeWordEnabled != widget.wakeWordEnabled) {
      _wakeWordEnabled = widget.wakeWordEnabled;
    }
    if (oldWidget.glitterEnabled != widget.glitterEnabled) {
      _glitter = widget.glitterEnabled;
    }
    if (oldWidget.useVectorRobot != widget.useVectorRobot) {
      _useVectorRobot = widget.useVectorRobot;
    }
  }

  Future<void> _reloadProviderModel(AiProvider p) async {
    final model = await _store.readProviderModel(p);
    if (mounted) {
      setState(() => _models[p]!.text = model);
    }
  }

  @override
  void dispose() {
    for (final c in _keys.values) {
      c.dispose();
    }
    for (final c in _models.values) {
      c.dispose();
    }
    for (final c in _baseUrls.values) {
      c.dispose();
    }
    _elevenLabsKey.dispose();
    _elevenLabsVoiceId.dispose();
    _pexelsKey.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    for (final p in AiProvider.values) {
      _keys[p]!.text = await _store.readProviderKey(p);
      _models[p]!.text = await _store.readProviderModel(p);
      _baseUrls[p]!.text = await _store.readBaseUrl(p);
    }
    _elevenLabsKey.text = await _store.read('elevenlabs_api_key') ?? '';
    _elevenLabsVoiceId.text = await _store.read('elevenlabs_voice_id') ?? '';
    _pexelsKey.text = await _store.read('pexels_api_key') ?? '';
    if (mounted) setState(() => _loaded = true);
  }

  Future<void> _save() async {
    for (final p in AiProvider.values) {
      await _store.save('key_${p.name}', _keys[p]!.text.trim());
      final m = _models[p]!.text.trim();
      await _store.save(
        'model_${p.name}',
        m.isEmpty ? p.defaultModel : m,
      );
      final b = _baseUrls[p]!.text.trim();
      await _store.save(
        'baseUrl_${p.name}',
        b.isEmpty ? p.defaultBaseUrl : b,
      );
    }
    await _store.save('provider', _provider.name);
    await _store.save('elevenlabs_api_key', _elevenLabsKey.text.trim());
    await _store.save('elevenlabs_voice_id', _elevenLabsVoiceId.text.trim());
    await _store.save('pexels_api_key', _pexelsKey.text.trim());

    widget.onSaved(
      provider: _provider,
      uiLanguage: _uiLang,
      assistantLanguage: _assistantLang,
      animationMode: _animMode,
      glitterEnabled: _glitter,
      useVectorRobot: _useVectorRobot,
      autoSpeak: _autoSpeak,
      wakeWordEnabled: _wakeWordEnabled,
      useElevenLabs: _useElevenLabs,
      geminiAutoFallback: _geminiFallback,
      speechLang: _speechLang,
      ttsSpeed: _ttsSpeed,
      ttsPitch: _ttsPitch,
    );
    if (!mounted) return;
    if (widget.embedded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Settings & encrypted keys saved, Boss!')),
      );
      widget.onSavedDone?.call();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _testProviderConnection() async {
    setState(() {
      _testingConnection = true;
      _testResult = 'Testing ${_provider.label}...';
    });
    try {
      final reply = await _aiService.sendStream(
        provider: _provider,
        apiKey: _keys[_provider]!.text.trim(),
        model: _models[_provider]!.text.trim(),
        customBaseUrl: _baseUrls[_provider]!.text.trim(),
        history: const [],
        prompt: 'Reply with two words: "Jarvis Online".',
        assistantLanguage: AssistantLanguage.english,
        enableGeminiAutoFallback: _geminiFallback,
        onPartial: (_) {},
      );
      if (!mounted) return;
      setState(() {
        _testingConnection = false;
        _testResult = 'Connected OK: $reply';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _testingConnection = false;
        _testResult = 'Failed: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = BossStrings.forLang(_uiLang);
    final body = !_loaded
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
            children: [
              AntiGemGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      'Multi-Provider AI Brain (Encrypted Vault)',
                      BossColors.amberGlow,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: AiProvider.values
                          .map(
                            (p) => ChoiceChip(
                              label: Text(p.label),
                              selected: _provider == p,
                              onSelected: (_) => setState(() {
                                _provider = p;
                                _testResult = null;
                              }),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    if (_provider.requiresApiKey)
                      TextField(
                        controller: _keys[_provider],
                        obscureText: _obscureKey,
                        decoration: InputDecoration(
                          labelText: '${_provider.label} API Key (Encrypted)',
                          helperText: switch (_provider) {
                            AiProvider.openRouter =>
                              'Free tier key from openrouter.ai/keys',
                            AiProvider.gemini =>
                              'Google AI Studio key (aistudio.google.com/apikey)',
                            AiProvider.groq =>
                              'Free fast key from console.groq.com/keys (gsk_...)',
                            _ =>
                              'Stored locally in Android EncryptedSharedPreferences',
                          },
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureKey
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _obscureKey = !_obscureKey),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: BossColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: BossColors.blueCore.withValues(alpha: 0.4),
                            width: 1,
                          ),
                        ),
                        child: const Text(
                          'Local Ollama runs privately on your device/LAN with NO API key required (ollama serve).',
                          style: TextStyle(
                            color: BossColors.blueBright,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _provider.suggestedModels
                          .map(
                            (m) => ActionChip(
                              label: Text(m, style: const TextStyle(fontSize: 11)),
                              onPressed: () =>
                                  setState(() => _models[_provider]!.text = m),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _models[_provider],
                      decoration: const InputDecoration(labelText: 'Model ID'),
                    ),
                    if (_provider == AiProvider.ollama ||
                        _provider == AiProvider.custom) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _baseUrls[_provider],
                        decoration: const InputDecoration(
                          labelText: 'Endpoint Base URL',
                          hintText: 'http://127.0.0.1:11434/v1 or https://...',
                        ),
                      ),
                    ],
                    if (_provider == AiProvider.gemini)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Gemini 503/404 Auto-Retry & Model Fallback',
                        ),
                        subtitle: const Text(
                          'Automatically retries busy models and falls back across Gemini Flash models.',
                        ),
                        value: _geminiFallback,
                        onChanged: (v) => setState(() => _geminiFallback = v),
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed:
                          _testingConnection ? null : _testProviderConnection,
                      icon: const Icon(Icons.bolt, color: BossColors.amberGlow),
                      label: Text(
                        _testingConnection ? 'Testing...' : 'Test AI Connection',
                      ),
                    ),
                    if (_testResult != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _testResult!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _testResult!.startsWith('Connected')
                              ? BossColors.blueBright
                              : BossColors.errorCoral,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AntiGemGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      'Jarvis Wake-Word, Speech & ElevenLabs',
                      BossColors.blueCore,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Require "Jarvis" Wake-Word on Voice Mic'),
                      subtitle: const Text(
                        'Matches PDF 2 loop: ignores voice input unless "Jarvis" or "Kettvan" is spoken.',
                      ),
                      value: _wakeWordEnabled,
                      onChanged: (v) => setState(() => _wakeWordEnabled = v),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: const [
                        ('ta-IN', 'தமிழ் (ta-IN)'),
                        ('en-IN', 'English IN (en-IN)'),
                        ('en-US', 'English US (en-US)'),
                      ]
                          .map((pair) => ChoiceChip(
                                label: Text(pair.$2),
                                selected: _speechLang == pair.$1,
                                onSelected: (_) =>
                                    setState(() => _speechLang = pair.$1),
                              ))
                          .toList(),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Auto-Speak AI Replies'),
                      value: _autoSpeak,
                      onChanged: (v) => setState(() => _autoSpeak = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Use ElevenLabs Voice API (with TTS fallback)',
                      ),
                      subtitle: const Text(
                        'Enter ElevenLabs API Key + Voice ID from Voice Lab below.',
                      ),
                      value: _useElevenLabs,
                      onChanged: (v) => setState(() => _useElevenLabs = v),
                    ),
                    if (_useElevenLabs) ...[
                      TextField(
                        controller: _elevenLabsKey,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'ELEVENLABS_API_KEY (Encrypted)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _elevenLabsVoiceId,
                        decoration: const InputDecoration(
                          labelText:
                              'ELEVENLABS_VOICE_ID (e.g. JBFqnCBsd6RMkjVDRZzb)',
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text('Android TTS Speed: ${_ttsSpeed.toStringAsFixed(2)}x'),
                    Slider(
                      value: _ttsSpeed,
                      min: 0.6,
                      max: 1.5,
                      onChanged: (v) => setState(() => _ttsSpeed = v),
                    ),
                    Text('Android TTS Pitch: ${_ttsPitch.toStringAsFixed(2)}x'),
                    Slider(
                      value: _ttsPitch,
                      min: 0.7,
                      max: 1.4,
                      onChanged: (v) => setState(() => _ttsPitch = v),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => widget.onTestVoice(
                        _ttsSpeed,
                        _ttsPitch,
                        _assistantLang,
                        _useElevenLabs,
                        _elevenLabsKey.text.trim(),
                        _elevenLabsVoiceId.text.trim(),
                      ),
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Test Jarvis Voice'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AntiGemGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      'UI & Assistant Language',
                      BossColors.amberGlow,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: AppUiLanguage.values
                          .map((l) => ChoiceChip(
                                label: Text(l.label),
                                selected: _uiLang == l,
                                onSelected: (_) => setState(() => _uiLang = l),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: AssistantLanguage.values
                          .map((l) => ChoiceChip(
                                label: Text(l.label),
                                selected: _assistantLang == l,
                                onSelected: (_) =>
                                    setState(() => _assistantLang = l),
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AntiGemGlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionHeader(
                      'KETTVAN Core Visuals & Video Studio Keys',
                      BossColors.blueCore,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('CustomPainter KETTVAN Vector Armor'),
                      subtitle: const Text('Turn off to display 3D PNG Armor Sprite'),
                      value: _useVectorRobot,
                      onChanged: (v) => setState(() => _useVectorRobot = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Amber & Blue Glitter Particles'),
                      value: _glitter,
                      onChanged: (v) => setState(() => _glitter = v),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: AnimationMode.values
                          .map((m) => ChoiceChip(
                                label: Text(m.label),
                                selected: _animMode == m,
                                onSelected: (_) =>
                                    setState(() => _animMode = m),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _pexelsKey,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText:
                            'Optional Pexels API Key (for Video Editor B-Roll)',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: BossColors.amberGlow,
                  foregroundColor: BossColors.bgDark,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _save,
                child: Text(
                  s.saveSettingsBtn,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );

    if (widget.embedded) {
      return body;
    }

    return Scaffold(
      backgroundColor: BossColors.bgCanvas,
      appBar: AppBar(title: Text(s.navSettings)),
      body: body,
    );
  }

  Widget _sectionHeader(String text, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Row(
          children: [
            AntiGemStatusDot(color: color, size: 7),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13.5,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      );
}
