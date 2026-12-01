import 'package:boss_ai/services/feature_parsers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses English, Tamil, Tanglish, and Hinglish reminders', () {
    final now = DateTime(2026, 12, 1, 10, 0);

    final eng = FeatureParsers.reminder(
      'Remind me in 30 mins to drink water',
      now: now,
    );
    expect(eng, isNotNull);
    expect(eng!.title, 'drink water');
    expect(eng.at, DateTime(2026, 12, 1, 10, 30));

    final ta = FeatureParsers.reminder(
      'நாளை காலை 8 மணிக்கு கோவிலுக்கு போக நினைவூட்டு',
      now: now,
    );
    expect(ta, isNotNull);
    expect(ta!.at.day, 2);
    expect(ta.at.hour, 8);

    final hi = FeatureParsers.reminder(
      'kal subah 9 baje gym yaad dila dena',
      now: now,
    );
    expect(hi, isNotNull);
    expect(hi!.at.day, 2);
    expect(hi.at.hour, 9);
  });

  test('parses LLM REMIND protocol lines and strips them from reply', () {
    const raw =
        'Done boss, kal 9 baje yaad dila dunga.\nREMIND|2026-12-02 09:00|Go to gym';
    final parsed = FeatureParsers.parseLlmReminders(raw);
    expect(parsed.cleanText, 'Done boss, kal 9 baje yaad dila dunga.');
    expect(parsed.reminders.length, 1);
    expect(parsed.reminders.first.title, 'Go to gym');
    expect(parsed.reminders.first.at, DateTime(2026, 12, 2, 9, 0));
  });

  test('parses safe phone intents and validates dial numbers', () {
    expect(FeatureParsers.phoneAction('open settings'), isA<OpenSettingsAction>());
    expect(FeatureParsers.phoneAction('யூடியூப் திற'), isA<OpenYouTubeAction>());
    expect(FeatureParsers.phoneAction('call 123'), isA<InvalidDialAction>());
    final dial = FeatureParsers.phoneAction('call +91 9876543210');
    expect(dial, isA<DialAction>());
    expect((dial as DialAction).number, '+919876543210');
  });

  test('extracts unique URL citations for deep research', () {
    const text =
        'See https://open-jarvis.github.io/OpenJarvis and https://console.groq.com/docs.';
    final urls = FeatureParsers.extractCitations(text);
    expect(urls, [
      'https://open-jarvis.github.io/OpenJarvis',
      'https://console.groq.com/docs',
    ]);
  });
}
