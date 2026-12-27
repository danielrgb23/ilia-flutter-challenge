import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/assistant/llm_session.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:cine_catalogo/domain/entities/movie.dart';
import 'package:cine_catalogo/domain/entities/movie_category.dart';
import 'package:cine_catalogo/domain/entities/movie_filter.dart';
import 'package:cine_catalogo/domain/repositories/movie_repository.dart';

Movie fakeMovie(int id, {List<Genre> genres = const [Genre.comedy]}) => Movie(
  id: id,
  title: 'Filme $id',
  releaseDate: DateTime(1995, 3, 10),
  voteAverage: 7.5,
  voteCount: 10,
  genres: genres,
);

/// Repositório em memória: cada elemento de [pages] é uma página.
class FakeMovieRepository implements MovieRepository {
  FakeMovieRepository({this.pages = const []});

  List<List<Movie>> pages;

  /// Quando definida, a próxima chamada falha com ela.
  AppFailure? nextFailure;

  final List<String> calls = [];
  MovieFilter? lastFilter;

  MoviePage _page(int page) {
    if (nextFailure case final failure?) {
      nextFailure = null;
      throw failure;
    }
    return MoviePage(
      movies: page <= pages.length ? pages[page - 1] : const [],
      page: page,
      totalPages: pages.length,
    );
  }

  @override
  Future<MoviePage> fetchCategory(
    MovieCategory category, {
    int page = 1,
  }) async {
    calls.add('${category.name}:$page');
    return _page(page);
  }

  @override
  Future<MoviePage> search(String query, {int page = 1}) async {
    calls.add('search:$query:$page');
    return _page(page);
  }

  @override
  Future<MoviePage> discover(MovieFilter filter, {int page = 1}) async {
    calls.add('discover:$page');
    lastFilter = filter;
    return _page(page);
  }

  @override
  Future<MovieDetails> fetchDetails(int id) async {
    calls.add('details:$id');
    _page(1);
    for (final movie in pages.expand((page) => page)) {
      if (movie.id == id) return MovieDetails(movie: movie, runtimeMinutes: 95);
    }
    throw const AppFailure(FailureKind.notFound);
  }
}

/// Modelo roteirizado: devolve uma lista de chamadas por turno.
class FakeLlmSession implements LlmSession {
  FakeLlmSession(this.script, {this.failure});

  final List<List<LlmToolCall>> script;

  /// Lançada quando o roteiro acaba.
  final AppFailure? failure;

  final List<List<LlmToolResult>> received = [];
  int _turn = 0;

  List<LlmToolCall> _next() {
    if (_turn < script.length) return script[_turn++];
    if (failure case final failure?) throw failure;
    return script.last;
  }

  @override
  Future<List<LlmToolCall>> start(String request) async => _next();

  @override
  Future<List<LlmToolCall>> sendResults(List<LlmToolResult> results) async {
    received.add(results);
    return _next();
  }
}
