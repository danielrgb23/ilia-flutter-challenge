import '../../core/errors/app_failure.dart';
import '../entities/genre.dart';
import '../entities/movie.dart';
import '../entities/movie_filter.dart';
import '../repositories/movie_repository.dart';
import 'movie_assistant.dart';

/// Ferramentas que o assistente pode usar sobre o catálogo.
///
/// É a única porta de acesso aos filmes, tanto para o modelo quanto para o
/// interpretador local. Os argumentos chegam sem tipo (podem vir de um modelo)
/// e são validados aqui; argumento inválido vira um resultado com `error`, para
/// que quem chamou possa se corrigir. Falhas do catálogo são propagadas.
///
/// Guarda os filmes devolvidos em [seenMovies]: use uma instância por pedido.
class MovieToolbox {
  MovieToolbox(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  static const discover = 'discover_movies';
  static const search = 'search_movies';
  static const details = 'get_movie_details';

  static const maxResults = 10;

  final MovieRepository _repository;
  final DateTime Function() _clock;
  final Map<int, Movie> _seen = {};
  final List<ToolUsage> _usages = [];

  Map<int, Movie> get seenMovies => Map.unmodifiable(_seen);
  List<ToolUsage> get usages => List.unmodifiable(_usages);

  Future<Map<String, Object?>> call(
    String tool,
    Map<String, Object?> args,
  ) async {
    try {
      return switch (tool) {
        discover => await _discover(args),
        search => await _search(args),
        details => await _details(args),
        _ => _error('Ferramenta desconhecida: $tool'),
      };
    } on _InvalidArgument catch (error) {
      return _error(error.message);
    }
  }

  Future<Map<String, Object?>> _discover(Map<String, Object?> args) async {
    final filter = MovieFilter(
      genres: _genres(args, 'genres'),
      matchAnyGenre: args['match_any_genre'] == true,
      excludedGenres: _genres(args, 'excluded_genres'),
      minYear: _int(args, 'min_year', min: 1870, max: 2200),
      maxYear: _int(args, 'max_year', min: 1870, max: 2200),
      minRuntime: _int(args, 'min_runtime_minutes', min: 1, max: 1000),
      maxRuntime: _int(args, 'max_runtime_minutes', min: 1, max: 1000),
      minRating: _number(args, 'min_rating', min: 0, max: 10),
      // A pergunta é o que assistir hoje: estreias futuras não servem.
      releasedUntil: _clock(),
    );
    final page = await _repository.discover(filter);
    return _movies(discover, describeFilter(filter), page.movies);
  }

  Future<Map<String, Object?>> _search(Map<String, Object?> args) async {
    final query = args['query'];
    if (query is! String || query.trim().isEmpty) {
      throw const _InvalidArgument('query deve ser um texto não vazio');
    }
    final page = await _repository.search(query.trim());
    return _movies(search, '"${query.trim()}"', page.movies);
  }

  Future<Map<String, Object?>> _details(Map<String, Object?> args) async {
    final id = _int(args, 'movie_id', min: 1, max: 2147483647);
    if (id == null) throw const _InvalidArgument('movie_id é obrigatório');
    // Só detalha o que já apareceu: impede acertar um filme com id inventado.
    if (!_seen.containsKey(id)) {
      return _error('Filme $id não apareceu em nenhuma busca deste pedido');
    }
    try {
      final result = await _repository.fetchDetails(id);
      _usages.add(ToolUsage(tool: details, summary: result.movie.title));
      return {
        ..._toJson(result.movie),
        'runtime_minutes': result.runtimeMinutes,
        'overview': result.movie.overview,
      };
    } on AppFailure catch (failure) {
      if (failure.kind == FailureKind.notFound) return _error(failure.message);
      rethrow;
    }
  }

  Map<String, Object?> _movies(
    String tool,
    String description,
    List<Movie> movies,
  ) {
    final selected = movies.take(maxResults).toList();
    for (final movie in selected) {
      _seen[movie.id] = movie;
    }
    final count = selected.length;
    _usages.add(
      ToolUsage(
        tool: tool,
        summary: '$description: $count ${count == 1 ? 'filme' : 'filmes'}',
      ),
    );
    return {'movies': selected.map(_toJson).toList()};
  }

  Map<String, Object?> _toJson(Movie movie) => {
    'id': movie.id,
    'title': movie.title,
    'year': movie.year,
    'rating': movie.voteAverage,
    'genres': [for (final genre in movie.genres) genre.name],
  };

  Map<String, Object?> _error(String message) => {'error': message};

  Set<Genre> _genres(Map<String, Object?> args, String key) {
    final value = args[key];
    if (value == null) return const {};
    if (value is! List<Object?>) {
      throw _InvalidArgument('$key deve ser uma lista');
    }
    return {
      for (final name in value)
        (name is String ? Genre.fromName(name) : null) ??
            (throw _InvalidArgument('Gênero desconhecido em $key: $name')),
    };
  }

  int? _int(
    Map<String, Object?> args,
    String key, {
    required int min,
    required int max,
  }) => _number(args, key, min: min, max: max)?.round();

  double? _number(
    Map<String, Object?> args,
    String key, {
    required num min,
    required num max,
  }) {
    final value = args[key];
    if (value == null) return null;
    if (value is! num || !value.isFinite || value < min || value > max) {
      throw _InvalidArgument('$key deve ser um número entre $min e $max');
    }
    return value.toDouble();
  }

  static String describeFilter(MovieFilter filter) {
    final parts = [
      if (filter.genres.isNotEmpty)
        filter.genres
            .map((genre) => genre.label)
            .join(filter.matchAnyGenre ? ' ou ' : ' + '),
      if (filter.excludedGenres.isNotEmpty)
        'sem ${filter.excludedGenres.map((genre) => genre.label).join(', ')}',
      if (filter.minYear != null && filter.minYear == filter.maxYear)
        'de ${filter.minYear}'
      else if (filter.minYear != null && filter.maxYear != null)
        'de ${filter.minYear} a ${filter.maxYear}'
      else if (filter.minYear != null)
        'a partir de ${filter.minYear}'
      else if (filter.maxYear != null)
        'até ${filter.maxYear}',
      if (filter.minRuntime != null) 'no mínimo ${filter.minRuntime} min',
      if (filter.maxRuntime != null) 'no máximo ${filter.maxRuntime} min',
      if (filter.minRating != null)
        'nota mínima ${filter.minRating!.toStringAsFixed(1)}',
    ];
    return parts.isEmpty ? 'sem filtros' : parts.join(', ');
  }
}

class _InvalidArgument implements Exception {
  const _InvalidArgument(this.message);

  final String message;
}
