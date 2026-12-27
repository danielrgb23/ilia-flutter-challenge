import 'package:cine_catalogo/app.dart';
import 'package:cine_catalogo/core/config/app_config.dart';
import 'package:cine_catalogo/core/di/injector.dart';
import 'package:cine_catalogo/core/errors/app_failure.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:cine_catalogo/domain/repositories/movie_repository.dart';
import 'package:cine_catalogo/presentation/about/about_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  tearDown(getIt.reset);

  Future<void> pumpApp(
    WidgetTester tester, {
    AppConfig config = const AppConfig(),
    MovieRepository? repository,
  }) async {
    configureDependencies(config);
    if (repository != null) {
      await getIt.unregister<MovieRepository>();
      getIt.registerSingleton<MovieRepository>(repository);
    }
    await tester.pumpWidget(const CineCatalogoApp());
    await tester.pumpAndSettle();
  }

  testWidgets('sem token abre a demonstração com aviso visível', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.textContaining('Modo demonstração'), findsOneWidget);
    expect(find.text('Em breve'), findsOneWidget);
    expect(find.text('Em cartaz'), findsOneWidget);
    expect(find.text('Planeta Quintal'), findsOneWidget);
  });

  testWidgets('abre a categoria completa e carrega a página seguinte', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Ver todos').first);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();

    // Nono item: só existe na segunda página da demonstração.
    expect(find.text('Terra de Ninguém Mais'), findsOneWidget);
  });

  testWidgets('detalhes suportam um só gênero e filme sem trailer', (
    tester,
  ) async {
    await pumpApp(
      tester,
      repository: FakeMovieRepository(
        pages: [
          [
            fakeMovie(1, genres: const [Genre.drama]),
          ],
        ],
      ),
    );
    await tester.tap(find.text('Filme 1').first);
    await tester.pumpAndSettle();

    expect(find.text('Drama'), findsOneWidget);
    expect(find.text('Duração: 1 h 35 min'), findsOneWidget);
    expect(find.text('Lançamento: 10/03/1995'), findsOneWidget);
    expect(find.text('Trailer não disponível'), findsOneWidget);
  });

  testWidgets('falha nos detalhes mostra o erro e permite repetir', (
    tester,
  ) async {
    final repository = FakeMovieRepository(
      pages: [
        [fakeMovie(1)],
      ],
    );
    await pumpApp(tester, repository: repository);
    repository.nextFailure = const AppFailure(FailureKind.network);
    await tester.tap(find.text('Filme 1').first);
    await tester.pumpAndSettle();

    expect(find.textContaining('Sem conexão'), findsOneWidget);

    await tester.tap(find.text('Tentar de novo'));
    await tester.pumpAndSettle();
    expect(find.text('Comédia'), findsOneWidget);
  });

  testWidgets('busca filmes pelo título', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'relogios');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('O Gato que Consertava Relógios'), findsOneWidget);
  });

  testWidgets('assistente responde e deixa claro que é demonstração', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('O que assistir hoje?'));
    await tester.pumpAndSettle();
    expect(find.textContaining('sem modelo de IA'), findsOneWidget);

    await tester.tap(find.text('Algo leve, até 2h, anos 90'));
    await tester.pumpAndSettle();
    expect(find.text('A Banda do Fusca Amarelo'), findsOneWidget);
  });

  testWidgets('gemini sem configuração mostra o que falta, sem quebrar', (
    tester,
  ) async {
    await pumpApp(tester, config: const AppConfig(aiProvider: 'gemini'));
    await tester.tap(find.text('O que assistir hoje?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'comédia');
    await tester.tap(find.text('Sugerir filmes'));
    await tester.pumpAndSettle();

    expect(find.textContaining('FIREBASE_API_KEY'), findsOneWidget);
  });

  testWidgets('a tela Sobre traz a atribuição exigida pelo TMDB', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.info_outline));
    await tester.pumpAndSettle();
    expect(find.text(AboutScreen.tmdbNotice), findsOneWidget);
  });

  testWidgets('cartões e botões atendem às diretrizes de acessibilidade', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester);

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(
      find.bySemanticsLabel(RegExp('^Planeta Quintal, 2027')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
