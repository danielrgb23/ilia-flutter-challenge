import '../core/errors/app_failure.dart';
import '../domain/entities/genre.dart';
import '../domain/entities/movie.dart';

/// Conversão do JSON de filme (formato do TMDB, também usado nos dados de
/// demonstração). Campos opcionais podem faltar ou vir nulos; sem `id` ou
/// título o item é inválido.
Movie movieFromJson(Map<String, Object?> json) {
  final id = json['id'];
  final title = json['title'];
  if (id is! int || title is! String || title.isEmpty) {
    throw const AppFailure(FailureKind.invalidResponse);
  }
  return Movie(
    id: id,
    title: title,
    overview: _string(json['overview']) ?? '',
    posterPath: _string(json['poster_path']),
    backdropPath: _string(json['backdrop_path']),
    releaseDate: DateTime.tryParse(_string(json['release_date']) ?? ''),
    // A API envia nota inteira (8) ou decimal (7.9) conforme o filme.
    voteAverage: _number(json['vote_average'])?.toDouble() ?? 0,
    voteCount: _number(json['vote_count'])?.round() ?? 0,
    genres: _genres(json),
  );
}

MoviePage moviePageFromJson(Object? json) {
  if (json case {
    'page': final int page,
    'total_pages': final int totalPages,
    'results': final List<Object?> results,
  }) {
    return MoviePage(
      movies: [
        for (final item in results)
          if (item is Map<String, Object?> && _isValid(item))
            movieFromJson(item),
      ],
      page: page,
      totalPages: totalPages,
    );
  }
  throw const AppFailure(FailureKind.invalidResponse);
}

MovieDetails movieDetailsFromJson(Object? json) {
  if (json is! Map<String, Object?>) {
    throw const AppFailure(FailureKind.invalidResponse);
  }
  final runtime = _number(json['runtime'])?.round();
  return MovieDetails(
    movie: movieFromJson(json),
    runtimeMinutes: runtime == null || runtime <= 0 ? null : runtime,
    trailerYoutubeId: trailerFromJson(json['videos']),
  );
}

/// Primeiro trailer do YouTube, com preferência pelos oficiais.
String? trailerFromJson(Object? json) {
  if (json case {'results': final List<Object?> results}) {
    String? fallback;
    for (final video in results) {
      if (video case {
        'site': 'YouTube',
        'type': 'Trailer',
        'key': final String key,
      } when key.isNotEmpty) {
        if (video case {'official': true}) return key;
        fallback ??= key;
      }
    }
    return fallback;
  }
  return null;
}

bool _isValid(Map<String, Object?> json) => switch (json) {
  {'id': int _, 'title': final String title} => title.isNotEmpty,
  _ => false,
};

/// As listas trazem `genre_ids`; os detalhes trazem `genres` com objetos.
List<Genre> _genres(Map<String, Object?> json) {
  final ids = switch (json) {
    {'genre_ids': final List<Object?> ids} => ids,
    {'genres': final List<Object?> genres} => [
      for (final genre in genres)
        if (genre case {'id': final int id}) id,
    ],
    _ => const <Object?>[],
  };
  return [for (final id in ids.whereType<int>()) ?Genre.fromId(id)];
}

String? _string(Object? value) =>
    value is String && value.isNotEmpty ? value : null;

num? _number(Object? value) => value is num ? value : null;
