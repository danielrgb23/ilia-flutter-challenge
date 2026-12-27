import '../../domain/entities/genre.dart';
import '../text_normalizer.dart';

/// O que o interpretador local entendeu de um pedido em texto livre.
class ParsedMood {
  const ParsedMood({
    this.genres = const {},
    this.excludedGenres = const {},
    this.minYear,
    this.maxYear,
    this.minRuntime,
    this.maxRuntime,
    this.minRating,
    this.titleQuery,
  });

  final Set<Genre> genres;
  final Set<Genre> excludedGenres;
  final int? minYear;
  final int? maxYear;
  final int? minRuntime;
  final int? maxRuntime;
  final double? minRating;

  /// Trecho entre aspas, tratado como busca por título.
  final String? titleQuery;

  bool get isEmpty =>
      genres.isEmpty &&
      excludedGenres.isEmpty &&
      minYear == null &&
      maxYear == null &&
      minRuntime == null &&
      maxRuntime == null &&
      minRating == null &&
      titleQuery == null;
}

/// Interpretador de regras do modo demonstração. Não é um modelo de IA:
/// reconhece gêneros, época, duração e nota por palavras-chave.
class MoodParser {
  MoodParser({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// Radicais sem acento, comparados com o início de cada palavra.
  static const _genreStems = <Genre, String>{
    Genre.comedy: r'leve\b|leves\b|divertid|engracad|rir\b|comedi|humor',
    Genre.romance: r'romanc|romantic|amor\b|namorad|casal\b|apaixonad',
    Genre.horror: r'terror|horror|medo\b|sustos?\b|assustad|assombr',
    Genre.action: r'acao\b|adrenalina|explos|luta\b|lutas\b',
    Genre.adventure: r'aventur',
    Genre.animation: r'animacao|animacoes|desenho',
    Genre.family: r'famili|criancas?\b|infanti[ls]|filhos\b',
    Genre.scienceFiction:
        r'ficcao cientifica|sci-?fi\b|espacia[li]|espaco\b|futurist|robos?\b',
    Genre.thriller: r'suspense|tensao\b|tenso\b|thriller',
    Genre.mystery: r'misteri|detetive|investiga',
    Genre.drama: r'dramas?\b|dramatic|chorar\b|emocionante|triste',
    Genre.crime: r'crimes?\b|criminos|mafia',
    Genre.fantasy: r'fantasi|magia\b|magic',
    Genre.war: r'guerra',
    Genre.history: r'historic|de epoca\b',
    Genre.music: r'musica\b|musicas\b|musical|musicais',
    Genre.documentary: r'documentari',
    Genre.western: r'faroeste|western|cowboy',
  };

  static final _genrePatterns = {
    for (final MapEntry(:key, :value) in _genreStems.entries)
      key: RegExp('\\b(?:$value)'),
  };

  /// "sem terror", "nada muito triste", "não quero terror", "nem suspense".
  static final _negation = RegExp(
    r'\b(?:sem|nem|menos|exceto|nada|nao (?:quero|gosto|seja)|evit\w+)'
    r'(?: (?:ser|filmes?|muit[oa]|de|um|uma|nada))*\s+$',
  );

  /// "2h", "2h30", "2 horas e 15 min", "1,5h", "2 horas e meia".
  static final _hours = RegExp(
    r'\b(\d{1,2}(?:[.,]5)?) ?(?:h|horas?)(?: ?e ?| )?'
    r'(?:(\d{1,2})(?: ?(?:min\w*|m))?|(meia))?\b',
  );
  static final _hoursInWords = RegExp(r'\b(uma|duas|tres) horas?( e meia)?\b');
  static final _minutes = RegExp(r'\b(\d{2,3}) ?min');

  ParsedMood parse(String request) {
    final quoted = RegExp('["“”]([^"“”]+)["“”]').firstMatch(request);
    final title = quoted?.group(1)?.trim();
    final text = normalizeText(
      quoted == null
          ? request
          : request.replaceRange(quoted.start, quoted.end, ' '),
    );
    final (genres, excluded) = _genres(text);
    final (minYear, maxYear) = _years(text);
    final (minRuntime, maxRuntime) = _runtime(text);
    return ParsedMood(
      genres: genres,
      excludedGenres: excluded,
      minYear: minYear,
      maxYear: maxYear,
      minRuntime: minRuntime,
      maxRuntime: maxRuntime,
      minRating: _rating(text),
      titleQuery: title == null || title.isEmpty ? null : title,
    );
  }

  (Set<Genre>, Set<Genre>) _genres(String text) {
    final wanted = <Genre>{};
    final excluded = <Genre>{};
    for (final MapEntry(key: genre, value: pattern) in _genrePatterns.entries) {
      for (final match in pattern.allMatches(text)) {
        final negated = _negation.hasMatch(text.substring(0, match.start));
        (negated ? excluded : wanted).add(genre);
      }
    }
    return (wanted.difference(excluded), excluded);
  }

  (int?, int?) _years(String text) {
    final decade = RegExp(r'\b(?:anos|decada de) (\d{4}|\d{2})\b')
        .firstMatch(text);
    if (decade != null) {
      final value = int.parse(decade.group(1)!);
      final start = switch (value) {
        >= 100 => value,
        >= 30 => 1900 + value,
        _ => 2000 + value,
      };
      return (start, start + 9);
    }

    const year = r'(18[7-9]\d|19\d{2}|20\d{2})\b';
    int? capture(String prefix) {
      final match = RegExp('\\b(?:$prefix) $year').firstMatch(text);
      return match == null ? null : int.parse(match.group(1)!);
    }

    final range = RegExp('\\bentre $year e $year').firstMatch(text);
    if (range != null) {
      final years = [int.parse(range.group(1)!), int.parse(range.group(2)!)]
        ..sort();
      return (years.first, years.last);
    }

    final after = capture('depois de|apos');
    final from = capture('a partir de|desde');
    final before = capture('antes de');
    final until = capture('ate');
    final min = from ?? (after == null ? null : after + 1);
    final max = until ?? (before == null ? null : before - 1);
    if (min != null || max != null) return (min, max);

    final exact = capture('de|em|do ano de|do ano');
    if (exact != null) return (exact, exact);

    if (RegExp(r'\b(?:recentes?|atua[li]s?|lancamentos?)\b').hasMatch(text)) {
      return (_clock().year - 3, null);
    }
    if (RegExp(r'\b(?:antig[oa]s?|classic[oa]s?)\b').hasMatch(text)) {
      return (null, 1989);
    }
    return (null, null);
  }

  (int?, int?) _runtime(String text) {
    final matches = <(int, int)>[];
    final hourSpans = <(int, int)>[];
    for (final match in _hours.allMatches(text)) {
      final hours = double.parse(match.group(1)!.replaceFirst(',', '.'));
      final extra = match.group(3) != null
          ? 30
          : int.parse(match.group(2) ?? '0');
      hourSpans.add((match.start, match.end));
      matches.add((match.start, (hours * 60).round() + extra));
    }
    for (final match in _hoursInWords.allMatches(text)) {
      final hours = const {'uma': 1, 'duas': 2, 'tres': 3}[match.group(1)]!;
      matches.add((
        match.start,
        hours * 60 + (match.group(2) == null ? 0 : 30),
      ));
    }
    for (final match in _minutes.allMatches(text)) {
      // Em "2h30min", os 30 minutos já foram contados junto com as horas.
      final counted = hourSpans.any(
        (span) => match.start >= span.$1 && match.start < span.$2,
      );
      if (!counted) matches.add((match.start, int.parse(match.group(1)!)));
    }

    int? min;
    int? max;
    final minimum = RegExp(
      r'\b(?:mais de|acima de|no minimo|pelo menos|a partir de)\s+$',
    );
    for (final (start, minutes) in matches) {
      if (minutes <= 0) continue;
      if (minimum.hasMatch(text.substring(0, start))) {
        min = minutes;
      } else {
        max = minutes;
      }
    }
    if (max == null &&
        RegExp(r'\b(?:curt[oa]s?|rapid[oa]s?)\b').hasMatch(text)) {
      max = 100;
    }
    return (min, max);
  }

  double? _rating(String text) {
    final match = RegExp(
      r'\bnota (?:(?:acima|maior|minima|a partir) (?:de |que )?)?'
      r'(\d{1,2}(?:[.,]\d)?)\b',
    ).firstMatch(text);
    if (match != null) {
      final value = double.parse(match.group(1)!.replaceFirst(',', '.'));
      if (value <= 10) return value;
    }
    return RegExp(
          r'\b(?:bem avaliad|bem votad|premiad|melhores\b|otim[oa]s?\b)',
        ).hasMatch(text)
        ? 7.5
        : null;
  }
}
