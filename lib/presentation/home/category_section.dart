import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../category/category_screen.dart';
import '../category/movie_list_bloc.dart';
import '../widgets/load_more.dart';
import '../widgets/movie_card.dart';
import '../widgets/status_views.dart';

/// Faixa horizontal de uma categoria na tela inicial.
class CategorySection extends StatelessWidget {
  const CategorySection({required this.bloc, super.key});

  static const _height = 225.0;

  final MovieListBloc bloc;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionHeader(bloc: bloc),
      SizedBox(
        height: _height,
        child: BlocBuilder<MovieListBloc, MovieListState>(
          bloc: bloc,
          builder: (context, state) => switch (state.status) {
            MovieListStatus.loading => const LoadingView(),
            MovieListStatus.failure => FailureView(
              failure: state.failure!,
              onRetry: () => bloc.add(const MovieListRequested()),
            ),
            MovieListStatus.success when state.movies.isEmpty =>
              const EmptyView(
                message: 'Nenhum filme nesta lista por enquanto.',
              ),
            MovieListStatus.success => ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: state.movies.length + (state.hasMore ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, index) => index < state.movies.length
                  ? AspectRatio(
                      aspectRatio: 2 / 3,
                      child: MovieCard(movie: state.movies[index]),
                    )
                  : LoadMore(
                      key: ValueKey(state.page),
                      failure: state.failure,
                      onLoad: () =>
                          bloc.add(const MovieListNextPageRequested()),
                    ),
            ),
          },
        ),
      ),
    ],
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({required this.bloc, super.key});

  final MovieListBloc bloc;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              bloc.category.label,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        TextButton(
          onPressed: () => CategoryScreen.open(context, bloc),
          child: Text(
            'Ver todos',
            semanticsLabel: 'Ver todos: ${bloc.category.label}',
          ),
        ),
      ],
    ),
  );
}
