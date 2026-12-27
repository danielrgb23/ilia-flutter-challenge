# Cine Catálogo

App Flutter de catálogo de filmes (TMDB ou dados fictícios) com um assistente de sugestões.

## Stack

Flutter 3.50.4, Dart 3.14, `material_ui` (Material 3), `flutter_bloc`, `get_it`, `dio`, `firebase_ai`.

## Comandos

```bash
flutter pub get
flutter run                                          # demonstração, sem chaves
flutter run --dart-define-from-file=env.json         # com chaves (copie env.example.json)
dart format . && flutter analyze && flutter test     # o mesmo que o CI exige
flutter build apk --debug
flutter test tool/screenshots_test.dart --update-goldens   # refaz docs/screenshots
```

## Estrutura

- `lib/core`: configuração (`--dart-define`), injeção de dependências, falhas, tema.
- `lib/domain`: entidades, `MovieRepository`, contrato `MovieAssistant` e `MovieToolbox`.
- `lib/data`: TMDB, catálogo fictício, interpretador local e Gemini.
- `lib/presentation`: uma pasta por tela, com seu bloc ou cubit.
- `assets/demo/movies.json`: filmes fictícios, no formato JSON do TMDB mais `categories`.
- `docs/adr` e `docs/specs`: decisões e requisitos. Leia antes de mudar o assistente.

## Regras

- Importe `package:material_ui/material_ui.dart`; `package:flutter/material.dart` está obsoleto no Flutter 3.50.
- Nova lista de filmes é um valor em `MovieCategory`, não uma classe nova.
- Repositórios e assistentes lançam apenas `AppFailure`. A interface sempre trata carregando, vazio e erro com nova tentativa.
- O assistente só acessa filmes por `MovieToolbox`. Nunca exiba filme ou dado vindo do texto do modelo.
- Chaves só por `--dart-define`. Nunca em código, log, teste ou documentação.
- Dados do TMDB não vão para o Gemini sem `AI_ALLOW_TMDB=true` (`docs/adr/0003`).
- Testes não usam rede: `test/support/fakes.dart`.
- Textos da interface em português.

## Não edite

- `AboutScreen.tmdbNotice`: texto exigido pelo TMDB.
- `pubspec.lock` à mão, `ios/Runner.xcodeproj` e arquivos gerados.
- `docs/screenshots/*.png`: use o comando acima.
