import 'package:bloc_test/bloc_test.dart';
import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/presentation/search/search_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  const wait = Duration(milliseconds: 500);
  late FakeMovieRepository repository;

  setUp(() {
    repository = FakeMovieRepository(
      pages: [
        [fakeMovie(1)],
        [fakeMovie(2)],
      ],
    );
  });

  blocTest<SearchBloc, SearchState>(
    'espera a digitação terminar e busca só o último texto',
    build: () => SearchBloc(repository),
    act: (bloc) => bloc
      ..add(const SearchQueryChanged('g'))
      ..add(const SearchQueryChanged('ga'))
      ..add(const SearchQueryChanged('gato ')),
    wait: wait,
    expect: () => [
      const SearchState(status: SearchStatus.loading, query: 'gato'),
      SearchState(
        status: SearchStatus.success,
        query: 'gato',
        movies: [fakeMovie(1)],
        page: 1,
        hasMore: true,
      ),
    ],
    verify: (_) => expect(repository.calls, ['search:gato:1']),
  );

  blocTest<SearchBloc, SearchState>(
    'limpar o campo volta ao estado inicial sem consultar',
    build: () => SearchBloc(repository),
    act: (bloc) => bloc
      ..add(const SearchQueryChanged('gato'))
      ..add(const SearchQueryChanged('   ')),
    wait: wait,
    expect: () => [const SearchState()],
    verify: (_) => expect(repository.calls, isEmpty),
  );

  blocTest<SearchBloc, SearchState>(
    'pagina o resultado',
    build: () => SearchBloc(repository),
    act: (bloc) async {
      bloc.add(const SearchQueryChanged('gato', immediate: true));
      await bloc.stream.firstWhere((s) => s.status == SearchStatus.success);
      bloc.add(const SearchNextPageRequested());
    },
    skip: 3,
    expect: () => [
      SearchState(
        status: SearchStatus.success,
        query: 'gato',
        movies: [fakeMovie(1), fakeMovie(2)],
        page: 2,
      ),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'falha fica visível com o texto buscado',
    build: () => SearchBloc(repository),
    setUp: () =>
        repository.nextFailure = const AppFailure(FailureKind.rateLimited),
    act: (bloc) => bloc.add(const SearchQueryChanged('gato', immediate: true)),
    expect: () => [
      const SearchState(status: SearchStatus.loading, query: 'gato'),
      const SearchState(
        status: SearchStatus.failure,
        query: 'gato',
        failure: AppFailure(FailureKind.rateLimited),
      ),
    ],
  );
}
