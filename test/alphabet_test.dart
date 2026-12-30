import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/utils/utils.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<String> sorted(String locale, List<String> names) => [
    for (final category
        in lookupAppLocalizations(Locale(locale)).sortedCategories([
          for (final name in names)
            EntryCategory(name: name, type: EntryType.expense),
        ]))
      category.name,
  ];

  test('Hungarian alphabetical order', () {
    const names = [
      'Autó', 'állat', 'Cukor', 'Csomag', 'Edzés', 'Élelmiszer', 'Gumi', //
      'Gyógyszer', 'Oktatás', 'Óvoda', 'Öltözködés', 'Őr', 'Ruha', 'Sütemény',
      'Számla', 'Utazás', 'Üzemanyag', 'Zene', 'Zsebpénz',
    ];
    expect(sorted('hu', names.reversed.toList()), [
      'állat', 'Autó', ...names.skip(2), //
    ]);
  });

  test('a built-in one by its name in the language', () {
    final builtIns = BuiltInCategories.current.ofSet(BuiltInSet.personal);
    List<String> names(String locale) {
      final l10n = lookupAppLocalizations(Locale(locale));
      return [
        for (final c in l10n.sortedCategories(builtIns)) l10n.categoryName(c),
      ];
    }

    for (final (locale, key) in [
      ('en', (String name) => name.toLowerCase()),
      ('hu', alphabetKey),
    ]) {
      final keys = names(locale).map(key).toList();
      expect(keys, [...keys]..sort());
    }
    expect(names('hu'), isNot(names('en')));
  });
}
