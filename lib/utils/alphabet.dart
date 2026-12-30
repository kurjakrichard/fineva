const Map<String, String> _base = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ő': 'ö',
  'ű': 'ü',
};

/// The letters of their own that come after the one they start with.
final _own = RegExp('dzs|cs|dz|gy|ly|ny|sz|ty|zs|ö|ü');

/// What [text] is sorted by in the Hungarian alphabet: case ignored, a long
/// vowel as the short one (á = a, ő = ö), ö after o, ü after u, and the
/// letters of two or three characters after the one they start with (cukor,
/// csomag). It doesn't know compound words.
String alphabetKey(String text) => text
    .trim()
    .toLowerCase()
    .replaceAllMapped(RegExp('[áéíóúőű]'), (m) => _base[m[0]]!)
    .replaceAllMapped(
      _own,
      // \u007f is after every letter.
      (m) => switch (m[0]!) {
        'ö' => 'o\u007f',
        'ü' => 'u\u007f',
        'dzs' => 'd\u007f\u007f',
        final letters => '${letters[0]}\u007f',
      },
    );
