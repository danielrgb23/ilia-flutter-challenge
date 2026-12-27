import 'package:get_it/get_it.dart';

import '../../data/assistant/assistant_factory.dart';
import '../../data/demo/demo_movie_repository.dart';
import '../../data/tmdb/tmdb_movie_repository.dart';
import '../../domain/assistant/movie_assistant.dart';
import '../../domain/entities/movie_category.dart';
import '../../domain/repositories/movie_repository.dart';
import '../../presentation/assistant/assistant_cubit.dart';
import '../../presentation/category/movie_list_bloc.dart';
import '../../presentation/details/details_cubit.dart';
import '../../presentation/search/search_bloc.dart';
import '../config/app_config.dart';

final getIt = GetIt.instance;

void configureDependencies(AppConfig config) {
  getIt
    ..registerSingleton<AppConfig>(config)
    ..registerLazySingleton<MovieRepository>(
      () => config.usesDemoCatalog
          ? DemoMovieRepository()
          : TmdbMovieRepository(
              TmdbMovieRepository.createClient(config.tmdbToken.trim()),
            ),
    )
    ..registerLazySingleton<MovieAssistant>(
      () => createAssistant(config, getIt<MovieRepository>()),
    )
    ..registerFactoryParam<MovieListBloc, MovieCategory, void>(
      (category, _) => MovieListBloc(getIt<MovieRepository>(), category),
    )
    ..registerFactory(() => SearchBloc(getIt<MovieRepository>()))
    ..registerFactory(() => DetailsCubit(getIt<MovieRepository>()))
    ..registerFactory(() => AssistantCubit(getIt<MovieAssistant>()));
}
