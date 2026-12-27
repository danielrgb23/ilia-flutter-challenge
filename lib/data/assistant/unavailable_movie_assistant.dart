import '../../core/errors/app_failure.dart';
import '../../domain/assistant/movie_assistant.dart';

/// Ocupa o lugar do Gemini quando a configuração impede o uso, para que o app
/// abra normalmente e a tela explique o que falta.
class UnavailableMovieAssistant implements MovieAssistant {
  const UnavailableMovieAssistant(this.reason);

  final String reason;

  @override
  AssistantMode get mode => AssistantMode.gemini;

  @override
  Future<AssistantAnswer> recommend(String request) async =>
      throw AppFailure(FailureKind.configuration, reason);
}
