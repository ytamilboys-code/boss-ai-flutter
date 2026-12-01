class ParsedReminder {
  final String title;
  final DateTime at;

  const ParsedReminder({required this.title, required this.at});
}

class LlmReplyWithReminders {
  final String cleanText;
  final List<ParsedReminder> reminders;

  const LlmReplyWithReminders({
    required this.cleanText,
    required this.reminders,
  });
}

sealed class ParsedPhoneAction {
  const ParsedPhoneAction();

  String describe();
}

class OpenSettingsAction extends ParsedPhoneAction {
  const OpenSettingsAction();
  @override
  String describe() => 'Open Android Settings';
}

class OpenYouTubeAction extends ParsedPhoneAction {
  const OpenYouTubeAction();
  @override
  String describe() => 'Open YouTube';
}

class OpenBrowserAction extends ParsedPhoneAction {
  const OpenBrowserAction();
  @override
  String describe() => 'Open Web Browser (Google)';
}

class OpenMapsAction extends ParsedPhoneAction {
  const OpenMapsAction();
  @override
  String describe() => 'Open Google Maps';
}

class DialAction extends ParsedPhoneAction {
  final String number;
  const DialAction(this.number);
  @override
  String describe() =>
      'Open Phone Dialer for $number (requires your confirmation to call)';
}

class InvalidDialAction extends ParsedPhoneAction {
  final String reason;
  const InvalidDialAction(this.reason);
  @override
  String describe() => reason;
}

class SearchGoogleAction extends ParsedPhoneAction {
  final String query;
  const SearchGoogleAction(this.query);
  @override
  String describe() => 'Search Google for "$query"';
}

class FeatureParsers {
  static final _isoDateTimeRegex =
      RegExp(r'(\d{4}-\d{2}-\d{2})\s+(\d{1,2}:\d{2})');
  static final _relativeDurationRegex = RegExp(
    r'(?:\bin\s*)?(\d{1,4})\s*(minutes?|mins?|min|hours?|hrs?|hr|நிமிடத்தில்|நிமிடங்களில்|நிமிடம்|மணி\s*நேரத்தில்|மணியில்|mins?\s*la|minutes?\s*la|hours?\s*la|hrs?\s*la|minute\s*mein|min\s*mein|ghante\s*mein)\b',
    caseSensitive: false,
  );
  static final _tamilRelativeRegex = RegExp(
    r'(\d{1,4})\s*(நிமிடத்தில்|நிமிடங்களில்|நிமிடம்|மணி\s*நேரத்தில்|மணியில்)',
  );
  static final _explicitTimeRegex = RegExp(
    r'(?:\bat\b\s*)?(\d{1,2})(?::(\d{2}))?\s*(am|pm|a\.m\.|p\.m\.|மணிக்கு|மணி|baje)?(?=\s|$|[,.!?])',
    caseSensitive: false,
  );
  static final _urlRegex = RegExp(r'https?://[^\s\)\]>"]+');

  static const _tomorrowKeywords = [
    'tomorrow',
    'tmrw',
    'நாளை',
    'naalai',
    'nalai',
    'kal',
  ];
  static const _todayKeywords = [
    'today',
    'இன்று',
    'இன்னிக்கு',
    'inniku',
    'iniku',
    'aaj',
  ];
  static const _morningKeywords = [
    'morning',
    'காலை',
    'kalai',
    'kaalai',
    'subah',
  ];
  static const _afternoonKeywords = [
    'afternoon',
    'மதியம்',
    'பிற்பகல்',
    'madhiyam',
    'dopahar',
  ];
  static const _eveningKeywords = [
    'evening',
    'மாலை',
    'maalai',
    'shaam',
  ];
  static const _nightKeywords = [
    'night',
    'இரவு',
    'iravu',
    'raat',
  ];
  static const _reminderContextKeywords = [
    'remind',
    'reminder',
    'alarm',
    'நினைவூட்டு',
    'நினைவுபடுத்து',
    'ஞாபகப்படுத்து',
    'நினைவு',
    'nyabagam',
    'gnyabagam',
    'yaad dila',
    'yaad',
  ];

  static ParsedReminder? reminder(String input, {DateTime? now}) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;
    final baseNow = now ?? DateTime.now();
    final lower = trimmed.toLowerCase();

