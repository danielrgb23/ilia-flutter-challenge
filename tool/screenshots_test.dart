// Gera as imagens do README a partir das telas reais, com o catálogo de
// demonstração. Não roda junto com os testes:
//
//   flutter test tool/screenshots_test.dart --update-goldens
import 'dart:io';

import 'package:cine_catalogo/app.dart';
import 'package:cine_catalogo/core/config/app_config.dart';
import 'package:cine_catalogo/core/di/injector.dart';
import 'package:flutter/painting.dart' show debugDisableShadows;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _loadFont(String family, List<String> files) async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final loader = FontLoader(family);
  for (final file in files) {
    final path = '$root/bin/cache/artifacts/material_fonts/$file';
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

void main() {
  setUpAll(() async {
    await _loadFont('Roboto', [
      'Roboto-Regular.ttf',
      'Roboto-Medium.ttf',
      'Roboto-Bold.ttf',
    ]);
    await _loadFont('MaterialIcons', ['MaterialIcons-Regular.otf']);
  });

  tearDown(getIt.reset);

  Future<void> open(WidgetTester tester, Brightness brightness) async {
    tester.view
      ..physicalSize = const Size(618, 1338)
      ..devicePixelRatio = 1.5;
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    configureDependencies(const AppConfig());
    // Nos testes, sombras viram contornos pretos; aqui queremos as reais.
    debugDisableShadows = false;
    await tester.pumpWidget(const CineCatalogoApp());
    await tester.pumpAndSettle();
  }

  Future<void> capture(String name) async {
    await expectLater(
      find.byType(CineCatalogoApp),
      matchesGoldenFile('../docs/screenshots/$name.png'),
    );
    debugDisableShadows = true;
  }

  testWidgets('início', (tester) async {
    await open(tester, Brightness.dark);
    await capture('inicio-escuro');
  });

  testWidgets('início, tema claro', (tester) async {
    await open(tester, Brightness.light);
    await capture('inicio-claro');
  });

  testWidgets('assistente', (tester) async {
    await open(tester, Brightness.dark);
    await tester.tap(find.text('O que assistir hoje?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Algo leve, até 2h, anos 90'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Como cheguei nisso'));
    await tester.pumpAndSettle();
    await capture('assistente');
  });

  testWidgets('detalhes', (tester) async {
    await open(tester, Brightness.dark);
    await tester.tap(find.text('Planeta Quintal'));
    await tester.pumpAndSettle();
    await capture('detalhes');
  });
}
