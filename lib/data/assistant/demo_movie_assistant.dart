import '../../domain/assistant/movie_assistant.dart';
import '../../domain/assistant/movie_toolbox.dart';
import '../../domain/entities/movie.dart';
import '../../domain/repositories/movie_repository.dart';
import 'mood_parser.dart';

/// Assistente local do modo demonstração: sem rede, sem modelo e sem custo.
///
/// Traduz o pedido por regras ([MoodParser]) e consulta o catálogo pelas mesmas
/// ferramentas ([MovieToolbox]) que o modo `gemini` expõe ao modelo.
class DemoMovieAssistant implements MovieAssistant {
  DemoMovieAssistant(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const _maxRecommendations = 3;

  final MovieRepository _repository;
  final DateTime Function() _clock;

  @override
  AssistantMode get mode => AssistantMode.demo;

  @override
  Future<AssistantAnswer> recommend(String request) async {
    final toolbox = MovieToolbox(_repository, clock: _clock);
    final mood = MoodParser(clock: _clock).parse(request);
    final (ids, message) = await _findMovies(toolbox, mood);

    final recommendations = <Recommendation>[];
    for (final id in ids.take(_maxRecommendations)) {
      final details = await toolbox.call(MovieToolbox.details, {
        'movie_id': id,
      });
      final movie = toolbox.seenMovies[id];
      if (movie == null) continue;
      recommendations.add(
        Recommendation(
          movie: movie,
          reason: _reason(movie, details['runtime_minutes']),
        ),
      );
    }
    return AssistantAnswer(
      recommendations: recommendations,
      message: message,
      toolUsages: toolbox.usages,
    );
  }

  Future<(List<int>, String)> _findMovies(
    MovieToolbox toolbox,
    ParsedMood mood,
  ) async {
    if (mood.titleQuery case final title?) {
      final ids = _ids(
        await toolbox.call(MovieToolbox.search, {'query': title}),
      );
      return (
        ids,
        ids.isEmpty
            ? 'Não encontrei nenhum título com "$title".'
            : 'Encontrei estes títulos para "$title".',
      );
    }

    final args = _discoverArgs(mood);
    var ids = _ids(await toolbox.call(MovieToolbox.discover, args));
    if (ids.isNotEmpty) {
      return (
        ids,
        mood.isEmpty
            ? 'Não reconheci gênero, época ou duração no pedido. '
                  'Estes são os destaques do catálogo.'
            : 'Encontrei filmes que atendem ao que você pediu.',
      );
    }

    // Só o gênero é flexibilizado. Duração, época, nota e exclusões são
    // limites explícitos do usuário e nunca são ignorados.
    if (mood.genres.length > 1) {
      ids = _ids(
        await toolbox.call(MovieToolbox.discover, {
          ...args,
          'match_any_genre': true,
        }),
      );
      if (ids.isNotEmpty) {
        return (
          ids,
          'Nenhum filme reúne todos os gêneros pedidos. '
              'Estes têm pelo menos um deles.',
        );
      }
    }
    return (
      const <int>[],
      'Nenhum filme do catálogo atende a todos os critérios. '
          'Tente ampliar a época ou a duração.',
    );
  }

  static Map<String, Object?> _discoverArgs(ParsedMood mood) => {
    if (mood.genres.isNotEmpty)
      'genres': [for (final genre in mood.genres) genre.name],
    if (mood.excludedGenres.isNotEmpty)
      'excluded_genres': [for (final genre in mood.excludedGenres) genre.name],
    'min_year': ?mood.minYear,
    'max_year': ?mood.maxYear,
    'min_runtime_minutes': ?mood.minRuntime,
    'max_runtime_minutes': ?mood.maxRuntime,
    'min_rating': ?mood.minRating,
  };

  static List<int> _ids(Map<String, Object?> result) => switch (result) {
    {'movies': final List<Object?> movies} => [
      for (final movie in movies)
        if (movie case {'id': final int id}) id,
    ],
    _ => const [],
  };

  static String _reason(Movie movie, Object? runtime) => [
    if (movie.genres.isNotEmpty)
      movie.genres.map((genre) => genre.label).join(' e '),
    if (movie.year case final year?) 'de $year',
    if (runtime is int) '$runtime min',
    if (movie.voteAverage > 0) 'nota ${movie.voteAverage.toStringAsFixed(1)}',
  ].join(', ');
}
