import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/assistant/llm_movie_assistant.dart';
import 'package:cine_catalogo/data/assistant/llm_session.dart';
import 'package:cine_catalogo/domain/assistant/movie_toolbox.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

const _discover = LlmToolCall(
  name: MovieToolbox.discover,
  args: {
    'genres': ['comedy'],
  },
  id: 'c1',
);

LlmToolCall _recommend(Object? recommendations) => LlmToolCall(
  name: LlmMovieAssistant.recommendTool,
  args: {'message': 'Para hoje:', 'recommendations': recommendations},
);

Map<String, Object?> _item(Object? id, [Object? reason = 'Combina.']) => {
  'movie_id': id,
  'reason': reason,
};

void main() {
  late FakeMovieRepository repository;

  setUp(() {
    repository = FakeMovieRepository(
      pages: [
        [fakeMovie(1), fakeMovie(2), fakeMovie(3)],
      ],
    );
  });

  LlmMovieAssistant build(FakeLlmSession session) =>
      LlmMovieAssistant(repository, () async => session);

  test('executa ferramentas e devolve filmes do catálogo', () async {
    final session = FakeLlmSession([
      [_discover],
      [
        _recommend([_item(2), _item(1)]),
      ],
    ]);

    final answer = await build(session).recommend('algo leve');

    expect(answer.message, 'Para hoje:');
    expect(answer.recommendations.map((r) => r.movie), [
      fakeMovie(2),
      fakeMovie(1),
    ]);
    expect(answer.toolUsages.single.tool, MovieToolbox.discover);
    expect(session.received.single.single.call.id, 'c1');
    expect(session.received.single.single.result['movies'], hasLength(3));
  });

  test('descarta ids inventados, itens malformados e repetidos', () async {
    final session = FakeLlmSession([
      [_discover],
      [
        _recommend([
          _item(1),
          _item(1),
          _item(603),
          _item('2'),
          _item(3, null),
          'texto',
        ]),
      ],
    ]);

    final answer = await build(session).recommend('algo leve');

    expect(answer.recommendations.map((r) => r.movie.id), [1]);
    expect(answer.discardedCount, 4);
  });

  test('id existente mas não consultado neste pedido é recusado', () async {
    final session = FakeLlmSession([
      [
        _recommend([_item(1)]),
      ],
      [_discover],
      [
        _recommend([_item(1)]),
      ],
    ]);

    final answer = await build(session).recommend('algo leve');

    expect(session.received.first.single.result, contains('error'));
    expect(answer.recommendations.single.movie.id, 1);
    expect(answer.discardedCount, 1);
  });

  test('aceita lista vazia como "nada encontrado"', () async {
    final session = FakeLlmSession([
      [_discover],
      [_recommend(<Object?>[])],
    ]);
    final answer = await build(session).recommend('algo impossível');
    expect(answer.recommendations, isEmpty);
    expect(answer.message, 'Para hoje:');
  });

  test('saída sempre malformada termina em erro claro', () async {
    final session = FakeLlmSession([
      [_recommend('nenhum')],
    ]);
    await expectLater(
      build(session).recommend('algo leve'),
      throwsA(
        isA<AppFailure>().having(
          (f) => f.kind,
          'kind',
          FailureKind.invalidResponse,
        ),
      ),
    );
    expect(session.received, hasLength(LlmMovieAssistant.maxTurns - 1));
  });

  test('modelo preso em ferramentas para no limite de turnos', () async {
    final session = FakeLlmSession([
      [_discover],
    ]);
    await expectLater(
      build(session).recommend('algo leve'),
      throwsA(isA<AppFailure>()),
    );
    expect(repository.calls, hasLength(LlmMovieAssistant.maxTurns));
  });

  test('resposta sem chamada de ferramenta vira erro', () async {
    final session = FakeLlmSession([[]]);
    await expectLater(
      build(session).recommend('algo leve'),
      throwsA(isA<AppFailure>()),
    );
  });

  test('queda de rede no meio da conversa é propagada', () async {
    final session = FakeLlmSession([
      [_discover],
    ], failure: const AppFailure(FailureKind.network));
    await expectLater(
      build(session).recommend('algo leve'),
      throwsA(const AppFailure(FailureKind.network)),
    );
  });

  test('texto longo do modelo é cortado', () async {
    final session = FakeLlmSession([
      [_discover],
      [
        _recommend([_item(1, 'a' * 1000)]),
      ],
    ]);
    final answer = await build(session).recommend('algo leve');
    expect(answer.recommendations.single.reason, hasLength(200));
  });
}
