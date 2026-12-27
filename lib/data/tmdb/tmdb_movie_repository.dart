import 'package:dio/dio.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/movie_category.dart';
import '../../domain/entities/movie_filter.dart';
import '../../domain/repositories/movie_repository.dart';
import '../movie_json.dart';

class TmdbMovieRepository implements MovieRepository {
  TmdbMovieRepository(this._dio);

  /// Cliente HTTP configurado para a API. O token vai no cabeçalho, e não na
  /// URL, para não aparecer em logs de requisição.
  static Dio createClient(String token) => Dio(
    BaseOptions(
      baseUrl: 'https://api.themoviedb.org/3',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Authorization': 'Bearer $token'},
      queryParameters: {'language': 'pt-BR'},
    ),
  );

  /// O TMDB recusa páginas acima deste limite, mesmo informando mais.
  static const _maxPage = 500;

  /// Evita que filmes com meia dúzia de votos dominem os filtros por nota.
  static const _minVotesForRating = 200;

  final Dio _dio;

  @override
  Future<MoviePage> fetchCategory(MovieCategory category, {int page = 1}) =>
      _getPage(switch (category) {
        MovieCategory.nowPlaying => '/movie/now_playing',
        MovieCategory.popular => '/movie/popular',
        MovieCategory.topRated => '/movie/top_rated',
        MovieCategory.upcoming => '/movie/upcoming',
      }, page);

  @override
  Future<MoviePage> search(String query, {int page = 1}) =>
      _getPage('/search/movie', page, {'query': query});

  @override
  Future<MoviePage> discover(MovieFilter filter, {int page = 1}) async {
    final genreSeparator = filter.matchAnyGenre ? '|' : ',';
    final result = await _getPage('/discover/movie', page, {
      'sort_by': 'popularity.desc',
      if (filter.genres.isNotEmpty)
        'with_genres': filter.genres.map((g) => g.id).join(genreSeparator),
      if (filter.excludedGenres.isNotEmpty)
        'without_genres': filter.excludedGenres.map((g) => g.id).join(','),
      if (filter.minYear case final year?)
        'primary_release_date.gte': '$year-01-01',
      'primary_release_date.lte': ?_latestRelease(filter),
      // Duração zero significa "não informada": fora quando há limite máximo.
      if (filter.minRuntime != null || filter.maxRuntime != null)
        'with_runtime.gte': filter.minRuntime ?? 1,
      'with_runtime.lte': ?filter.maxRuntime,
      if (filter.minRating case final rating?) ...{
        'vote_average.gte': rating,
        'vote_count.gte': _minVotesForRating,
      },
    });
    // A documentação não define como `without_genres` combina vários gêneros;
    // conferir aqui garante que nenhum gênero recusado passe.
    return MoviePage(
      movies: [
        for (final movie in result.movies)
          if (!movie.genres.any(filter.excludedGenres.contains)) movie,
      ],
      page: result.page,
      totalPages: result.totalPages,
    );
  }

  /// Data limite em `aaaa-mm-dd`: o que vier primeiro entre o fim do ano
  /// pedido e [MovieFilter.releasedUntil].
  static String? _latestRelease(MovieFilter filter) {
    final endOfYear = filter.maxYear == null ? null : '${filter.maxYear}-12-31';
    final until = filter.releasedUntil?.toIso8601String().substring(0, 10);
    if (endOfYear == null || until == null) return endOfYear ?? until;
    return endOfYear.compareTo(until) < 0 ? endOfYear : until;
  }

  @override
  Future<MovieDetails> fetchDetails(int id) async {
    final json = await _get('/movie/$id', {'append_to_response': 'videos'});
    final details = movieDetailsFromJson(json);
    if (details.trailerYoutubeId != null) return details;
    return MovieDetails(
      movie: details.movie,
      runtimeMinutes: details.runtimeMinutes,
      trailerYoutubeId: await _fetchEnglishTrailer(id),
    );
  }

  /// Muitos filmes não têm trailer em português. O trailer é um complemento:
  /// se esta busca falhar, os detalhes continuam disponíveis.
  Future<String?> _fetchEnglishTrailer(int id) async {
    try {
      return trailerFromJson(
        await _get('/movie/$id/videos', {'language': 'en-US'}),
      );
    } on AppFailure {
      return null;
    }
  }

  Future<MoviePage> _getPage(
    String path,
    int page, [
    Map<String, Object?> query = const {},
  ]) async {
    final result = moviePageFromJson(
      await _get(path, {...query, 'page': page}),
    );
    return result.totalPages <= _maxPage
        ? result
        : MoviePage(
            movies: result.movies,
            page: result.page,
            totalPages: _maxPage,
          );
  }

  Future<Object?> _get(String path, Map<String, Object?> query) async {
    try {
      final response = await _dio.get<Object?>(path, queryParameters: query);
      return response.data;
    } on DioException catch (error) {
      throw AppFailure(_kindOf(error));
    }
  }

  static FailureKind _kindOf(DioException error) {
    final status = error.response?.statusCode;
    return switch (status) {
      // Sem resposta: queda de rede, tempo esgotado ou corpo ilegível.
      null when error.error is FormatException => FailureKind.invalidResponse,
      null => FailureKind.network,
      401 || 403 => FailureKind.unauthorized,
      404 => FailureKind.notFound,
      429 => FailureKind.rateLimited,
      >= 500 => FailureKind.server,
      _ => FailureKind.unknown,
    };
  }
}
