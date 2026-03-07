class EnvConfig {
  const EnvConfig({
    required this.geminiApiKey,
    this.modelName = 'models/gemini-2.5-flash',
  });

  factory EnvConfig.fromEnvironment() {
    return const EnvConfig(
      geminiApiKey: String.fromEnvironment('GEMINI_API_KEY'),
      modelName: String.fromEnvironment(
        'GEMINI_MODEL',
        defaultValue: 'models/gemini-2.5-flash',
      ),
    );
  }

  final String geminiApiKey;
  final String modelName;

  bool get hasApiKey => geminiApiKey.trim().isNotEmpty;
}
