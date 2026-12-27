---
name: nova-ferramenta-do-assistente
description: Adiciona ou altera uma ferramenta que o assistente "O que assistir hoje?" usa sobre o catálogo (novo filtro, nova consulta). Use quando o pedido envolver MovieToolbox, discover_movies, search_movies, get_movie_details ou a declaração de funções do Gemini.
---

# Nova ferramenta do assistente

O modo demonstração e o Gemini compartilham as ferramentas. Mudar só um lado deixa os dois diferentes.

1. **Requisito:** atualize a tabela de ferramentas em `docs/specs/o-que-assistir-hoje.md`.
2. **Repositório:** se a consulta não existir, amplie `MovieRepository` ou `MovieFilter` e implemente em `TmdbMovieRepository` e `DemoMovieRepository`. Confira o parâmetro na documentação do TMDB.
3. **Ferramenta:** em `MovieToolbox`, valide cada argumento (eles vêm de um modelo). Argumento inválido devolve `{'error': ...}`; falha do catálogo é propagada. Registre os filmes devolvidos passando por `_movies`, senão a recomendação deles será recusada.
4. **Gemini:** declare o nome, os parâmetros e os opcionais em `GeminiSession._declarations`.
5. **Demonstração:** ensine o `MoodParser` a reconhecer o pedido e envie o argumento em `DemoMovieAssistant._discoverArgs`.
6. **Testes:** `movie_toolbox_test` (válido e inválido), `mood_parser_test`, `tmdb_movie_repository_test` (parâmetros da URL) e `demo_movie_repository_test`.
7. Rode `dart format . && flutter analyze && flutter test`.
