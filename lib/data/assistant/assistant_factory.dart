import '../../core/config/app_config.dart';
import '../../domain/assistant/movie_assistant.dart';
import '../../domain/repositories/movie_repository.dart';
import 'demo_movie_assistant.dart';
import 'gemini_session.dart';
import 'llm_movie_assistant.dart';
import 'unavailable_movie_assistant.dart';

MovieAssistant createAssistant(AppConfig config, MovieRepository repository) {
  switch (config.aiProvider) {
    case 'demo':
      return DemoMovieAssistant(repository);
    case 'gemini':
      final missing = config.missingFirebaseKeys;
      if (missing.isNotEmpty) {
        return UnavailableMovieAssistant(
          'O modo Gemini precisa destas variáveis: ${missing.join(', ')}.',
        );
      }
      if (!config.usesDemoCatalog && !config.aiAllowTmdb) {
        return const UnavailableMovieAssistant(
          'Os termos do TMDB restringem o uso dos dados com IA. Rode sem '
          'TMDB_TOKEN ou, se tiver autorização, defina AI_ALLOW_TMDB=true.',
        );
      }
      return LlmMovieAssistant(repository, () => GeminiSession.create(config));
    default:
      return UnavailableMovieAssistant(
        'AI_PROVIDER inválido: "${config.aiProvider}". Use demo ou gemini.',
      );
  }
}
