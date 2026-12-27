import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/injector.dart';
import '../../domain/assistant/movie_assistant.dart';
import '../details/details_screen.dart';
import '../widgets/movie_artwork.dart';
import '../widgets/status_views.dart';
import 'assistant_cubit.dart';

class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => getIt<AssistantCubit>(),
        child: const AssistantScreen(),
      ),
    ),
  );

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends State<AssistantScreen> {
  static const _suggestions = [
    'Algo leve, até 2h, anos 90',
    'Suspense recente, sem terror',
    'Animação para ver com as crianças',
  ];

  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _ask(String request) {
    FocusScope.of(context).unfocus();
    context.read<AssistantCubit>().ask(request);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<AssistantCubit>();
    final state = cubit.state;
    final isThinking = state is AssistantThinking;
    return Scaffold(
      appBar: AppBar(title: const Text('O que assistir hoje?')),
      body: SafeArea(
        child: ListView(
          children: [
            NoticeBanner(
              text: switch (cubit.mode) {
                AssistantMode.demo =>
                  'Modo demonstração: respostas geradas por regras locais, '
                      'sem modelo de IA.',
                AssistantMode.gemini =>
                  'Respostas geradas pelo Gemini. Seu pedido e os filmes '
                      'consultados são enviados ao serviço.',
              },
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _controller,
                    maxLength: 300,
                    textInputAction: TextInputAction.send,
                    decoration: const InputDecoration(
                      labelText: 'Descreva o clima de hoje',
                      hintText: 'Gênero, época, duração…',
                    ),
                    onSubmitted: isThinking ? null : _ask,
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final suggestion in _suggestions)
                        ActionChip(
                          label: Text(suggestion),
                          onPressed: isThinking
                              ? null
                              : () {
                                  _controller.text = suggestion;
                                  _ask(suggestion);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: isThinking ? null : () => _ask(_controller.text),
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('Sugerir filmes'),
                  ),
                ],
              ),
            ),
            switch (state) {
              AssistantIdle() => const SizedBox.shrink(),
              AssistantThinking() => const LoadingView(),
              AssistantFailed(:final request, :final failure) => FailureView(
                failure: failure,
                onRetry: () => _ask(request),
              ),
              AssistantAnswered(:final answer) => _Answer(answer: answer),
            },
          ],
        ),
      ),
    );
  }
}

class _Answer extends StatelessWidget {
  const _Answer({required this.answer});

  final AssistantAnswer answer;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Semantics(
          liveRegion: true,
          child: Text(
            answer.message,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
      for (final Recommendation(:movie, :reason) in answer.recommendations)
        ListTile(
          leading: SizedBox(
            width: 40,
            height: 56,
            child: FittedBox(
              fit: BoxFit.cover,
              clipBehavior: Clip.antiAlias,
              child: SizedBox(
                width: 120,
                height: 168,
                child: MovieArtwork(movie: movie),
              ),
            ),
          ),
          title: Text(movie.title),
          subtitle: Text(reason),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => DetailsScreen.open(context, movie),
        ),
      if (answer.discardedCount > 0)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'Sugestões descartadas por não estarem no catálogo: '
            '${answer.discardedCount}.',
          ),
        ),
      if (answer.toolUsages.isNotEmpty)
        ExpansionTile(
          title: const Text('Como cheguei nisso'),
          children: [
            for (final ToolUsage(:tool, :summary) in answer.toolUsages)
              ListTile(dense: true, title: Text(tool), subtitle: Text(summary)),
          ],
        ),
    ],
  );
}
