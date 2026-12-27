import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/domain/assistant/movie_toolbox.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:cine_catalogo/domain/entities/movie_filter.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  final today = DateTime(2026, 12, 27);
  late FakeMovieRepository repository;
  late MovieToolbox toolbox;

  setUp(() {
    repository = FakeMovieRepository(
      pages: [
        [for (var id = 1; id <= 15; id++) fakeMovie(id)],
      ],
    );
    toolbox = MovieToolbox(repository, clock: () => today);
  });

  test('converte argumentos em filtro tipado', () async {
    await toolbox.call(MovieToolbox.discover, {
      'genres': ['comedy'],
      'excluded_genres': ['horror'],
      'min_year': 1990,
      'max_year': 1999.0,
      'max_runtime_minutes': 120,
      'min_rating': 7,
    });

    expect(
      repository.lastFilter,
      MovieFilter(
        genres: const {Genre.comedy},
        excludedGenres: const {Genre.horror},
        minYear: 1990,
        maxYear: 1999,
        maxRuntime: 120,
        minRating: 7,
        releasedUntil: today,
      ),
    );
  });

  test('limita os resultados e registra os filmes vistos', () async {
    final result = await toolbox.call(MovieToolbox.search, {'query': 'filme'});

    expect(result['movies'], hasLength(MovieToolbox.maxResults));
    expect(toolbox.seenMovies.keys, containsAll([1, 10]));
    expect(toolbox.seenMovies, isNot(contains(11)));
    expect(toolbox.usages.single.summary, '"filme" → 10 filmes');
  });

  final invalidCalls = <String, (String, Map<String, Object?>)>{
    'ferramenta desconhecida': ('delete_everything', {}),
    'gênero inexistente': (
      MovieToolbox.discover,
      {
        'genres': ['cozinha'],
      },
    ),
    'gêneros fora de lista': (MovieToolbox.discover, {'genres': 'comedy'}),
    'ano como texto': (MovieToolbox.discover, {'min_year': 'noventa'}),
    'nota fora da faixa': (MovieToolbox.discover, {'min_rating': 99}),
    'busca vazia': (MovieToolbox.search, {'query': '  '}),
    'detalhes sem id': (MovieToolbox.details, {}),
  };
  for (final MapEntry(key: name, value: (tool, args)) in invalidCalls.entries) {
    test('$name devolve erro sem consultar o catálogo', () async {
      final result = await toolbox.call(tool, args);
      expect(result.keys, ['error']);
      expect(repository.calls, isEmpty);
    });
  }

  test('detalhes só de filmes já devolvidos neste pedido', () async {
    final before = await toolbox.call(MovieToolbox.details, {'movie_id': 1});
    expect(before, contains('error'));
    expect(repository.calls, isEmpty);

    await toolbox.call(MovieToolbox.discover, {});
    final after = await toolbox.call(MovieToolbox.details, {'movie_id': 1});
    expect(after['runtime_minutes'], 95);
  });

  test('falha do catálogo é propagada', () async {
    repository.nextFailure = const AppFailure(FailureKind.network);
    await expectLater(
      toolbox.call(MovieToolbox.discover, {}),
      throwsA(const AppFailure(FailureKind.network)),
    );
  });
}
