/// Configuração lida em tempo de compilação via `--dart-define`.
///
/// Nenhum valor sensível fica no código: sem `TMDB_TOKEN` o app usa o catálogo
/// de demonstração e, sem `AI_PROVIDER`, usa o interpretador local.
class AppConfig {
  const AppConfig({
    this.tmdbToken = '',
    this.aiProvider = 'demo',
    this.aiAllowTmdb = false,
    this.geminiModel = defaultGeminiModel,
    this.firebaseApiKey = '',
    this.firebaseAppId = '',
    this.firebaseProjectId = '',
    this.firebaseMessagingSenderId = '',
  });

  const AppConfig.fromEnvironment()
    : this(
        tmdbToken: const String.fromEnvironment('TMDB_TOKEN'),
        aiProvider: const String.fromEnvironment(
          'AI_PROVIDER',
          defaultValue: 'demo',
        ),
        aiAllowTmdb: const bool.fromEnvironment('AI_ALLOW_TMDB'),
        geminiModel: const String.fromEnvironment(
          'GEMINI_MODEL',
          defaultValue: defaultGeminiModel,
        ),
        firebaseApiKey: const String.fromEnvironment('FIREBASE_API_KEY'),
        firebaseAppId: const String.fromEnvironment('FIREBASE_APP_ID'),
        firebaseProjectId: const String.fromEnvironment('FIREBASE_PROJECT_ID'),
        firebaseMessagingSenderId: const String.fromEnvironment(
          'FIREBASE_MESSAGING_SENDER_ID',
        ),
      );

  static const appTitle = 'Cine Catálogo';
  static const defaultGeminiModel = 'gemini-3.8-flash';

  /// Token de leitura da API do TMDB (enviado no cabeçalho `Authorization`).
  final String tmdbToken;

  /// `demo` (padrão) ou `gemini`.
  final String aiProvider;

  /// Libera o envio de dados do TMDB ao Gemini. Veja `docs/adr/0003`.
  final bool aiAllowTmdb;

  final String geminiModel;
  final String firebaseApiKey;
  final String firebaseAppId;
  final String firebaseProjectId;
  final String firebaseMessagingSenderId;

  bool get usesDemoCatalog => tmdbToken.trim().isEmpty;

  /// Nomes das variáveis do Firebase que faltam para o modo `gemini`.
  List<String> get missingFirebaseKeys => [
    if (firebaseApiKey.isEmpty) 'FIREBASE_API_KEY',
    if (firebaseAppId.isEmpty) 'FIREBASE_APP_ID',
    if (firebaseProjectId.isEmpty) 'FIREBASE_PROJECT_ID',
    if (firebaseMessagingSenderId.isEmpty) 'FIREBASE_MESSAGING_SENDER_ID',
  ];
}
