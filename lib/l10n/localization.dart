enum AppUiLanguage { bilingual, english, tamil }

extension AppUiLanguageMeta on AppUiLanguage {
  String get label => switch (this) {
        AppUiLanguage.bilingual => 'EN + தமிழ்',
        AppUiLanguage.english => 'English',
        AppUiLanguage.tamil => 'தமிழ்',
      };
}

enum AssistantLanguage { auto, tamil, english, tanglish }

extension AssistantLanguageMeta on AssistantLanguage {
  String get label => switch (this) {
        AssistantLanguage.auto => 'Automatic (Match User)',
        AssistantLanguage.tamil => 'தமிழ் (Tamil)',
        AssistantLanguage.english => 'English',
        AssistantLanguage.tanglish => 'Tanglish (Tamil + English)',
      };

  String get shortTag => switch (this) {
        AssistantLanguage.auto => 'AUTO',
        AssistantLanguage.tamil => 'TA',
        AssistantLanguage.english => 'EN',
        AssistantLanguage.tanglish => 'TA-EN',
      };
}

enum AnimationMode { cinematic, balanced, reducedMotion }

extension AnimationModeMeta on AnimationMode {
  String get label => switch (this) {
        AnimationMode.cinematic => 'Cinematic',
        AnimationMode.balanced => 'Balanced',
        AnimationMode.reducedMotion => 'Reduced Motion',
      };
}

enum RobotState {
  idle('ONLINE • READY'),
  listening('LISTENING • SPEAK NOW'),
  understanding('UNDERSTANDING • PARSING'),
  thinking('THINKING • PROCESSING'),
  speaking('SPEAKING • VOICE REPLY'),
  executing('EXECUTING ACTION'),
  waitingApproval('AWAITING APPROVAL'),
  success('COMPLETED'),
  error('ATTENTION NEEDED');

  final String badge;
  const RobotState(this.badge);
}

class BossStrings {
  final String navChat;
  final String navVideoStudio;
  final String navMemorySkills;
  final String navReminders;
  final String navSettings;
  final String readyHeadline;
  final String readySubtitle;
  final String inputPlaceholder;
  final String setupKeyTitle;
  final String thinkingLabel;
  final String saveSettingsBtn;

  const BossStrings({
    required this.navChat,
    required this.navVideoStudio,
    required this.navMemorySkills,
    required this.navReminders,
    required this.navSettings,
    required this.readyHeadline,
    required this.readySubtitle,
    required this.inputPlaceholder,
    required this.setupKeyTitle,
    required this.thinkingLabel,
    required this.saveSettingsBtn,
  });

  static BossStrings forLang(AppUiLanguage lang) => switch (lang) {
        AppUiLanguage.tamil => const BossStrings(
            navChat: 'ஜார்விஸ் மையம் (Chat)',
            navVideoStudio: 'AI வீடியோ ஸ்டுடியோ (8 நிலை)',
            navMemorySkills: 'நினைவகம் & திறன்கள்',
            navReminders: 'நினைவூட்டல் & கண்காணிப்பு',
            navSettings: 'அமைப்புகள்',
            readyHeadline: 'KETTVAN ஜார்விஸ் தயார், BOSS',
            readySubtitle:
                'தமிழ், English அல்லது Tanglish-ல் கேளுங்கள். OpenJarvis Modes, Voice, Reminders & Video Studio தயாராக உள்ளன.',
            inputPlaceholder: 'Boss, தமிழில் அல்லது English-ல் கேளுங்கள்...',
            setupKeyTitle: 'வணக்கம் Boss! AI Key அமைக்கவும்',
            thinkingLabel: 'KETTVAN சிந்திக்கிறார்...',
            saveSettingsBtn: 'அமைப்புகளைச் சேமி',
          ),
        AppUiLanguage.english => const BossStrings(
            navChat: 'Jarvis Command Center',
            navVideoStudio: '8-Stage AI Video Studio',
            navMemorySkills: 'Memory & Discovered Skills',
            navReminders: 'Reminders & Monitors',
            navSettings: 'Settings & Keys',
            readyHeadline: 'KETTVAN JARVIS ONLINE, BOSS',
            readySubtitle:
                'Ask in Tamil, English, or Tanglish. Multi-Brain AI, OpenJarvis Modes, Wake-Word Voice & Video Studio ready.',
            inputPlaceholder: 'Ask KETTVAN in Tamil, English, or Tanglish...',
            setupKeyTitle: 'Welcome Boss! Configure AI Key',
            thinkingLabel: 'KETTVAN is thinking...',
            saveSettingsBtn: 'SAVE SETTINGS',
          ),
        AppUiLanguage.bilingual => const BossStrings(
            navChat: 'Jarvis Core • அரட்டை',
            navVideoStudio: 'AI Video Studio • வீடியோ',
            navMemorySkills: 'Memory & Skills • நினைவகம்',
            navReminders: 'Reminders & Monitors • நினைவூட்டல்',
            navSettings: 'Settings • அமைப்புகள்',
            readyHeadline: "JARVIS ONLINE, BOSS • KETTVAN",
            readySubtitle:
                'தமிழ், English, or Tanglish-ல் கேளுங்கள். OpenJarvis Modes, Wake-Word, ElevenLabs & 8-Stage Video Editor தயார்.',
            inputPlaceholder: 'Boss, கேளுங்கள்... (Tamil / English / Jarvis)',
            setupKeyTitle: 'வணக்கம் Boss! API Key அமைக்கவும்',
            thinkingLabel: 'KETTVAN is thinking...',
            saveSettingsBtn: 'SAVE SETTINGS • சேமி',
          ),
      };
}
