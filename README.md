# Cine Catálogo

[![CI](https://github.com/danielrgb23/ilia-flutter-challenge/actions/workflows/ci.yml/badge.svg)](https://github.com/danielrgb23/ilia-flutter-challenge/actions/workflows/ci.yml)

> **In short:** a Flutter movie catalog (TMDB API) with a "what should I watch today?" assistant. The assistant only recommends movies returned by its own tools; made-up IDs are discarded. It runs with no keys, using fictional movies and a local rule-based interpreter. Gemini, through Firebase AI Logic, is optional.

Catálogo de filmes em Flutter com um assistente que transforma um pedido como "algo leve, até 2h, anos 90" em sugestões que existem de fato no catálogo.

| Início | Assistente | Detalhes |
|---|---|---|
| ![Tela inicial em modo demonstração, com as faixas Em breve, Em cartaz e Populares](docs/screenshots/inicio-escuro.png) | ![Assistente com três comédias dos anos 90 e as consultas feitas](docs/screenshots/assistente.png) | ![Detalhes de um filme fictício, com gêneros, data, duração e sinopse](docs/screenshots/detalhes.png) |

As imagens são geradas pelas telas reais em modo demonstração (`tool/screenshots_test.dart`). Os filmes são fictícios.

## Funcionalidades

- Listas de próximos lançamentos, em cartaz, populares e mais bem avaliados, com rolagem infinita.
- Busca por título.
- Detalhes com gêneros, duração, nota, sinopse e trailer do YouTube, quando existe.
- Assistente "O que assistir hoje?".
- Modo demonstração com 52 filmes fictícios e cartazes desenhados pelo app.
- Tema claro e escuro, e estados de carregamento, vazio e erro com nova tentativa.

## Como rodar

```bash
git clone https://github.com/danielrgb23/ilia-flutter-challenge.git && cd ilia-flutter-challenge
flutter pub get
flutter run
```

Requer Flutter 3.50 ou mais recente. Sem configuração, o app abre em modo demonstração, com aviso na tela.

Para usar o catálogo real, copie `env.example.json` para `env.json`, preencha `TMDB_TOKEN` com o [token de leitura da API](https://developer.themoviedb.org/docs/authentication-application) e rode:

```bash
flutter run --dart-define-from-file=env.json
```

O `env.json` está no `.gitignore`. Valores de `--dart-define` ficam dentro do app compilado, então não distribua um APK com o seu token.

## Arquitetura

```mermaid
flowchart TD
    subgraph presentation
        UI[Telas] --> B[MovieListBloc, SearchBloc, DetailsCubit]
        UI --> AC[AssistantCubit]
    end
    subgraph domain
        R{{MovieRepository}}
        A{{MovieAssistant}}
        T[MovieToolbox] --> R
    end
    subgraph data
        TMDB[TmdbMovieRepository]
        DEMO[DemoMovieRepository]
        RULES[DemoMovieAssistant]
        LLM[LlmMovieAssistant] --> G[GeminiSession]
    end
    B --> R
    AC --> A
    R -.-> TMDB
    R -.-> DEMO
    A -.-> RULES
    A -.-> LLM
    RULES --> T
    LLM --> T
```

Linhas tracejadas ligam cada contrato às suas implementações, escolhidas pela configuração em `lib/core/di/injector.dart`.

## Como a IA funciona

O assistente não responde de memória. Ele consulta o catálogo por três ferramentas (descobrir por filtros, buscar por título e ver detalhes). O app só exibe filmes que essas ferramentas devolveram naquele pedido e mostra as consultas em "Como cheguei nisso".

| | `demo` (padrão) | `gemini` |
|---|---|---|
| Quem interpreta o pedido | Regras locais, sem modelo de IA | Gemini, pelo Firebase AI Logic |
| Rede e custo | Nenhum além do catálogo | Até 6 chamadas ao modelo por pedido, na cota ou no plano do seu projeto Firebase |
| Ativação | Nenhuma | `AI_PROVIDER=gemini` e as variáveis `FIREBASE_*` |

Para usar o Gemini, crie um projeto Firebase, ative o AI Logic com a Gemini Developer API e preencha as variáveis de `env.example.json`. Consulte os [preços e cotas](https://ai.google.dev/gemini-api/docs/pricing) antes. No nível gratuito, o Google usa o conteúdo enviado para melhorar os produtos dele. Em um app publicado, ative também o [App Check](https://firebase.google.com/docs/ai-logic/app-check), que este projeto não configura.

Os termos do TMDB têm restrições ao uso com IA. Por isso, Gemini e catálogo real não funcionam juntos sem uma liberação explícita ([ADR 3](docs/adr/0003-dados-do-tmdb-e-ia.md)).

## Testes e CI

```bash
flutter test
```

Os testes cobrem a API do TMDB com respostas simuladas, o catálogo fictício, a paginação, a busca, o interpretador, as ferramentas, a conversa com um modelo falso (IDs inventados, saída malformada, queda de rede) e as telas principais.

O CI verifica formatação, análise estática e testes, e compila o APK de debug e a versão web.

## Decisões e limitações

- [ADR 1](docs/adr/0001-lista-parametrizada-por-categoria.md): as quatro listas usam uma só implementação, no lugar de 44 arquivos quase iguais.
- [ADR 2](docs/adr/0002-ferramentas-compartilhadas-pelo-assistente.md): recomendações por ferramentas, com validação no app.
- [ADR 3](docs/adr/0003-dados-do-tmdb-e-ia.md): dados do TMDB não vão para o Gemini por padrão.
- [Spec do assistente](docs/specs/o-que-assistir-hoje.md).

Limitações:

- O CI compila Android e web, mas não executa o app em aparelho. O iOS está configurado e não foi compilado. As pastas de desktop foram removidas.
- As chamadas reais ao TMDB e ao Gemini não fazem parte dos testes automatizados.
- Não há cache em disco: sem rede, o catálogo real não abre.
- O interpretador local entende gênero, época, duração e nota por palavras-chave, em português.

## Origem e créditos

O projeto começou como um desafio técnico para uma vaga e foi reescrito em 2026.

This product uses the TMDB API but is not endorsed or certified by TMDB.
