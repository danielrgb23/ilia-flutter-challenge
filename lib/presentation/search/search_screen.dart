import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/di/injector.dart';
import '../widgets/movie_grid.dart';
import '../widgets/status_views.dart';
import 'search_bloc.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => BlocProvider(
        create: (_) => getIt<SearchBloc>(),
        child: const SearchScreen(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SearchBloc>();
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar filmes')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  labelText: 'Título do filme',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (text) => bloc.add(SearchQueryChanged(text)),
                onSubmitted: (text) =>
                    bloc.add(SearchQueryChanged(text, immediate: true)),
              ),
            ),
            Expanded(
              child: BlocBuilder<SearchBloc, SearchState>(
                builder: (context, state) => switch (state.status) {
                  SearchStatus.idle => const EmptyView(
                    icon: Icons.search,
                    message: 'Digite o título para começar.',
                  ),
                  SearchStatus.loading => const LoadingView(),
                  SearchStatus.failure => FailureView(
                    failure: state.failure!,
                    onRetry: () => bloc.add(
                      SearchQueryChanged(state.query, immediate: true),
                    ),
                  ),
                  SearchStatus.success when state.movies.isEmpty => EmptyView(
                    message: 'Nenhum filme encontrado para "${state.query}".',
                  ),
                  SearchStatus.success => MovieGrid(
                    movies: state.movies,
                    page: state.page,
                    hasMore: state.hasMore,
                    failure: state.failure,
                    onLoadMore: () => bloc.add(const SearchNextPageRequested()),
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
