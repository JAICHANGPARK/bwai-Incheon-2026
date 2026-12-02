class EnvConfig {
  const EnvConfig({
    required this.geminiApiKey,
    this.modelName = 'models/gemini-4-hydrogen',
  });

  factory EnvConfig.fromEnvironment() {
    return const EnvConfig(
      geminiApiKey: String.fromEnvironment('GEMINI_API_KEY'),
      modelName: String.fromEnvironment(
        'GEMINI_MODEL',
        defaultValue: 'models/gemini-4-hydrogen',
      ),
    );
  }

  final String geminiApiKey;
  final String modelName;

  bool get hasApiKey => geminiApiKey.trim().isNotEmpty;
}
