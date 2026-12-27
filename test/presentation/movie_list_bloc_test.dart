import 'package:bloc_test/bloc_test.dart';
import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/domain/entities/movie_category.dart';
import 'package:cine_catalogo/presentation/category/movie_list_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  const failure = AppFailure(FailureKind.network);
  late FakeMovieRepository repository;

  setUp(() {
    repository = FakeMovieRepository(
      pages: [
        [fakeMovie(1), fakeMovie(2)],
        [fakeMovie(2), fakeMovie(3)],
      ],
    );
  });

  final firstPage = MovieListState(
    status: MovieListStatus.success,
    movies: [fakeMovie(1), fakeMovie(2)],
    page: 1,
    hasMore: true,
  );
  final loadingMore = MovieListState(
    status: MovieListStatus.success,
    movies: firstPage.movies,
    page: 1,
    hasMore: true,
    isLoadingMore: true,
  );
  final complete = MovieListState(
    status: MovieListStatus.success,
    movies: [fakeMovie(1), fakeMovie(2), fakeMovie(3)],
    page: 2,
  );

  for (final category in MovieCategory.values) {
    blocTest<MovieListBloc, MovieListState>(
      '${category.name}: carrega a primeira página',
      build: () => MovieListBloc(repository, category),
      act: (bloc) => bloc.add(const MovieListRequested()),
      expect: () => [const MovieListState(), firstPage],
      verify: (_) => expect(repository.calls, ['${category.name}:1']),
    );
  }

  blocTest<MovieListBloc, MovieListState>(
    'junta a página seguinte sem repetir filmes e encerra',
    build: () => MovieListBloc(repository, MovieCategory.popular),
    seed: () => firstPage,
    act: (bloc) async {
      bloc.add(const MovieListNextPageRequested());
      await bloc.stream.firstWhere((state) => !state.hasMore);
      bloc.add(const MovieListNextPageRequested());
    },
    expect: () => [loadingMore, complete],
    verify: (_) => expect(repository.calls, ['popular:2']),
  );

  blocTest<MovieListBloc, MovieListState>(
    'ignora pedidos repetidos enquanto carrega',
    build: () => MovieListBloc(repository, MovieCategory.popular),
    seed: () => firstPage,
    act: (bloc) => bloc
      ..add(const MovieListNextPageRequested())
      ..add(const MovieListNextPageRequested()),
    expect: () => [loadingMore, complete],
    verify: (_) => expect(repository.calls, hasLength(1)),
  );

  blocTest<MovieListBloc, MovieListState>(
    'falha na primeira página',
    build: () => MovieListBloc(repository, MovieCategory.popular),
    setUp: () => repository.nextFailure = failure,
    act: (bloc) => bloc.add(const MovieListRequested()),
    expect: () => [
      const MovieListState(),
      const MovieListState(status: MovieListStatus.failure, failure: failure),
    ],
  );

  blocTest<MovieListBloc, MovieListState>(
    'falha na página seguinte mantém os filmes e permite repetir',
    build: () => MovieListBloc(repository, MovieCategory.popular),
    setUp: () => repository.nextFailure = failure,
    seed: () => firstPage,
    act: (bloc) async {
      bloc.add(const MovieListNextPageRequested());
      await bloc.stream.firstWhere((state) => state.failure != null);
      bloc.add(const MovieListNextPageRequested());
    },
    expect: () => [
      loadingMore,
      MovieListState(
        status: MovieListStatus.success,
        movies: firstPage.movies,
        page: 1,
        hasMore: true,
        failure: failure,
      ),
      loadingMore,
      complete,
    ],
  );
}
