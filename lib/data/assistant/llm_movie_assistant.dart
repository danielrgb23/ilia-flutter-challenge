import '../../core/errors/app_failure.dart';
import '../../domain/assistant/movie_assistant.dart';
import '../../domain/assistant/movie_toolbox.dart';
import '../../domain/entities/movie.dart';
import '../../domain/repositories/movie_repository.dart';
import 'llm_session.dart';

/// Conduz a conversa entre o modelo e as ferramentas do catálogo.
///
/// O modelo encerra chamando [recommendTool]. A lista passa por validação:
/// só entram filmes devolvidos pelas ferramentas neste mesmo pedido, e os
/// dados exibidos vêm do catálogo, nunca do texto do modelo.
class LlmMovieAssistant implements MovieAssistant {
  LlmMovieAssistant(this._repository, this._createSession);

  static const recommendTool = 'recommend_movies';
  static const maxTurns = 6;
  static const _maxRecommendations = 5;
  static const _maxReasonLength = 200;

  final MovieRepository _repository;
  final Future<LlmSession> Function() _createSession;

  @override
  AssistantMode get mode => AssistantMode.gemini;

  @override
  Future<AssistantAnswer> recommend(String request) async {
    final toolbox = MovieToolbox(_repository);
    final session = await _createSession();
    var discarded = 0;
    var calls = await session.start(request);

    for (var turn = 0; turn < maxTurns; turn++) {
      // O modelo é obrigado a chamar ferramentas; texto solto não serve.
      if (calls.isEmpty) break;

      final results = <LlmToolResult>[];
      AssistantAnswer? answer;
      for (final call in calls) {
        if (call.name != recommendTool) {
          final result = await toolbox.call(call.name, call.args);
          results.add(LlmToolResult(call: call, result: result));
          continue;
        }
        final parsed = _parse(call.args, toolbox.seenMovies);
        discarded += parsed?.discarded ?? 0;
        if (parsed != null &&
            (parsed.items.isNotEmpty || parsed.discarded == 0)) {
          answer ??= AssistantAnswer(
            recommendations: parsed.items,
            message: parsed.message,
            toolUsages: toolbox.usages,
            discardedCount: discarded,
          );
        }
        results.add(
          LlmToolResult(
            call: call,
            result: {
              'error': parsed == null
                  ? 'Formato inválido: envie recommendations com movie_id e reason'
                  : 'Use apenas movie_id devolvidos pelas ferramentas',
            },
          ),
        );
      }
      if (answer != null) return answer;
      if (turn < maxTurns - 1) calls = await session.sendResults(results);
    }
    throw const AppFailure(
      FailureKind.invalidResponse,
      'O modelo não devolveu recomendações válidas. Tente reformular o pedido.',
    );
  }

  /// Devolve `null` quando a estrutura não é a combinada.
  static _ParsedAnswer? _parse(
    Map<String, Object?> args,
    Map<int, Movie> seenMovies,
  ) {
    final raw = args['recommendations'];
    if (raw is! List<Object?>) return null;

    final items = <int, Recommendation>{};
    var discarded = 0;
    for (final item in raw) {
      if (item case {
        'movie_id': final num id,
        'reason': final String reason,
      } when seenMovies.containsKey(id)) {
        final movie = seenMovies[id]!;
        items.putIfAbsent(
          movie.id,
          () => Recommendation(movie: movie, reason: _truncate(reason)),
        );
      } else {
        discarded++;
      }
    }
    final message = args['message'];
    return _ParsedAnswer(
      items: items.values.take(_maxRecommendations).toList(),
      discarded: discarded,
      message: message is String && message.trim().isNotEmpty
          ? _truncate(message)
          : 'Sugestões para o seu pedido.',
    );
  }

  static String _truncate(String text) {
    final clean = text.trim();
    return clean.length <= _maxReasonLength
        ? clean
        : '${clean.substring(0, _maxReasonLength - 1)}…';
  }
}

class _ParsedAnswer {
  const _ParsedAnswer({
    required this.items,
    required this.discarded,
    required this.message,
  });

  final List<Recommendation> items;
  final int discarded;
  final String message;
}
