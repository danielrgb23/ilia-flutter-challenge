# 3. Dados do TMDB não vão para o Gemini por padrão

**Status:** aceita (dezembro de 2026), sujeita à leitura dos termos pelo responsável

## Contexto

Os [termos de uso da API do TMDB](https://www.themoviedb.org/api-terms-of-use) têm uma cláusula que restringe o uso da API e do conteúdo em aplicações baseadas em IA. A página dos termos não pôde ser lida durante este trabalho; a informação veio de discussões públicas de outros projetos, que relatam dúvida sobre o alcance da cláusula e não registram resposta oficial.

## Decisão

- Com `TMDB_TOKEN` e `AI_PROVIDER=gemini` ao mesmo tempo, o assistente fica indisponível e explica o motivo.
- `AI_ALLOW_TMDB=true` libera a combinação. Só deve ser usada depois de ler os termos ou obter autorização.
- O Gemini funciona normalmente sobre o catálogo fictício, que pertence ao projeto.
- O interpretador local continua disponível com o catálogo do TMDB, porque não usa modelo de IA.

## Consequências

- A demonstração da IA com modelo real usa filmes fictícios, a menos que o responsável libere.
- Se o TMDB confirmar que o uso é permitido, basta remover a trava em `assistant_factory.dart`.
