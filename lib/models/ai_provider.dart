enum AiProvider {
  openRouter,
  gemini,
  groq,
  openAi,
  anthropic,
  ollama,
  custom,
}

extension AiProviderMeta on AiProvider {
  String get label => switch (this) {
        AiProvider.openRouter => 'OpenRouter (Free)',
        AiProvider.gemini => 'Google Gemini',
        AiProvider.groq => 'Groq Fast AI',
        AiProvider.openAi => 'OpenAI',
        AiProvider.anthropic => 'Anthropic Claude',
        AiProvider.ollama => 'Local Ollama',
        AiProvider.custom => 'Custom OpenAI-Compatible',
      };

  String get defaultModel => switch (this) {
        AiProvider.openRouter => 'google/gemma-4-31b-it:free',
        AiProvider.gemini => 'gemini-2.5-flash',
        AiProvider.groq => 'llama-3.3-70b-versatile',
        AiProvider.openAi => 'gpt-4o-mini',
        AiProvider.anthropic => 'claude-3-5-haiku-latest',
        AiProvider.ollama => 'llama3.2:3b',
        AiProvider.custom => 'gpt-4o-mini',
      };

  String get defaultBaseUrl => switch (this) {
        AiProvider.openRouter => 'https://openrouter.ai/api/v1',
        AiProvider.gemini => 'https://generativelanguage.googleapis.com/v1beta',
        AiProvider.groq => 'https://api.groq.com/openai/v1',
        AiProvider.openAi => 'https://api.openai.com/v1',
        AiProvider.anthropic => 'https://api.anthropic.com/v1',
        AiProvider.ollama => 'http://127.0.0.1:11434/v1',
        AiProvider.custom => 'https://api.openai.com/v1',
      };

  bool get requiresApiKey => this != AiProvider.ollama;

  bool get isOpenAiCompatible =>
      this == AiProvider.openRouter ||
      this == AiProvider.groq ||
      this == AiProvider.openAi ||
      this == AiProvider.ollama ||
      this == AiProvider.custom;

  List<String> get suggestedModels => switch (this) {
        AiProvider.openRouter => const [
            'google/gemma-4-31b-it:free',
            'meta-llama/llama-3.3-70b-instruct:free',
            'qwen/qwen-2.5-72b-instruct:free',
            'deepseek/deepseek-r1:free',
          ],
        AiProvider.gemini => const [
            'gemini-2.5-flash',
            'gemini-flash-latest',
            'gemini-2.5-pro',
            'gemini-2.0-flash',
            'gemini-1.5-flash',
          ],
        AiProvider.groq => const [
            'llama-3.3-70b-versatile',
            'llama-3.1-8b-instant',
            'mixtral-8x7b-32768',
            'gemma2-9b-it',
          ],
        AiProvider.openAi => const [
            'gpt-4o-mini',
            'gpt-4o',
            'gpt-4.1-mini',
          ],
        AiProvider.anthropic => const [
            'claude-3-5-haiku-latest',
            'claude-sonnet-4-20250514',
            'claude-3-7-sonnet-latest',
          ],
        AiProvider.ollama => const [
            'llama3.2:3b',
            'qwen3.5:2b',
            'qwen3.5:4b',
            'qwen3.5:9b',
            'gemma3:4b',
          ],
        AiProvider.custom => const [
            'gpt-4o-mini',
            'llama-3.3-70b-versatile',
            'qwen2.5-72b-instruct',
          ],
      };

  List<String> get geminiFallbackOrder => const [
        'gemini-2.5-flash',
        'gemini-flash-latest',
        'gemini-2.0-flash',
        'gemini-1.5-flash',
      ];
}
