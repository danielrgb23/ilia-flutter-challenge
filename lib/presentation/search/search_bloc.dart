import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import '../../domain/repositories/movie_repository.dart';
import '../category/movie_list_bloc.dart' show appendUnique;

sealed class SearchEvent {
  const SearchEvent();
}

final class SearchQueryChanged extends SearchEvent {
  const SearchQueryChanged(this.query, {this.immediate = false});

  final String query;

  /// Pula a espera de digitação (tecla "buscar" e "tentar de novo").
  final bool immediate;
}

final class SearchNextPageRequested extends SearchEvent {
  const SearchNextPageRequested();
}

enum SearchStatus { idle, loading, success, failure }

class SearchState extends Equatable {
  const SearchState({
    this.status = SearchStatus.idle,
    this.query = '',
    this.movies = const [],
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.failure,
  });

  final SearchStatus status;
  final String query;
  final List<Movie> movies;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final AppFailure? failure;

  @override
  List<Object?> get props => [
    status,
    query,
    movies,
    page,
    hasMore,
    isLoadingMore,
    failure,
  ];
}

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._repository) : super(const SearchState()) {
    on<SearchQueryChanged>(_onQueryChanged, transformer: restartable());
    on<SearchNextPageRequested>(_onNextPage, transformer: droppable());
  }

  static const debounce = Duration(milliseconds: 400);

  final MovieRepository _repository;

  Future<void> _onQueryChanged(
    SearchQueryChanged event,
    Emitter<SearchState> emit,
  ) async {
    final query = event.query.trim();
    if (query.isEmpty) {
      emit(const SearchState());
      return;
    }
    if (!event.immediate) {
      await Future<void>.delayed(debounce);
      // Outra tecla foi digitada: `restartable` cancelou este handler.
      if (emit.isDone) return;
    }
    emit(SearchState(status: SearchStatus.loading, query: query));
    try {
      final result = await _repository.search(query);
      emit(
        SearchState(
          status: SearchStatus.success,
          query: query,
          movies: result.movies,
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } on AppFailure catch (failure) {
      emit(
        SearchState(
          status: SearchStatus.failure,
          query: query,
          failure: failure,
        ),
      );
    }
  }

  Future<void> _onNextPage(
    SearchNextPageRequested event,
    Emitter<SearchState> emit,
  ) async {
    final current = state;
    if (current.status != SearchStatus.success || !current.hasMore) return;

    SearchState next({
      List<Movie>? movies,
      int? page,
      bool hasMore = true,
      bool isLoadingMore = false,
      AppFailure? failure,
    }) => SearchState(
      status: SearchStatus.success,
      query: current.query,
      movies: movies ?? current.movies,
      page: page ?? current.page,
      hasMore: hasMore,
      isLoadingMore: isLoadingMore,
      failure: failure,
    );

    final loading = next(isLoadingMore: true);
    emit(loading);
    try {
      final result = await _repository.search(
        current.query,
        page: current.page + 1,
      );
      // Uma nova busca começou enquanto a página carregava.
      if (state != loading) return;
      emit(
        next(
          movies: appendUnique(current.movies, result.movies),
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } on AppFailure catch (failure) {
      if (state == loading) emit(next(failure: failure));
    }
  }
}
