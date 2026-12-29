import 'package:fineva/data/data_export.dart';
import 'package:fineva/l10n/l10n.dart';
import 'package:fineva/utils/utils.dart';
import 'package:fineva/widgets/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets("a flat-rate sole proprietor's local tax: the way and the "
      "municipality's rate, at most 2%", (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var profile = const Profile(userType: UserType.soleProprietor);
    final formKey = GlobalKey<FormState>();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('hu'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Form(
              key: formKey,
              child: ListView(
                children: [
                  BusinessProfileForm(
                    profile: profile,
                    onChanged: (changed) => setState(() => profile = changed),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final scrollable = find.byType(Scrollable).first;
    // The general way's card.
    final general = find.textContaining('Előleg március 15-én');
    await tester.scrollUntilVisible(general, 200, scrollable: scrollable);
    await tester.ensureVisible(general);
    await tester.pumpAndSettle();
    await tester.tap(general);
    await tester.pumpAndSettle();
    expect(profile.localTaxMethod, LocalTaxMethod.general);

    final rate = find.widgetWithText(
      TextFormField,
      'Az önkormányzat adómértéke (%)',
    );
    await tester.scrollUntilVisible(rate, 200, scrollable: scrollable);
    await tester.ensureVisible(rate);
    await tester.pumpAndSettle();
    // 2% at first, with the locale's decimal comma.
    expect(find.descendant(of: rate, matching: find.text('2')), findsOneWidget);
    await tester.enterText(rate, '1,6');
    expect(profile.localTaxRate, 160);
    await tester.enterText(rate, '2.5');
    expect(profile.localTaxRate, 160);
    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('0 és 2 közötti szám'), findsOneWidget);
  });

  test('with EU reporting the EU VAT number follows the tax number until '
      'typed over', () {
    const profile = Profile(userType: UserType.soleProprietor);
    // Without EU reporting nothing is offered.
    expect(profile.withTaxNumber('10773381-2-44').euVatNumber, '');

    final eu = profile.copyWith(euReporting: true);
    final first = eu.withTaxNumber('10773381-2-44');
    expect(first.euVatNumber, 'HU10773381');
    // While typing: not valid, none.
    expect(first.withTaxNumber('1234567').euVatNumber, '');
    expect(first.withTaxNumber('12345676-1-11').euVatNumber, 'HU12345676');
    // Typed over: it stays.
    final typed = first.copyWith(euVatNumber: 'HU12345676');
    expect(typed.withTaxNumber('10773381-2-45').euVatNumber, 'HU12345676');
  });

  testWidgets('a new user: the EU VAT number is offered from the tax number '
      'on the same page, and follows it until typed over', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    var profile = const Profile(userType: UserType.soleProprietor);
    final formKey = GlobalKey<FormState>();
    // Both kept built, like on a tall screen.
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    UserTypeChoice(
                      profile: profile,
                      onChanged: (changed) => setState(() => profile = changed),
                    ),
                    BusinessProfileForm(
                      profile: profile,
                      onChanged: (changed) => setState(() => profile = changed),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final taxNumber = find.widgetWithText(TextFormField, 'Tax number');
    final euVatNumber = find.widgetWithText(TextFormField, 'EU VAT number');
    String shown() =>
        tester.state<FormFieldState<String>>(euVatNumber).value ?? '';
    Future<void> enter(Finder field, String text) async {
      await tester.ensureVisible(field);
      await tester.enterText(field, text);
      await tester.pumpAndSettle();
    }

    // Switched on before the tax number is given: nothing to offer yet.
    await tester.ensureVisible(find.text('EU reporting'));
    await tester.tap(find.text('EU reporting'));
    await tester.pumpAndSettle();
    expect(shown(), '');

    await enter(taxNumber, '10773381-2-44');
    expect(shown(), 'HU10773381');
    expect(profile.euVatNumber, 'HU10773381');
    await enter(taxNumber, '12345676-1-11');
    expect(shown(), 'HU12345676');
    expect(formKey.currentState!.validate(), isTrue);

    // Typed over with another's: red with the message at once.
    const differs =
        'It differs from your tax number: HU and its first 8 digits';
    Color? color() => tester
        .widget<EditableText>(
          find.descendant(of: euVatNumber, matching: find.byType(EditableText)),
        )
        .style
        .color;
    final error = Theme.of(tester.element(euVatNumber)).colorScheme.error;
    expect(find.text(differs), findsNothing);
    expect(color(), isNot(error));
    await enter(euVatNumber, 'hu 10773381');
    expect(profile.euVatNumber, 'HU10773381');
    expect(find.text(differs), findsOneWidget);
    expect(color(), error);

    // Another tax number: the one typed over stays, still different.
    await enter(taxNumber, '12345676-2-11');
    expect(shown(), 'hu 10773381');
    expect(profile.euVatNumber, 'HU10773381');
    expect(find.text(differs), findsOneWidget);
    expect(formKey.currentState!.validate(), isFalse);

    // The tax number it is of: no error.
    await enter(taxNumber, '10773381-2-44');
    expect(find.text(differs), findsNothing);
    expect(color(), isNot(error));
    expect(formKey.currentState!.validate(), isTrue);
  });
}
