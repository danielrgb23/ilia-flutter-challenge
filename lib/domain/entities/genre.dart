/// Gêneros de filme. Os identificadores são os mesmos usados pelo TMDB, para
/// que o catálogo real e o de demonstração compartilhem os filtros.
enum Genre {
  action(28, 'Ação'),
  adventure(12, 'Aventura'),
  animation(16, 'Animação'),
  comedy(35, 'Comédia'),
  crime(80, 'Crime'),
  documentary(99, 'Documentário'),
  drama(18, 'Drama'),
  family(10751, 'Família'),
  fantasy(14, 'Fantasia'),
  history(36, 'História'),
  horror(27, 'Terror'),
  music(10402, 'Música'),
  mystery(9648, 'Mistério'),
  romance(10749, 'Romance'),
  scienceFiction(878, 'Ficção científica'),
  thriller(53, 'Suspense'),
  war(10752, 'Guerra'),
  western(37, 'Faroeste');

  const Genre(this.id, this.label);

  final int id;
  final String label;

  static Genre? fromId(int id) {
    for (final genre in values) {
      if (genre.id == id) return genre;
    }
    return null;
  }

  /// Busca pelo nome do enum (`comedy`), que é o valor exposto às ferramentas.
  static Genre? fromName(String name) {
    for (final genre in values) {
      if (genre.name == name) return genre;
    }
    return null;
  }
}
