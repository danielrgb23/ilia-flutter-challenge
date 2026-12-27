import 'dart:convert';
import 'dart:typed_data';

import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/tmdb/tmdb_movie_repository.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:cine_catalogo/domain/entities/movie_category.dart';
import 'package:cine_catalogo/domain/entities/movie_filter.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.respond);

  final ResponseBody Function(RequestOptions options) respond;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Object? body, [int status = 200]) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

Map<String, Object?> _page(List<Object?> results, {int totalPages = 3}) => {
  'page': 1,
  'total_pages': totalPages,
  'results': results,
};

(TmdbMovieRepository, _FakeAdapter) _build(
  ResponseBody Function(RequestOptions options) respond,
) {
  final adapter = _FakeAdapter(respond);
  final dio = TmdbMovieRepository.createClient('token-de-teste')
    ..httpClientAdapter = adapter;
  return (TmdbMovieRepository(dio), adapter);
}

Matcher _failsWith(FailureKind kind) =>
    throwsA(isA<AppFailure>().having((f) => f.kind, 'kind', kind));

void main() {
  const paths = {
    MovieCategory.nowPlaying: '/3/movie/now_playing',
    MovieCategory.popular: '/3/movie/popular',
    MovieCategory.topRated: '/3/movie/top_rated',
    MovieCategory.upcoming: '/3/movie/upcoming',
  };
  for (final MapEntry(key: category, value: path) in paths.entries) {
    test('${category.name} consulta $path com página e idioma', () async {
      final (repository, adapter) = _build((_) => _json(_page([])));

      await repository.fetchCategory(category, page: 2);

      final uri = adapter.requests.single.uri;
      expect(uri.path, path);
      expect(uri.queryParameters, {'language': 'pt-BR', 'page': '2'});
    });
  }

  test('envia o token no cabeçalho e nunca na URL', () async {
    final (repository, adapter) = _build((_) => _json(_page([])));

    await repository.search('gato');

    final request = adapter.requests.single;
    expect(request.headers['Authorization'], 'Bearer token-de-teste');
    expect(request.uri.toString(), isNot(contains('token-de-teste')));
  });

  test('aceita nota inteira, campos nulos e ignora itens inválidos', () async {
    final (repository, _) = _build(
      (_) => _json(
        _page([
          {
            'id': 1,
            'title': 'Completo',
            'vote_average': 8,
            'vote_count': 12,
            'overview': null,
            'poster_path': null,
            'release_date': '',
            'genre_ids': [35, 123456],
          },
          {'title': 'Sem id'},
          'lixo',
        ]),
      ),
    );

    final page = await repository.fetchCategory(MovieCategory.popular);

    final movie = page.movies.single;
    expect(movie.voteAverage, 8.0);
    expect(movie.overview, '');
    expect(movie.posterPath, isNull);
    expect(movie.releaseDate, isNull);
    expect(movie.genres, [Genre.comedy]);
    expect(page.hasMore, isTrue);
  });

  test('limita o total de páginas ao máximo aceito pela API', () async {
    final (repository, _) = _build((_) => _json(_page([], totalPages: 40000)));

    final page = await repository.fetchCategory(MovieCategory.popular);

    expect(page.totalPages, 500);
  });

  test('traduz o filtro para os parâmetros de discover', () async {
    final (repository, adapter) = _build((_) => _json(_page([])));

    await repository.discover(
      MovieFilter(
        genres: const {Genre.comedy, Genre.romance},
        excludedGenres: const {Genre.horror},
        minYear: 1990,
        maxYear: 1999,
        maxRuntime: 120,
        minRating: 7,
        releasedUntil: DateTime(2026, 12, 27),
      ),
    );

    final query = adapter.requests.single.uri.queryParameters;
    expect(query['with_genres'], '35,10749');
    expect(query['without_genres'], '27');
    expect(query['primary_release_date.gte'], '1990-01-01');
    expect(query['primary_release_date.lte'], '1999-12-31');
    expect(query['with_runtime.gte'], '1');
    expect(query['with_runtime.lte'], '120');
    expect(query['vote_average.gte'], '7.0');
    expect(query['vote_count.gte'], '200');
  });

  test('discover com "qualquer gênero" e limite de estreia', () async {
    final (repository, adapter) = _build((_) => _json(_page([])));

    await repository.discover(
      MovieFilter(
        genres: const {Genre.comedy, Genre.romance},
        matchAnyGenre: true,
        maxYear: 2030,
        releasedUntil: DateTime(2026, 12, 27),
      ),
    );

    final query = adapter.requests.single.uri.queryParameters;
    expect(query['with_genres'], '35|10749');
    expect(query['primary_release_date.lte'], '2026-12-27');
  });

  test('discover nunca devolve um gênero recusado', () async {
    final (repository, _) = _build(
      (_) => _json(
        _page([
          {
            'id': 1,
            'title': 'Com terror',
            'genre_ids': [53, 27],
          },
          {
            'id': 2,
            'title': 'Sem terror',
            'genre_ids': [53],
          },
        ]),
      ),
    );

    final page = await repository.discover(
      const MovieFilter(excludedGenres: {Genre.horror, Genre.war}),
    );

    expect(page.movies.single.title, 'Sem terror');
  });

  group('detalhes', () {
    Map<String, Object?> details(List<Object?> videos) => {
      'id': 7,
      'title': 'Sete',
      'runtime': 0,
      'genres': [
        {'id': 18, 'name': 'Drama'},
      ],
      'videos': {'results': videos},
    };

    test('prefere o trailer oficial do YouTube', () async {
      final (repository, adapter) = _build(
        (_) => _json(
          details([
            {'site': 'Vimeo', 'type': 'Trailer', 'key': 'vimeo'},
            {'site': 'YouTube', 'type': 'Teaser', 'key': 'teaser'},
            {'site': 'YouTube', 'type': 'Trailer', 'key': 'fa'},
            {
              'site': 'YouTube',
              'type': 'Trailer',
              'key': 'oficial',
              'official': true,
            },
          ]),
        ),
      );

      final result = await repository.fetchDetails(7);

      expect(result.trailerYoutubeId, 'oficial');
      expect(result.runtimeMinutes, isNull, reason: 'zero = não informado');
      expect(result.movie.genres, [Genre.drama]);
      expect(adapter.requests, hasLength(1));
    });

    test('sem trailer em português, busca em inglês', () async {
      final (repository, adapter) = _build(
        (options) => options.uri.path.endsWith('/videos')
            ? _json({
                'results': [
                  {'site': 'YouTube', 'type': 'Trailer', 'key': 'en'},
                ],
              })
            : _json(details([])),
      );

      final result = await repository.fetchDetails(7);

      expect(result.trailerYoutubeId, 'en');
      expect(adapter.requests.last.uri.queryParameters['language'], 'en-US');
    });

    test('falha na busca do trailer não derruba os detalhes', () async {
      final (repository, _) = _build(
        (options) => options.uri.path.endsWith('/videos')
            ? _json({}, 500)
            : _json(details([])),
      );

      final result = await repository.fetchDetails(7);

      expect(result.movie.title, 'Sete');
      expect(result.trailerYoutubeId, isNull);
    });
  });

  group('erros', () {
    const statuses = {
      401: FailureKind.unauthorized,
      404: FailureKind.notFound,
      429: FailureKind.rateLimited,
      503: FailureKind.server,
    };
    for (final MapEntry(key: status, value: kind) in statuses.entries) {
      test('HTTP $status vira ${kind.name}', () async {
        final (repository, _) = _build((_) => _json({}, status));
        await expectLater(repository.fetchDetails(1), _failsWith(kind));
      });
    }

    test('sem resposta vira network', () async {
      final (repository, _) = _build(
        (options) => throw DioException.connectionError(
          requestOptions: options,
          reason: 'offline',
        ),
      );
      await expectLater(
        repository.fetchCategory(MovieCategory.popular),
        _failsWith(FailureKind.network),
      );
    });

    test('corpo fora do formato vira invalidResponse', () async {
      final (repository, _) = _build((_) => _json({'results': 'nada'}));
      await expectLater(
        repository.fetchCategory(MovieCategory.popular),
        _failsWith(FailureKind.invalidResponse),
      );
    });
  });
}
