import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../core/di/injector.dart';
import '../../domain/entities/movie_category.dart';
import '../about/about_screen.dart';
import '../assistant/assistant_screen.dart';
import '../category/movie_list_bloc.dart';
import '../search/search_screen.dart';
import '../widgets/status_views.dart';
import 'category_section.dart';
import 'upcoming_carousel.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final Map<MovieCategory, MovieListBloc> _blocs = {
    for (final category in MovieCategory.values)
      category: getIt<MovieListBloc>(param1: category)
        ..add(const MovieListRequested()),
  };

  @override
  void dispose() {
    for (final bloc in _blocs.values) {
      bloc.close();
    }
    super.dispose();
  }

  Future<void> _refresh() =>
      Future.wait([for (final bloc in _blocs.values) _refreshList(bloc)]);

  Future<void> _refreshList(MovieListBloc bloc) async {
    final done = bloc.stream.firstWhere(
      (state) =>
          state.status != MovieListStatus.loading && !state.isLoadingMore,
      orElse: () => bloc.state,
    );
    bloc.add(const MovieListRequested());
    await done;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text(AppConfig.appTitle),
      actions: [
        IconButton(
          tooltip: 'Buscar filmes',
          icon: const Icon(Icons.search),
          onPressed: () => SearchScreen.open(context),
        ),
        IconButton(
          tooltip: 'Sobre o app',
          icon: const Icon(Icons.info_outline),
          onPressed: () => AboutScreen.open(context),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => AssistantScreen.open(context),
      icon: const Icon(Icons.auto_awesome),
      label: const Text('O que assistir hoje?'),
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          // Espaço para o botão flutuante não cobrir a última faixa.
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            if (getIt<AppConfig>().usesDemoCatalog)
              const NoticeBanner(
                text:
                    'Modo demonstração: os filmes são fictícios. '
                    'Configure o TMDB_TOKEN para ver o catálogo real.',
              ),
            UpcomingCarousel(bloc: _blocs[MovieCategory.upcoming]!),
            for (final category in const [
              MovieCategory.nowPlaying,
              MovieCategory.popular,
              MovieCategory.topRated,
            ])
              CategorySection(bloc: _blocs[category]!),
          ],
        ),
      ),
    ),
  );
}
