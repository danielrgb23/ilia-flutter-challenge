import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import '../../domain/entities/movie_category.dart';
import '../../domain/repositories/movie_repository.dart';

sealed class MovieListEvent {
  const MovieListEvent();
}

/// Carrega a primeira página: abertura da tela, atualização ou nova tentativa.
final class MovieListRequested extends MovieListEvent {
  const MovieListRequested();
}

final class MovieListNextPageRequested extends MovieListEvent {
  const MovieListNextPageRequested();
}

enum MovieListStatus { loading, success, failure }

class MovieListState extends Equatable {
  const MovieListState({
    this.status = MovieListStatus.loading,
    this.movies = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
  });

  final MovieListStatus status;
  final List<Movie> movies;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;

  /// Com [status] `success`, indica que só a página seguinte falhou.
  final AppFailure? failure;

  @override
  List<Object?> get props => [
    status,
    movies,
    page,
    hasMore,
    isLoadingMore,
    failure,
  ];
}

/// Lista paginada de uma [MovieCategory]. A mesma classe atende às quatro
/// categorias do catálogo.
class MovieListBloc extends Bloc<MovieListEvent, MovieListState> {
  MovieListBloc(this._repository, this.category)
    : super(const MovieListState()) {
    // Um único handler com `droppable`: enquanto uma página carrega, novos
    // pedidos são ignorados e as páginas não chegam fora de ordem.
    on<MovieListEvent>(
      (event, emit) => switch (event) {
        MovieListRequested() => _loadFirstPage(emit),
        MovieListNextPageRequested() => _loadNextPage(emit),
      },
      transformer: droppable(),
    );
  }

  final MovieRepository _repository;
  final MovieCategory category;

  Future<void> _loadFirstPage(Emitter<MovieListState> emit) async {
    emit(const MovieListState());
    try {
      final result = await _repository.fetchCategory(category);
      emit(
        MovieListState(
          status: MovieListStatus.success,
          movies: result.movies,
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } on AppFailure catch (failure) {
      emit(MovieListState(status: MovieListStatus.failure, failure: failure));
    }
  }

  Future<void> _loadNextPage(Emitter<MovieListState> emit) async {
    final current = state;
    if (current.status != MovieListStatus.success || !current.hasMore) return;
    emit(
      MovieListState(
        status: MovieListStatus.success,
        movies: current.movies,
        page: current.page,
        hasMore: true,
        isLoadingMore: true,
      ),
    );
    try {
      final result = await _repository.fetchCategory(
        category,
        page: current.page + 1,
      );
      emit(
        MovieListState(
          status: MovieListStatus.success,
          movies: appendUnique(current.movies, result.movies),
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } on AppFailure catch (failure) {
      emit(
        MovieListState(
          status: MovieListStatus.success,
          movies: current.movies,
          page: current.page,
          hasMore: true,
          failure: failure,
        ),
      );
    }
  }
}

/// Junta páginas sem repetir filmes: a ordenação do TMDB pode mudar entre uma
/// página e outra, trazendo de novo um item já exibido.
List<Movie> appendUnique(List<Movie> current, List<Movie> next) {
  final ids = {for (final movie in current) movie.id};
  return [
    ...current,
    for (final movie in next)
      if (ids.add(movie.id)) movie,
  ];
}
