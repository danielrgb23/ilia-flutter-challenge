import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/movie.dart';
import '../category/movie_list_bloc.dart';
import '../widgets/movie_artwork.dart';
import '../widgets/movie_card.dart';
import '../widgets/status_views.dart';
import 'category_section.dart';

/// Destaque da tela inicial com os próximos lançamentos.
class UpcomingCarousel extends StatelessWidget {
  const UpcomingCarousel({required this.bloc, super.key});

  static const _maxItems = 9;

  final MovieListBloc bloc;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeader(bloc: bloc),
      SizedBox(
        height: 230,
        child: BlocBuilder<MovieListBloc, MovieListState>(
          bloc: bloc,
          builder: (context, state) => switch (state.status) {
            MovieListStatus.loading => const LoadingView(),
            MovieListStatus.failure => FailureView(
              failure: state.failure!,
              onRetry: () => bloc.add(const MovieListRequested()),
            ),
            MovieListStatus.success when state.movies.isEmpty =>
              const EmptyView(message: 'Nenhum lançamento anunciado.'),
            MovieListStatus.success => _Slides(
              movies: state.movies.take(_maxItems).toList(),
            ),
          },
        ),
      ),
    ],
  );
}

class _Slides extends StatefulWidget {
  const _Slides({required this.movies});

  final List<Movie> movies;

  @override
  State<_Slides> createState() => _SlidesState();
}

class _SlidesState extends State<_Slides> {
  static const _interval = Duration(seconds: 5);

  final _controller = PageController(viewportFraction: 0.9);
  Timer? _timer;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _timer?.cancel();
    // Sem avanço automático para quem reduziu animações ou usa leitor de tela.
    final media = MediaQuery.of(context);
    if (!media.disableAnimations && !media.accessibleNavigation) {
      _timer = Timer.periodic(_interval, (_) => _advance());
    }
  }

  void _advance() {
    if (!_controller.hasClients || widget.movies.length < 2) return;
    unawaited(
      _controller.animateToPage(
        (_index + 1) % widget.movies.length,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      children: [
        Expanded(
          // Tocar no carrossel encerra o avanço automático.
          child: Listener(
            onPointerDown: (_) => _timer?.cancel(),
            child: PageView.builder(
              controller: _controller,
              itemCount: widget.movies.length,
              onPageChanged: (index) => setState(() => _index = index),
              itemBuilder: (_, index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: MovieCard(
                  movie: widget.movies[index],
                  kind: ArtworkKind.backdrop,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < widget.movies.length; i++)
                Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i == _index ? colors.primary : colors.outlineVariant,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
