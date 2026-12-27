import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/entities/movie.dart';
import '../../domain/repositories/movie_repository.dart';

sealed class DetailsState extends Equatable {
  const DetailsState();

  @override
  List<Object?> get props => const [];
}

final class DetailsLoading extends DetailsState {
  const DetailsLoading();
}

final class DetailsLoaded extends DetailsState {
  const DetailsLoaded(this.details);

  final MovieDetails details;

  @override
  List<Object?> get props => [details];
}

final class DetailsFailed extends DetailsState {
  const DetailsFailed(this.failure);

  final AppFailure failure;

  @override
  List<Object?> get props => [failure];
}

class DetailsCubit extends Cubit<DetailsState> {
  DetailsCubit(this._repository) : super(const DetailsLoading());

  final MovieRepository _repository;

  Future<void> load(int movieId) async {
    emit(const DetailsLoading());
    DetailsState result;
    try {
      result = DetailsLoaded(await _repository.fetchDetails(movieId));
    } on AppFailure catch (failure) {
      result = DetailsFailed(failure);
    }
    // A tela pode ter sido fechada durante a requisição.
    if (!isClosed) emit(result);
  }
}
