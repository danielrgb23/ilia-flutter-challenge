import 'package:cine_catalogo/data/assistant/mood_parser.dart';
import 'package:cine_catalogo/domain/entities/genre.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final parser = MoodParser(clock: () => DateTime(2026, 12, 27));

  test('interpreta gênero, duração e década no mesmo pedido', () {
    final mood = parser.parse('Algo leve, até 2h, anos 90');
    expect(mood.genres, {Genre.comedy});
    expect(mood.maxRuntime, 120);
    expect((mood.minYear, mood.maxYear), (1990, 1999));
  });

  group('gêneros', () {
    const cases = {
      'Comédia romântica': {Genre.comedy, Genre.romance},
      'ficção científica no espaço': {Genre.scienceFiction},
      'desenho para as crianças': {Genre.animation, Genre.family},
      'um filme de animação': {Genre.animation},
      'uma história bonita': <Genre>{},
    };
    for (final MapEntry(key: text, value: genres) in cases.entries) {
      test(text, () => expect(parser.parse(text).genres, genres));
    }

    const negations = {
      'suspense sem terror': ({Genre.thriller}, {Genre.horror}),
      'nada muito triste': (<Genre>{}, {Genre.drama}),
      'não quero filme de guerra': (<Genre>{}, {Genre.war}),
      'ação, sem romance nem drama': (
        {Genre.action},
        {Genre.romance, Genre.drama},
      ),
    };
    for (final MapEntry(key: text, value: expected) in negations.entries) {
      test(text, () {
        final mood = parser.parse(text);
        expect(mood.genres, expected.$1);
        expect(mood.excludedGenres, expected.$2);
      });
    }
  });

  group('duração', () {
    const cases = <String, (int?, int?)>{
      'até 2h': (null, 120),
      'até 2h30': (null, 150),
      '2 horas e 15 minutos': (null, 135),
      'menos de 90 minutos': (null, 90),
      'no máximo 1,5h': (null, 90),
      'uma hora e meia': (null, 90),
      'mais de 2 horas': (120, null),
      'algo curto': (null, 100),
      'qualquer coisa': (null, null),
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      test(text, () {
        final mood = parser.parse(text);
        expect((mood.minRuntime, mood.maxRuntime), expected);
      });
    }
  });

  group('época', () {
    const cases = <String, (int?, int?)>{
      'anos 80': (1980, 1989),
      'anos 2000': (2000, 2009),
      'década de 10': (2010, 2019),
      'entre 2005 e 1995': (1995, 2005),
      'depois de 2010': (2011, null),
      'antes de 2000': (null, 1999),
      'de 1994': (1994, 1994),
      'algo recente': (2023, null),
      'um clássico': (null, 1989),
    };
    for (final MapEntry(key: text, value: expected) in cases.entries) {
      test(text, () {
        final mood = parser.parse(text);
        expect((mood.minYear, mood.maxYear), expected);
      });
    }
  });

  test('nota explícita e "bem avaliado"', () {
    expect(parser.parse('nota acima de 8').minRating, 8);
    expect(parser.parse('drama bem avaliado').minRating, 7.5);
  });

  test('trecho entre aspas vira busca por título', () {
    final mood = parser.parse('quero ver "Guerra de Papel"');
    expect(mood.titleQuery, 'Guerra de Papel');
    expect(mood.genres, isEmpty);
  });

  test('pedido sem pistas fica vazio', () {
    expect(parser.parse('me surpreenda').isEmpty, isTrue);
  });
}
