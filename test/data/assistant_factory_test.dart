import 'package:cine_catalogo/core/config/app_config.dart';
import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/assistant/assistant_factory.dart';
import 'package:cine_catalogo/data/assistant/demo_movie_assistant.dart';
import 'package:cine_catalogo/data/assistant/llm_movie_assistant.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

AppConfig _gemini({
  String tmdbToken = '',
  bool allowTmdb = false,
  String projectId = 'projeto',
}) => AppConfig(
  aiProvider: 'gemini',
  tmdbToken: tmdbToken,
  aiAllowTmdb: allowTmdb,
  firebaseApiKey: 'chave',
  firebaseAppId: 'app',
  firebaseProjectId: projectId,
  firebaseMessagingSenderId: '1',
);

void main() {
  final repository = FakeMovieRepository();

  Future<void> expectConfigurationError(AppConfig config, String text) =>
      expectLater(
        createAssistant(config, repository).recommend('comédia'),
        throwsA(
          isA<AppFailure>()
              .having((f) => f.kind, 'kind', FailureKind.configuration)
              .having((f) => f.message, 'message', contains(text)),
        ),
      );

  test('o padrão é a demonstração local', () {
    expect(
      createAssistant(const AppConfig(), repository),
      isA<DemoMovieAssistant>(),
    );
  });

  test('gemini configurado usa o modelo', () {
    expect(createAssistant(_gemini(), repository), isA<LlmMovieAssistant>());
  });

  test('gemini sem Firebase explica o que falta', () async {
    await expectConfigurationError(
      _gemini(projectId: ''),
      'FIREBASE_PROJECT_ID',
    );
  });

  test('gemini com dados do TMDB exige liberação explícita', () async {
    await expectConfigurationError(_gemini(tmdbToken: 't'), 'AI_ALLOW_TMDB');
    expect(
      createAssistant(_gemini(tmdbToken: 't', allowTmdb: true), repository),
      isA<LlmMovieAssistant>(),
    );
  });

  test('provedor desconhecido vira erro claro', () async {
    await expectConfigurationError(const AppConfig(aiProvider: 'x'), '"x"');
  });
}
