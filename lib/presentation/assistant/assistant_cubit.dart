import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/app_failure.dart';
import '../../domain/assistant/movie_assistant.dart';

sealed class AssistantState extends Equatable {
  const AssistantState();

  @override
  List<Object?> get props => const [];
}

final class AssistantIdle extends AssistantState {
  const AssistantIdle();
}

final class AssistantThinking extends AssistantState {
  const AssistantThinking();
}

final class AssistantAnswered extends AssistantState {
  const AssistantAnswered(this.answer);

  final AssistantAnswer answer;

  @override
  List<Object?> get props => [answer];
}

final class AssistantFailed extends AssistantState {
  const AssistantFailed(this.request, this.failure);

  /// Pedido que falhou, para tentar de novo.
  final String request;
  final AppFailure failure;

  @override
  List<Object?> get props => [request, failure];
}

class AssistantCubit extends Cubit<AssistantState> {
  AssistantCubit(this._assistant) : super(const AssistantIdle());

  final MovieAssistant _assistant;

  AssistantMode get mode => _assistant.mode;

  Future<void> ask(String request) async {
    final text = request.trim();
    if (text.isEmpty || state is AssistantThinking) return;
    emit(const AssistantThinking());
    AssistantState result;
    try {
      result = AssistantAnswered(await _assistant.recommend(text));
    } on AppFailure catch (failure) {
      result = AssistantFailed(text, failure);
    }
    if (!isClosed) emit(result);
  }
}