    final isoMatch = _isoDateTimeRegex.firstMatch(trimmed);
    if (isoMatch != null) {
      final hm = isoMatch.group(2)!.split(':');
      final formatted =
          '${isoMatch.group(1)} ${hm[0].padLeft(2, '0')}:${hm[1].padLeft(2, '0')}:00';
      final dt = DateTime.tryParse(formatted);
      if (dt != null) {
        final title = _cleanTitle(trimmed.replaceFirst(isoMatch.group(0)!, ''));
        if (title.isNotEmpty) return ParsedReminder(title: title, at: dt);
      }
    }

    final relMatch = _relativeDurationRegex.firstMatch(lower) ??
        _tamilRelativeRegex.firstMatch(lower);
    if (relMatch != null) {
      final amount = int.tryParse(relMatch.group(1) ?? '');
      if (amount != null && amount > 0) {
        final unit = (relMatch.group(2) ?? '').toLowerCase();
        final isHours = unit.startsWith('h') ||
            unit.contains('மணி') ||
            unit.contains('ghant');
        final target = baseNow.add(
          isHours ? Duration(hours: amount) : Duration(minutes: amount),
        );
        final title = _cleanTitle(
          trimmed.replaceRange(relMatch.start, relMatch.end, ' '),
        );
        if (title.isNotEmpty) return ParsedReminder(title: title, at: target);
      }
    }

    final hasReminderKeyword = _reminderContextKeywords.any(lower.contains);
    final hasDayKeyword = _tomorrowKeywords.any(lower.contains) ||
        _todayKeywords.any(lower.contains);
    final hasTodKeyword = _morningKeywords.any(lower.contains) ||
        _afternoonKeywords.any(lower.contains) ||
        _eveningKeywords.any(lower.contains) ||
        _nightKeywords.any(lower.contains);

    RegExpMatch? timeMatch;
    for (final m in _explicitTimeRegex.allMatches(lower)) {
      final hasColon = (m.group(2) ?? '').isNotEmpty;
      final hasMarker = (m.group(3) ?? '').isNotEmpty;
      final hasAt = m.group(0)!.trimLeft().toLowerCase().startsWith('at');
      if (hasColon ||
          hasMarker ||
          hasAt ||
          hasReminderKeyword ||
          hasDayKeyword ||
          hasTodKeyword) {
        timeMatch = m;
        break;
      }
    }
    if (timeMatch == null) return null;

    var hour = int.tryParse(timeMatch.group(1) ?? '');
    final minute = int.tryParse(timeMatch.group(2) ?? '') ?? 0;
    final marker = (timeMatch.group(3) ?? '').toLowerCase().replaceAll('.', '');
    if (hour == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return null;
    }

    if (marker == 'pm') {
      if (hour >= 1 && hour <= 11) hour += 12;
    } else if (marker == 'am') {
      if (hour == 12) hour = 0;
    } else if (_eveningKeywords.any(lower.contains) ||
        _nightKeywords.any(lower.contains)) {
      if (hour >= 1 && hour <= 11) hour += 12;
    } else if (_afternoonKeywords.any(lower.contains)) {
      if (hour >= 1 && hour <= 6) hour += 12;
    } else if (_morningKeywords.any(lower.contains)) {
      if (hour == 12) hour = 0;
    }

    var target =
        DateTime(baseNow.year, baseNow.month, baseNow.day, hour, minute);
    if (_tomorrowKeywords.any(lower.contains) || !target.isAfter(baseNow)) {
      target = target.add(const Duration(days: 1));
    }

