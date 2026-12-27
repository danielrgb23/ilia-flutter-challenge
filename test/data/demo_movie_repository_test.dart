import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/demo/demo_movie_repository.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:cine_catalogo/domain/entities/movie.dart';
import 'package:cine_catalogo/domain/entities/movie_category.dart';
import 'package:cine_catalogo/domain/entities/movie_filter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DemoMovieRepository repository;

  setUp(() => repository = DemoMovieRepository());

  Future<List<Movie>> allPages(
    Future<MoviePage> Function(int page) fetch,
  ) async {
    final movies = <Movie>[];
    var page = 1;
    MoviePage result;
    do {
      result = await fetch(page++);
      movies.addAll(result.movies);
    } while (result.hasMore);
    return movies;
  }

  for (final category in MovieCategory.values) {
    test('${category.name} pagina sem repetir e sem imagens', () async {
      final movies = await allPages(
        (page) => repository.fetchCategory(category, page: page),
      );

      expect(movies.length, greaterThan(DemoMovieRepository.pageSize));
      expect(movies.map((m) => m.id).toSet(), hasLength(movies.length));
      expect(movies.every((m) => m.posterPath == null), isTrue);
      expect(movies.every((m) => m.genres.isNotEmpty), isTrue);
      expect(movies.every((m) => m.overview.isNotEmpty), isTrue);
    });
  }

  test('mais bem avaliados vêm em ordem de nota', () async {
    final movies = await allPages(
      (page) => repository.fetchCategory(MovieCategory.topRated, page: page),
    );
    final ratings = [for (final movie in movies) movie.voteAverage];
    expect(ratings, [...ratings]..sort((a, b) => b.compareTo(a)));
  });

  test('busca ignora acentos e maiúsculas', () async {
    final page = await repository.search('ULTIMO bonde');
    expect(page.movies.single.title, 'O Último Bonde para Santa Clara');
  });

  test('discover respeita todos os critérios', () async {
    const filter = MovieFilter(
      genres: {Genre.comedy},
      excludedGenres: {Genre.family},
      minYear: 1990,
      maxYear: 1999,
      maxRuntime: 100,
      minRating: 7,
    );

    final movies = await allPages((p) => repository.discover(filter, page: p));

    expect(movies, isNotEmpty);
    for (final movie in movies) {
      final details = await repository.fetchDetails(movie.id);
      expect(movie.genres, contains(Genre.comedy));
      expect(movie.genres, isNot(contains(Genre.family)));
      expect(movie.year, inInclusiveRange(1990, 1999));
      expect(details.runtimeMinutes, lessThanOrEqualTo(100));
      expect(movie.voteAverage, greaterThanOrEqualTo(7));
    }
  });

  test('discover deixa de fora o que ainda não estreou', () async {
    final today = DateTime(2026, 12, 27);
    final movies = await allPages(
      (p) => repository.discover(MovieFilter(releasedUntil: today), page: p),
    );
    expect(movies.any((m) => m.releaseDate!.isAfter(today)), isFalse);
  });

  test('id desconhecido vira notFound', () async {
    await expectLater(
      repository.fetchDetails(1),
      throwsA(const AppFailure(FailureKind.notFound)),
    );
  });
}
