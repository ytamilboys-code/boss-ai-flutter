enum OpenJarvisMode {
  morningBriefing,
  deepResearch,
  codeAssistant,
  scheduledMonitor,
  chatSimple,
}

extension OpenJarvisModeMeta on OpenJarvisMode {
  String get presetId => switch (this) {
        OpenJarvisMode.morningBriefing => 'morning-digest-minimal',
        OpenJarvisMode.deepResearch => 'deep-research',
        OpenJarvisMode.codeAssistant => 'code-assistant',
        OpenJarvisMode.scheduledMonitor => 'scheduled-monitor',
        OpenJarvisMode.chatSimple => 'chat-simple',
      };

  String get label => switch (this) {
        OpenJarvisMode.morningBriefing => 'Morning Briefing',
        OpenJarvisMode.deepResearch => 'Deep Research',
        OpenJarvisMode.codeAssistant => 'Code Assistant',
        OpenJarvisMode.scheduledMonitor => 'Scheduled Monitor',
        OpenJarvisMode.chatSimple => 'Chat Simple',
      };

  String get shortTag => switch (this) {
        OpenJarvisMode.morningBriefing => 'BRIEFING',
        OpenJarvisMode.deepResearch => 'RESEARCH',
        OpenJarvisMode.codeAssistant => 'CODE',
        OpenJarvisMode.scheduledMonitor => 'MONITOR',
        OpenJarvisMode.chatSimple => 'CHAT',
      };

  String get description => switch (this) {
        OpenJarvisMode.morningBriefing =>
          'Daily digest of priorities, reminders, schedule & news, ready to speak aloud.',
        OpenJarvisMode.deepResearch =>
          'Multi-step structured analysis across indexed notes & sources with explicit citations.',
        OpenJarvisMode.codeAssistant =>
          'Plans, writes, reviews, and debugs scripts/tests with safe command explanations.',
        OpenJarvisMode.scheduledMonitor =>
          'Periodic watchdog prompts that remember previous checks and surface anomalies.',
        OpenJarvisMode.chatSimple =>
          'Fast, crisp Jarvis conversation mode without heavy tool overhead.',
      };

  String get systemInstruction => switch (this) {
        OpenJarvisMode.morningBriefing =>
          'Active OpenJarvis preset: morning-digest-minimal. Deliver a crisp, actionable Morning Briefing covering top priorities, pending reminders, schedule focus, and one concise motivational close suitable for spoken delivery.',
        OpenJarvisMode.deepResearch =>
          'Active OpenJarvis preset: deep-research. Reason step-by-step, cross-reference user memory/notes, structure findings clearly, and end with a "Sources & References" section citing URLs, docs, or knowledge bases.',
        OpenJarvisMode.codeAssistant =>
          'Active OpenJarvis preset: code-assistant. Plan cleanly, write production-grade code with clear fenced blocks, show expected output/tests, and flag any destructive shell/file commands before execution.',
        OpenJarvisMode.scheduledMonitor =>
          'Active OpenJarvis preset: scheduled-monitor. Compare against prior memory/trace context, highlight status deltas, alerts, and concrete next checks.',
        OpenJarvisMode.chatSimple =>
          'Active OpenJarvis preset: chat-simple. Keep replies calm, witty, and under 4 concise sentences unless the user asks for deep detail.',
      };

  String get starterPrompt => switch (this) {
        OpenJarvisMode.morningBriefing =>
          'Good morning Jarvis! Give me today\'s concise Morning Briefing based on my projects, preferences, and reminders.',
        OpenJarvisMode.deepResearch =>
          'Run a deep research report on AI agents in 2026 with structured sections and sources.',
        OpenJarvisMode.codeAssistant =>
          'Write a clean Python or Dart utility with unit tests and show the expected output.',
        OpenJarvisMode.scheduledMonitor =>
          'Check my active projects and reminders, and summarize what needs attention right now.',
        OpenJarvisMode.chatSimple => 'Jarvis, status report?',
      };
}