    final title =
        _cleanTitle(trimmed.replaceRange(timeMatch.start, timeMatch.end, ' '));
    if (title.isEmpty) return null;
    return ParsedReminder(title: title, at: target);
  }

  /// Parses `REMIND|YYYY-MM-DD HH:MM|what` lines emitted by LLM (PDF 2 protocol).
  static LlmReplyWithReminders parseLlmReminders(String reply) {
    final cleanLines = <String>[];
    final parsed = <ParsedReminder>[];

    for (final line in reply.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.startsWith('REMIND|')) {
        final parts = trimmed.split('|');
        if (parts.length >= 3) {
          final whenStr = parts[1].trim();
          final whatStr = parts.sublist(2).join('|').trim();
          final normalized = whenStr.length == 16 ? '$whenStr:00' : whenStr;
          final dt = DateTime.tryParse(normalized.replaceFirst(' ', 'T'));
          if (dt != null && whatStr.isNotEmpty) {
            parsed.add(ParsedReminder(title: whatStr, at: dt));
            continue;
          }
        }
      }
      cleanLines.add(line);
    }

    return LlmReplyWithReminders(
      cleanText: cleanLines.join('\n').trim(),
      reminders: parsed,
    );
  }

  static List<String> extractCitations(String text) {
    final seen = <String>{};
    for (final match in _urlRegex.allMatches(text)) {
      final url = match.group(0)?.replaceAll(RegExp(r'[.,;:]+$'), '') ?? '';
      if (url.isNotEmpty) seen.add(url);
    }
    return seen.toList();
  }

  static String _cleanTitle(String raw) {
    var text = raw;
    const patterns = [
      r'\bset\s+a?\s*reminder\s*(?:for|to)?\b',
      r'\bremind\s+me\s*(?:to|about|for)?\b',
      r'\breminder\s*(?:for|to)?\b',
      r'\byaad\s+dila\s*(?:dena|do)?\b',
      r'\btomorrow\b',
      r'\btmrw\b',
      r'\btoday\b',
      r'\bmorning\b',
      r'\bafternoon\b',
      r'\bevening\b',
      r'\bnight\b',
      r'\bnaalai\b',
      r'\bnalai\b',
      r'\binniku\b',
      r'\biniku\b',
      r'\bkaalai\b',
      r'\bkalai\b',
      r'\bmadhiyam\b',
      r'\bmaalai\b',
      r'\biravu\b',
      r'\bkal\b',
      r'\baaj\b',
      r'\bsubah\b',
      r'\bshaam\b',
      r'\braat\b',
      r'\b(?:at|on|in|to|ku|kku|la|ki|ko)\b',
    ];
    for (final p in patterns) {
      text = text.replaceAll(RegExp(p, caseSensitive: false), ' ');
    }
    const tamilPhrases = [
      'நினைவுபடுத்துங்கள்',
      'நினைவூட்டுங்கள்',
      'நினைவுபடுத்து',
      'நினைவூட்டு',
      'ஞாபகப்படுத்து',
      'நாளைக்கு',
      'நாளை',
      'இன்று',
      'இன்னிக்கு',
      'காலை',
      'மதியம்',
      'பிற்பகல்',
      'மாலை',
      'இரவு',
      'மணிக்கு',
      'மணி',
    ];
    for (final phrase in tamilPhrases) {
      text = text.replaceAll(phrase, ' ');
    }
    return text
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[,.\-:;!?]+|[,.\-:;!?]+$'), '')
        .trim();
  }

  static ParsedPhoneAction? phoneAction(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    final q = trimmed.toLowerCase();

    if ([
      'open maps',
      'open google maps',
      'maps open',
      'மேப்ஸ் திற',
    ].any(q.contains)) {
      return const OpenMapsAction();
    }
    if ([
      'open settings',
      'settings open',
      'அமைப்புகளை திற',
      'செட்டிங்ஸ் திற',
    ].any(q.contains)) {
      return const OpenSettingsAction();
    }
    if (['open youtube', 'youtube open', 'யூடியூப் திற'].any(q.contains)) {
      return const OpenYouTubeAction();
    }
    if ([
      'open browser',
      'open google',
      'browser open',
      'கூகுள் திற',
    ].any(q.contains)) {
      return const OpenBrowserAction();
    }
    if (q.startsWith('call ') ||
        q.startsWith('dial ') ||
        q.startsWith('அழை ')) {
      final idx = trimmed.indexOf(' ');
      final number = (idx >= 0 ? trimmed.substring(idx + 1) : '')
          .replaceAll(RegExp(r'[^0-9+]'), '');
      if (number.length < 5) {
        return const InvalidDialAction(
          'Boss, சரியான phone number சொல்லுங்கள் (குறைந்தது 5 இலக்கங்கள்).',
        );
      }
      return DialAction(number);
    }
    for (final prefix in [
      'search google for ',
      'google search ',
      'google-ல் தேடு ',
      'தேடு ',
    ]) {
      if (q.startsWith(prefix)) {
        final term = trimmed.substring(prefix.length).trim();
        if (term.isNotEmpty) return SearchGoogleAction(term);
      }
    }
    return null;
  }
}
