import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/data/assistant/demo_movie_assistant.dart';
import 'package:cine_catalogo/data/demo/demo_movie_repository.dart';
import 'package:cine_catalogo/domain/assistant/movie_assistant.dart';
import 'package:cine_catalogo/domain/assistant/movie_toolbox.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  DateTime clock() => DateTime(2026, 12, 27);
  final catalog = DemoMovieRepository();
  final assistant = DemoMovieAssistant(catalog, clock: clock);

  test('identifica-se como demonstração', () {
    expect(assistant.mode, AssistantMode.demo);
  });

  test('"algo leve, até 2h, anos 90" respeita os três critérios', () async {
    final answer = await assistant.recommend('Algo leve, até 2h, anos 90');

    expect(answer.recommendations, hasLength(3));
    for (final item in answer.recommendations) {
      final details = await catalog.fetchDetails(item.movie.id);
      expect(item.movie.genres, contains(Genre.comedy));
      expect(item.movie.year, inInclusiveRange(1990, 1999));
      expect(details.runtimeMinutes, lessThanOrEqualTo(120));
      expect(item.reason, contains('${details.runtimeMinutes} min'));
    }
  });

  test('usa as ferramentas do catálogo', () async {
    final answer = await assistant.recommend('comédia');
    expect(answer.toolUsages.map((u) => u.tool), [
      MovieToolbox.discover,
      MovieToolbox.details,
      MovieToolbox.details,
      MovieToolbox.details,
    ]);
  });

  test('é determinístico', () async {
    expect(
      await assistant.recommend('suspense recente, sem terror'),
      await assistant.recommend('suspense recente, sem terror'),
    );
  });

  test('flexibiliza a combinação de gêneros e avisa', () async {
    final answer = await assistant.recommend('faroeste com musical');
    expect(answer.recommendations, isNotEmpty);
    expect(answer.message, contains('pelo menos um deles'));
  });

  test('não ignora limites explícitos: prefere dizer que não achou', () async {
    final answer = await assistant.recommend('guerra, até 60 min');
    expect(answer.recommendations, isEmpty);
    expect(answer.message, contains('Nenhum filme'));
  });

  test('avisa quando não entendeu o pedido', () async {
    final answer = await assistant.recommend('me surpreenda');
    expect(answer.recommendations, isNotEmpty);
    expect(answer.message, startsWith('Não reconheci'));
  });

  test('busca por título entre aspas', () async {
    final answer = await assistant.recommend('quero ver "protocolo aurora"');
    expect(answer.recommendations.single.movie.title, 'Protocolo Aurora');
  });

  test('propaga a falha do catálogo', () async {
    final failing = FakeMovieRepository()
      ..nextFailure = const AppFailure(FailureKind.network);
    await expectLater(
      DemoMovieAssistant(failing, clock: clock).recommend('comédia'),
      throwsA(const AppFailure(FailureKind.network)),
    );
  });
}
