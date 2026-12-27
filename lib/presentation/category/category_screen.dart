import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/entities/movie_category.dart';
import '../widgets/movie_grid.dart';
import '../widgets/status_views.dart';
import 'movie_list_bloc.dart';

extension MovieCategoryLabel on MovieCategory {
  String get label => switch (this) {
    MovieCategory.upcoming => 'Em breve',
    MovieCategory.nowPlaying => 'Em cartaz',
    MovieCategory.popular => 'Populares',
    MovieCategory.topRated => 'Mais bem avaliados',
  };
}

/// Lista completa de uma categoria. Reaproveita o [MovieListBloc] da tela
/// inicial, então as páginas já carregadas aparecem na hora.
class CategoryScreen extends StatelessWidget {
  const CategoryScreen({super.key});

  static Future<void> open(BuildContext context, MovieListBloc bloc) =>
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              BlocProvider.value(value: bloc, child: const CategoryScreen()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MovieListBloc>();
    return Scaffold(
      appBar: AppBar(title: Text(bloc.category.label)),
      body: SafeArea(
        child: BlocBuilder<MovieListBloc, MovieListState>(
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
            MovieListStatus.success => MovieGrid(
              movies: state.movies,
              page: state.page,
              hasMore: state.hasMore,
              failure: state.failure,
              onLoadMore: () => bloc.add(const MovieListNextPageRequested()),
            ),
          },
        ),
      ),
    );
  }
}
