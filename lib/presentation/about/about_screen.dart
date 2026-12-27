import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  /// Texto exigido pelo TMDB; não traduzir nem alterar.
  /// https://developer.themoviedb.org/docs/faq
  static const tmdbNotice =
      'This product uses the TMDB API but is not endorsed or certified by TMDB.';

  static Future<void> open(BuildContext context) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const AboutScreen()));

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Sobre o app')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(AppConfig.appTitle, style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            const Text(
              'Catálogo de filmes feito em Flutter, com sugestões a partir de '
              'pedidos em linguagem natural.',
            ),
            const SizedBox(height: 24),
            Text('Créditos', style: textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(tmdbNotice),
            const SizedBox(height: 8),
            const Text(
              'Com o TMDB_TOKEN configurado, dados e imagens dos filmes vêm do '
              'TMDB (www.themoviedb.org). Os filmes do modo demonstração são '
              'fictícios e foram criados para este projeto.',
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => showLicensePage(
                context: context,
                applicationName: AppConfig.appTitle,
              ),
              child: const Text('Licenças de código aberto'),
            ),
          ],
        ),
      ),
    );
  }
}
