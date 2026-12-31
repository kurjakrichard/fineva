// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hungarian (`hu`).
class AppLocalizationsHu extends AppLocalizations {
  AppLocalizationsHu([String locale = 'hu']) : super(locale);

  @override
  String get appTitle => 'Fineva';

  @override
  String get tagline => 'Pénzügyeid rendben';

  @override
  String get accounts => 'Számlák';

  @override
  String get categories => 'Kategóriák';

  @override
  String get settings => 'Beállítások';

  @override
  String get entries => 'Tételek';

  @override
  String get balance => 'Egyenleg';

  @override
  String get income => 'Bevétel';

  @override
  String get expense => 'Kiadás';

  @override
  String get addEntry => 'Új tétel';

  @override
  String get editEntry => 'Tétel szerkesztése';

  @override
  String get amount => 'Összeg';

  @override
  String get amountInvalid => 'Adj meg nullánál nagyobb összeget';

  @override
  String get account => 'Számla';

  @override
  String get category => 'Kategória';

  @override
  String get noCategory => 'Nincs kategória';

  @override
  String get date => 'Dátum';

  @override
  String get note => 'Megjegyzés';

  @override
  String get save => 'Mentés';

  @override
  String get cancel => 'Mégse';

  @override
  String get delete => 'Törlés';

  @override
  String get saveError => 'A mentés nem sikerült';

  @override
  String get deleteError => 'A törlés nem sikerült';

  @override
  String get deleteEntryConfirm => 'Törlöd ezt a tételt?';

  @override
  String get noEntries => 'Még nincs tétel. A + gombbal adhatsz hozzá.';

  @override
  String get noAccounts =>
      'Bevételek és kiadások rögzítéséhez először adj hozzá egy számlát.';

  @override
  String get addAccount => 'Új számla';

  @override
  String get editAccount => 'Számla szerkesztése';

  @override
  String get name => 'Név';

  @override
  String get nameRequired => 'A név megadása kötelező';

  @override
  String get accountType => 'Típus';

  @override
  String get accountTypeCash => 'Készpénz';

  @override
  String get accountTypeBank => 'Bankszámla';

  @override
  String get accountTypeCard => 'Bankkártya';

  @override
  String get accountTypeSavings => 'Megtakarítás';

  @override
  String get currency => 'Pénznem';

  @override
  String currencyName(String code) {
    String _temp0 = intl.Intl.selectLogic(code, {
      'HUF': 'forint',
      'EUR': 'euró',
      'USD': 'amerikai dollár',
      'GBP': 'angol font',
      'CHF': 'svájci frank',
      'CZK': 'cseh korona',
      'PLN': 'lengyel zloty',
      'RON': 'román lej',
      'SEK': 'svéd korona',
      'NOK': 'norvég korona',
      'DKK': 'dán korona',
      'ISK': 'izlandi korona',
      'TRY': 'török líra',
      'JPY': 'japán jen',
      'CNY': 'kínai jüan',
      'HKD': 'hongkongi dollár',
      'KRW': 'dél-koreai von',
      'SGD': 'szingapúri dollár',
      'INR': 'indiai rúpia',
      'IDR': 'indonéz rúpia',
      'MYR': 'maláj ringgit',
      'PHP': 'fülöp-szigeteki peso',
      'THB': 'thai baht',
      'ILS': 'izraeli sékel',
      'AUD': 'ausztrál dollár',
      'NZD': 'új-zélandi dollár',
      'CAD': 'kanadai dollár',
      'MXN': 'mexikói peso',
      'BRL': 'brazil reál',
      'ZAR': 'dél-afrikai rand',
      'other': '$code',
    });
    return '$_temp0';
  }

  @override
  String get initialBalance => 'Nyitó egyenleg';

  @override
  String get initialBalanceInvalid => 'Adj meg egy számot';

  @override
  String deleteAccountConfirm(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Törlöd ezt a számlát ($name) és a hozzá tartozó $count tételt?',
      zero: 'Törlöd ezt a számlát: $name?',
    );
    return '$_temp0';
  }

  @override
  String get addCategory => 'Új kategória';

  @override
  String get editCategory => 'Kategória szerkesztése';

  @override
  String get deleteCategoryConfirm =>
      'Törlöd ezt a kategóriát? A tételei megmaradnak, kategória nélkül.';

  @override
  String get color => 'Szín';

  @override
  String get language => 'Nyelv';

  @override
  String get theme => 'Téma';

  @override
  String get themeSystem => 'Az eszköz beállítása szerint';

  @override
  String get themeLight => 'Világos';

  @override
  String get themeDark => 'Sötét';

  @override
  String errorMessage(String message) {
    return 'Hiba történt: $message';
  }

  @override
  String loadError(String message) {
    return 'Az adatokat nem sikerült betölteni: $message';
  }

  @override
  String get welcomeTitle => 'Üdv a Finevában!';

  @override
  String get welcomeText => 'Állítsuk be néhány lépésben.';

  @override
  String get usageTitle => 'Mire használod a Finevát?';

  @override
  String get userTypePersonal => 'Egyéni pénzügyek';

  @override
  String get userTypePersonalText => 'Saját bevételeid, kiadásaid és számláid';

  @override
  String get userTypeSoleProprietor => 'Egyéni vállalkozói pénzügyek';

  @override
  String get userTypeSoleProprietorText =>
      'Vállalkozásod bevételei és kiadásai, az adózásodhoz igazítva';

  @override
  String get businessTitle => 'A vállalkozásod';

  @override
  String get taxRegime => 'Adózás';

  @override
  String get taxRegimeItemized => 'Vállalkozói SZJA (sima)';

  @override
  String get taxRegimeItemizedText => 'A tényleges, igazolt költségeid alapján';

  @override
  String get taxRegimeFlatRate => 'Átalányadó';

  @override
  String get taxRegimeFlatRateText =>
      'A bevételből a költséghányad levonásával';

  @override
  String get taxRegimeKata => 'KATA';

  @override
  String get taxRegimeKataText =>
      'Tételes havi adó, magánszemélyek felé értékesítéshez';

  @override
  String get vat => 'ÁFA';

  @override
  String get vatRegistered => 'Áfás';

  @override
  String get vatRegisteredText => 'Áfát számolsz fel és áfabevallást adsz be';

  @override
  String get vatExempt => 'Nem áfás (alanyi adómentes)';

  @override
  String get vatExemptText =>
      'Az éves bevételed az alanyi adómentesség határa alatt van';

  @override
  String get euReporting => 'Közösségi bevallás';

  @override
  String get euReportingText =>
      'Közösségi adószám, összesítő nyilatkozat az EU-s ügyletekről';

  @override
  String get back => 'Vissza';

  @override
  String get next => 'Tovább';

  @override
  String get getStarted => 'Kezdés';

  @override
  String get profile => 'Profil';

  @override
  String get dashboard => 'Áttekintés';

  @override
  String get latestEntries => 'Legutóbbi tételek';

  @override
  String get allEntries => 'Összes tétel';

  @override
  String get detailsTitle => 'Adataid';

  @override
  String get address => 'Cím';

  @override
  String get addressHint => '1234 Budapest, Fő utca 1.';

  @override
  String get taxId => 'Adóazonosító jel';

  @override
  String get taxIdHelper => '8-cal kezdődő 10 jegyű szám, az adókártyádon';

  @override
  String get taxIdInvalid => 'Érvénytelen adóazonosító jel';

  @override
  String get taxNumber => 'Adószám';

  @override
  String get taxNumberInvalid => 'Érvénytelen adószám (12345678-1-12)';

  @override
  String get statistics => 'Statisztika';

  @override
  String get newUser => 'Új felhasználó';

  @override
  String get newUserText =>
      'Fineva beállítása valaki másnak, saját számlákkal és tételekkel';

  @override
  String get deleteUser => 'Felhasználó törlése';

  @override
  String deleteUserConfirm(String name) {
    return 'Törlöd $name felhasználót az összes számlájával, tételével és kategóriájával együtt?';
  }

  @override
  String get switchUser => 'Felhasználóváltás';

  @override
  String get unnamedUser => 'Névtelen felhasználó';

  @override
  String get whoUses => 'Ki használja most a Finevát?';

  @override
  String get welcomeBackTitle => 'Üdv újra!';

  @override
  String get welcomeBackText =>
      'Válaszd ki a felhasználót, aztán nézd át az adatokat. A Kihagyás egyből továbbvisz.';

  @override
  String get skip => 'Kihagyás';

  @override
  String get onboardingAtStart => 'Bevezető minden indításkor';

  @override
  String get onboardingAtStartText =>
      'Indításkor felhasználóválasztás és az adatok átnézése';

  @override
  String get data => 'Adatok';

  @override
  String get backup => 'Adatok mentése';

  @override
  String get backupText => 'Minden felhasználó adatainak mentése egy fájlba';

  @override
  String get backupSaved => 'A mentés elkészült';

  @override
  String get backupError => 'A mentést nem sikerült elkészíteni';

  @override
  String get restore => 'Adatok visszatöltése';

  @override
  String get restoreText => 'Az összes adat cseréje egy mentésre';

  @override
  String get restoreConfirm =>
      'A visszatöltés minden felhasználó jelenlegi adatait lecseréli a mentésre. Folytatod?';

  @override
  String get restored => 'Az adatok visszatöltve';

  @override
  String get restoreInvalid => 'Ez a fájl nem Fineva-mentés';

  @override
  String get restoreNewer =>
      'Ezt a mentést a Fineva egy újabb változata készítette. Előbb frissítsd az alkalmazást.';

  @override
  String get restoreError => 'Az adatokat nem sikerült visszatölteni';

  @override
  String get summary => 'Összegzés';

  @override
  String get cashFlow => 'Pénzforgalom';

  @override
  String get netResult => 'Különbség';

  @override
  String get savingsRate => 'Megtakarítási ráta';

  @override
  String get closingBalance => 'Záró egyenleg';

  @override
  String get changeInPeriod => 'Változás az időszakban:';

  @override
  String categoryTotal(String amount) {
    return 'Összesen: $amount';
  }

  @override
  String get allTime => 'Teljes időszak';

  @override
  String get period => 'Időszak';

  @override
  String get choosePeriod => 'Időszak választása';

  @override
  String get periodWeek => 'Hét';

  @override
  String get periodMonth => 'Hónap';

  @override
  String get periodQuarter => 'Negyedév';

  @override
  String get periodYear => 'Év';

  @override
  String get periodCustom => 'Egyéni';

  @override
  String quarterOfYear(int quarter, int year) {
    return '$year. $quarter. negyedév';
  }

  @override
  String quarterOfYearShort(int quarter, int year) {
    return '$year. Q$quarter';
  }

  @override
  String get noEntriesInPeriod => 'Ebben az időszakban nincs tétel.';

  @override
  String allEntriesCount(int count) {
    return 'Összes ($count)';
  }

  @override
  String get previousPeriod => 'Előző';

  @override
  String get nextPeriod => 'Következő';

  @override
  String get euVatNumber => 'Közösségi adószám';

  @override
  String get euVatNumberHelper => 'HU és az adószámod első 8 számjegye';

  @override
  String get euVatNumberRequired =>
      'A közösségi bevalláshoz meg kell adnod a közösségi adószámot';

  @override
  String get euVatNumberInvalid => 'Érvénytelen közösségi adószám (HU12345678)';

  @override
  String get euVatNumberMismatch =>
      'Eltér az adószámodtól: HU és az első 8 számjegye';

  @override
  String get taxNumberRequired =>
      'Egyéni vállalkozóként meg kell adnod a magyar adószámodat';

  @override
  String get taxNumberHelper => 'Az adószámod: 12345678-1-12';

  @override
  String get costRatio => 'Költséghányad';

  @override
  String get costRatioGeneral => 'Általános';

  @override
  String get costRatioListed => 'A törvényben felsorolt tevékenységek';

  @override
  String get costRatioRetail => 'Kiskereskedelem';

  @override
  String get vatPeriod => 'Áfabevallás';

  @override
  String get vatPeriodMonthly => 'Havi';

  @override
  String get vatPeriodQuarterly => 'Negyedéves';

  @override
  String get vatPeriodYearly => 'Éves';

  @override
  String get businessOnlyText => 'Csak egyéni vállalkozóknak.';

  @override
  String get noTaxationText => 'Ehhez az adózási módhoz nincs adószámítás.';

  @override
  String get businessIncompleteText =>
      'Hiányzik az adószámod. Töltsd ki a profilodat a vállalkozói nyilvántartáshoz.';

  @override
  String get invoices => 'Számlák';

  @override
  String get previousYear => 'Előző év';

  @override
  String get nextYear => 'Következő év';

  @override
  String get addInvoice => 'Új számla';

  @override
  String get editInvoice => 'Számla szerkesztése';

  @override
  String get deleteInvoiceConfirm => 'Törlöd ezt a számlát?';

  @override
  String get amountRequired => 'Adj meg egy összeget';

  @override
  String get invoiceOutgoing => 'Kimenő (bevétel)';

  @override
  String get invoiceIncoming => 'Bejövő (költség)';

  @override
  String get invoiceNumber => 'Bizonylat sorszáma';

  @override
  String get invoiceNumberRequired => 'Add meg a bizonylat sorszámát';

  @override
  String get paymentMethod => 'Fizetési mód';

  @override
  String get paymentTransfer => 'Átutalás';

  @override
  String get paymentCash => 'Készpénz';

  @override
  String get paymentCard => 'Bankkártya';

  @override
  String get invoiceDescription => 'Gazdasági esemény leírása';

  @override
  String get partner => 'Partner';

  @override
  String get partnerDomestic => 'Belföld';

  @override
  String get partnerEu => 'EU';

  @override
  String get partnerThirdCountry => 'Harmadik ország';

  @override
  String get partnerName => 'Partner neve';

  @override
  String get foreignTaxNumber => 'Külföldi adóazonosító';

  @override
  String get partnerEuVatNumberInvalid => 'Országkód és szám, pl. DE123456789';

  @override
  String get dates => 'Dátumok';

  @override
  String get issueDate => 'Kiállítás kelte';

  @override
  String get fulfillmentDate => 'Teljesítés';

  @override
  String get dueDate => 'Fizetési határidő';

  @override
  String get exchangeRate => 'Árfolyam';

  @override
  String exchangeRateHelper(String code) {
    return 'Ft / 1 $code';
  }

  @override
  String get exchangeRateInvalid => 'Add meg az árfolyamot';

  @override
  String get vatCode => 'Áfa';

  @override
  String get netAmount => 'Nettó';

  @override
  String get vatAmount => 'Áfa';

  @override
  String get grossAmount => 'Bruttó';

  @override
  String reverseChargeText(int rate) {
    return 'Fordított adózás: a $rate% áfát te fizeted, és ha áfás vagy, le is vonod.';
  }

  @override
  String get paid => 'Kiegyenlítve';

  @override
  String get paidRevenueText =>
      'Az átalányadós bevétel a kiegyenlítéskor számít';

  @override
  String get paidCostText => 'Mikor fizetted ki';

  @override
  String get paidDate => 'Kiegyenlítés napja';

  @override
  String get paidAmount => 'Kiegyenlített összeg';

  @override
  String get vatCode27 => '27% áfa';

  @override
  String get vatCode18 => '18% áfa';

  @override
  String get vatCode5 => '5% áfa';

  @override
  String get vatCode0 => '0% áfa';

  @override
  String get vatCodeAam => 'AAM – alanyi adómentes';

  @override
  String get vatCodeTam => 'TAM – tárgyi adómentes';

  @override
  String get vatCodeAtk => 'ATK – az áfa tárgyi hatályán kívül';

  @override
  String get vatCodeFad => 'FAD – belföldi fordított adózás';

  @override
  String get vatCodeKbaet =>
      'KBAET – közösségen belüli adómentes termékértékesítés';

  @override
  String get vatCodeEufad37 =>
      'EUFAD37 – szolgáltatás EU-s vállalkozásnak (fordított adózás)';

  @override
  String get vatCodeEufade =>
      'EUFADE – egyéb fordítottan adózó ügylet másik tagállamban';

  @override
  String get vatCodeEue =>
      'EUE – másik tagállamban teljesített, nem fordítottan adózó ügylet';

  @override
  String get vatCodeEuGoods =>
      'Közösségen belüli termékbeszerzés (fordított adózás)';

  @override
  String get vatCodeEuServices =>
      'EU-ból igénybe vett szolgáltatás (fordított adózás)';

  @override
  String get vatCodeEam => 'EAM – termékexport, adómentes';

  @override
  String get vatCodeHo => 'HO – harmadik országban teljesített ügylet';

  @override
  String get vatCodeNam => 'NAM – egyéb nemzetközi adómentesség';

  @override
  String get vatCodeImportServices =>
      'Harmadik országból igénybe vett szolgáltatás (fordított adózás)';

  @override
  String get vatCodeImportGoods => 'Termékimport (fordított adózás)';

  @override
  String incomeRecord(int year) {
    return 'Bevételi nyilvántartás $year';
  }

  @override
  String get grossTotal => 'Bruttó összesen';

  @override
  String get openTotal => 'Nyitott';

  @override
  String get flatRateRevenue => 'Átalányadós bevétel (kiegyenlített, nettó)';

  @override
  String get kataRevenue => 'KATA bevétel';

  @override
  String kataTaxText(String amount) {
    return 'KATA: havi $amount';
  }

  @override
  String get noInvoices => 'Ebben az évben nincs számla.';

  @override
  String openAmount(String amount) {
    return '$amount nyitott';
  }

  @override
  String flatRateYear(int year) {
    return 'Átalányadózás $year';
  }

  @override
  String get flatRateOverLimit =>
      'Túllépted a bevételi határt: kiesel az átalányadózás alól.';

  @override
  String get taxFreeRevenue => 'Adómentes bevételi küszöb';

  @override
  String taxFreeRevenueHint(String income, int ratio) {
    return '$income adómentes jövedelem $ratio% költséghányaddal';
  }

  @override
  String get yearlyTaxes => 'Éves adók összesen';

  @override
  String taxYearUnknown(int year, int known) {
    return 'A $year. év adatai még nincsenek meg, a $known. éviekkel számol.';
  }

  @override
  String quarterName(int quarter) {
    return '$quarter. negyedév';
  }

  @override
  String deadline(String date) {
    return 'Határidő: $date';
  }

  @override
  String get revenue => 'Bevétel';

  @override
  String get flatRateIncome => 'Jövedelem';

  @override
  String get taxableIncome => 'Adóköteles jövedelem';

  @override
  String taxFreeIncomeHint(String amount) {
    return 'Adómentes: $amount';
  }

  @override
  String get szja => 'SZJA (15%)';

  @override
  String get tbContribution => 'TB-járulék (18,5%)';

  @override
  String get szocho => 'Szociális hozzájárulási adó (13%)';

  @override
  String get localTax => 'Helyi iparűzési adó';

  @override
  String get chamberFee => 'Kamarai hozzájárulás';

  @override
  String get total => 'Összesen';

  @override
  String baseHint(String amount) {
    return 'Alap: $amount';
  }

  @override
  String get toTransfer => 'Utalandó';

  @override
  String taxCode(String code) {
    return 'Adónem $code';
  }

  @override
  String get municipalityAccount => 'az önkormányzat számlájára';

  @override
  String get taxKindSzja => 'NAV Személyi jövedelemadó';

  @override
  String get taxKindSzocho => 'NAV Szociális hozzájárulási adó';

  @override
  String get taxKindTb => 'NAV Társadalombiztosítási járulék';

  @override
  String get taxKindLocalTax => 'Helyi iparűzési adó';

  @override
  String get taxKindChamberFee => 'Magyar Kereskedelmi és Iparkamara';

  @override
  String get copyAccount => 'Számlaszám másolása';

  @override
  String copied(String text) {
    return 'Másolva: $text';
  }

  @override
  String get vatPayable => 'Fizetendő áfa';

  @override
  String get vatDeductible => 'Levonható áfa';

  @override
  String vatDeductibleAmount(String amount) {
    return 'Levonva: $amount';
  }

  @override
  String vatDeductibleHint(int percent) {
    return 'Levonható áfa: $percent%';
  }

  @override
  String get vatDeductibleOwn => 'Egyedi';

  @override
  String get vatDeductiblePercent => 'Levonható rész';

  @override
  String get vatDeductibleInvalid => '0 és 100 közötti egész szám';

  @override
  String get vatNotDeductible => 'Nem levonható';

  @override
  String get reverseCharge => 'Fordított adózás';

  @override
  String get vatTotalRounded => 'Összesen (ezerre kerekítve)';

  @override
  String get vatExemptReverseChargeText =>
      'Alanyi adómentesként a fordított adózású beszerzések áfáját levonás nélkül fizeted.';

  @override
  String get vatToPay => 'Egyenleg: fizetendő';

  @override
  String get vatToReclaim => 'Egyenleg: visszaigényelhető / továbbvihető';

  @override
  String get salesWithoutVat => 'Áfa nélküli értékesítés';

  @override
  String vatDateRuleText(int days) {
    return 'Áfa napja szerint: a kimenő számla a kiegyenlítés napján számít, ha a teljesítéstől $days napon belül fizették, egyébként a teljesítés + $days napon; a bejövő a teljesítés napján.';
  }

  @override
  String vatDateLine(String date, int days) {
    return 'Áfa napja: $date (a kiegyenlítés napja, ha a teljesítéstől $days napon belül volt, egyébként teljesítés + $days nap)';
  }

  @override
  String get taxTreatment => 'Vállalkozói adózás';

  @override
  String get taxTreatmentNone => 'Nem vállalkozói tétel';

  @override
  String get taxTreatmentRevenue => 'Adóalapba számító bevétel';

  @override
  String get taxTreatmentNonTaxableIncome => 'Adóalapba nem számító bevétel';

  @override
  String get taxTreatmentWithdrawal => 'Költség: vállalkozói kivét (bruttó)';

  @override
  String get taxTreatmentSzocho => 'Költség: SZOCHO';

  @override
  String get taxTreatmentOtherCost => 'Költség: egyéb kiadás';

  @override
  String get taxTreatmentMaterialCost => 'Költség: anyagköltség';

  @override
  String get taxTreatmentBankCost => 'Költség: bankköltség';

  @override
  String get taxTreatmentAccountingCost => 'Költség: könyvelés';

  @override
  String get taxTreatmentItCost => 'Költség: informatika';

  @override
  String get taxTreatmentNonDeductible => 'Adóalapba nem számító kiadás';

  @override
  String get taxTreatmentVat => 'ÁFA (nem költség)';

  @override
  String entryExchangeRateHelper(String main, String code) {
    return '$main / 1 $code aznap';
  }

  @override
  String get itemizedTab => 'Vállalkozói SZJA';

  @override
  String get assets => 'Eszközök';

  @override
  String get itemizedSetupTitle => 'Vállalkozói kategóriák';

  @override
  String get itemizedSetupText =>
      'A vállalkozói SZJA azoknak a kategóriáknak a tételeiből számol, amelyeknek van vállalkozói adózása. Add hozzá a pénzforgalmi nyilvántartás kategóriáit (adóalapba számító bevétel, vállalkozói kivét, költségek, …), vagy állítsd be a saját kategóriáidét.';

  @override
  String get addBusinessCategories => 'Vállalkozói kategóriák hozzáadása';

  @override
  String missingExchangeRates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devizás tételnek nincs árfolyama: kimarad a számításból.',
    );
    return '$_temp0';
  }

  @override
  String itemizedYear(int year) {
    return 'Vállalkozói SZJA $year';
  }

  @override
  String get taxableRevenue => 'Adóalapba számító bevétel';

  @override
  String get costs => 'Költségek';

  @override
  String depreciationHint(String amount) {
    return 'Benne értékcsökkenés: $amount';
  }

  @override
  String get taxBase => 'Adóalap';

  @override
  String get vszja => 'Vállalkozói SZJA (9%)';

  @override
  String get dividendBase => 'Vállalkozói osztalékalap';

  @override
  String get dividendSzja => 'SZJA az osztalékalap után (15%)';

  @override
  String get szochoOnDividend => 'SZOCHO az osztalékalap után, év végén';

  @override
  String szochoCapHint(String cap, String paid) {
    return 'Legfeljebb $cap, ebből a kivét után fizetve $paid';
  }

  @override
  String get byTreatment => 'Vállalkozói kategóriák szerint';

  @override
  String get depreciation => 'Értékcsökkenés';

  @override
  String get lossCarried => 'Előző negyedév vesztesége';

  @override
  String depreciationOfYear(String amount) {
    return 'Éves értékcsökkenés: $amount';
  }

  @override
  String get addAsset => 'Új eszköz';

  @override
  String get editAsset => 'Eszköz szerkesztése';

  @override
  String get noAssets => 'Még nincs eszköz.';

  @override
  String assetRemaining(String amount) {
    return 'Maradvány: $amount';
  }

  @override
  String get deleteAssetConfirm => 'Törlöd ezt az eszközt?';

  @override
  String get purchaseDate => 'Üzembe helyezés';

  @override
  String get supplier => 'Szállító';

  @override
  String get assetCost => 'Beszerzési érték';

  @override
  String get depreciationRate => 'Éves értékcsökkenési kulcs';

  @override
  String get depreciationRateHelper =>
      'Pl. számítógép 33, egyéb gép 14,5; 100 = kisértékű eszköz egy összegben';

  @override
  String get depreciationRateInvalid => '0 és 100 közötti kulcs';

  @override
  String get vatPeriodBalance => 'Az időszak egyenlege';

  @override
  String get vatCarriedIn => 'Előző időszakról áthozott';

  @override
  String get searchEntries => 'Megjegyzés, kategória, számla, összeg';

  @override
  String get clearSearch => 'Keresés törlése';

  @override
  String get filterType => 'Típus';

  @override
  String get filterAll => 'Mind';

  @override
  String get clearFilters => 'Szűrők törlése';

  @override
  String get noMatchingEntries =>
      'Nincs a keresésnek és a szűrőknek megfelelő tétel.';

  @override
  String entryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tétel',
    );
    return '$_temp0';
  }

  @override
  String get icon => 'Ikon';

  @override
  String balanceAt(String date) {
    return 'Egyenleg: $date';
  }

  @override
  String get search => 'Keresés';

  @override
  String get filters => 'Szűrők';

  @override
  String get removeFilter => 'Szűrő törlése';

  @override
  String get done => 'Kész';

  @override
  String get userTypeFixed =>
      'A felhasználó típusa a létrehozása után nem változtatható.';

  @override
  String get bookingText =>
      'A kiegyenlítés tételként kerül a számlára, így megjelenik a tételek és az egyenlegek között.';

  @override
  String get bookedOn => 'Könyvelés számlára';

  @override
  String get notBooked => 'Nincs könyvelve';

  @override
  String get paidExchangeRate => 'Árfolyam a kiegyenlítéskor';

  @override
  String get paidExchangeRateHelper => 'Üresen: a számla árfolyama';

  @override
  String get openInvoices => 'Nyitott számlák';

  @override
  String get receivables => 'Követelés';

  @override
  String get payables => 'Tartozás';

  @override
  String get exchangeRates => 'Árfolyamok';

  @override
  String get exchangeRatesText => 'Fő pénznem, forrás, kézi árfolyamok';

  @override
  String get updateRates => 'Árfolyamok letöltése most';

  @override
  String get mainCurrency => 'Fő pénznem';

  @override
  String get mainCurrencyText =>
      'Az áttekintés és a statisztika mindent ebben mutat. Később nem módosítható.';

  @override
  String get mainCurrencySoleProprietor =>
      'Egyéni vállalkozónál mindig forint: az adózás forintban megy.';

  @override
  String get rateSource => 'Árfolyamforrás';

  @override
  String get rateSourceMnb => 'MNB';

  @override
  String get rateSourceEcb => 'EKB';

  @override
  String get rateSourceManual => 'Kézi';

  @override
  String get rateSourceText =>
      'MNB: a Magyar Nemzeti Bank hivatalos árfolyama. EKB: az Európai Központi Bank referencia-árfolyama. Kézi: csak a megadott árfolyamok. A kézzel megadott árfolyam az adott napon mindig a letöltött előtt jár.';

  @override
  String get ratesAtStart => 'Letöltés minden induláskor';

  @override
  String get ratesAtStartText => 'A hiányzó árfolyamok, ha van hálózat';

  @override
  String get ratesDownloading => 'Árfolyamok letöltése…';

  @override
  String ratesDownloadFailed(String error) {
    return 'A letöltés nem sikerült: $error';
  }

  @override
  String ratesDownloaded(String time, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count árfolyam',
      zero: 'nincs új árfolyam',
    );
    return 'Letöltve $time-kor: $_temp0';
  }

  @override
  String get currentRates => 'Mai árfolyamok';

  @override
  String noForeignCurrency(String code) {
    return 'Minden számla és bizonylat $code pénznemű.';
  }

  @override
  String missingRates(String codes) {
    return 'Nincs árfolyam: $codes';
  }

  @override
  String get manualRates => 'Kézi árfolyamok';

  @override
  String get noManualRates => 'Még nincs.';

  @override
  String get newManualRate => 'Kézi árfolyam';

  @override
  String manualRateValue(String code, String main) {
    return 'Árfolyam: 1 $code = ? $main';
  }

  @override
  String get manualRateInvalid => 'Pozitív számot adj meg';

  @override
  String get accountNotFound => 'Ez a számla már nincs meg.';

  @override
  String get noAccountEntries =>
      'Ezen a számlán még nincs tétel. A + gombbal adhatsz hozzá.';

  @override
  String get dayBalance => 'Egyenleg';

  @override
  String get entry => 'Tétel';

  @override
  String get edit => 'Szerkesztés';

  @override
  String get discardChanges => 'A változások elvetése';

  @override
  String get paysInvoice => 'Ennek a kifizetése';

  @override
  String get bookedEntryText =>
      'Egy bizonylat kifizetése: a bizonylatnál módosítható.';

  @override
  String get close => 'Bezárás';

  @override
  String get openingBalanceHelper =>
      'A számla nyitó tétele lesz; később ott módosítható vagy törölhető.';

  @override
  String get openingDate => 'Nyitás dátuma';

  @override
  String accountHasEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count tétel van rajta (a nyitó tétel is annak számít): csak tétel nélküli számla törölhető.',
    );
    return '$_temp0';
  }

  @override
  String get openingEntry => 'Nyitó egyenleg';

  @override
  String get newOpeningEntry => 'Nyitó egyenleg megadása';

  @override
  String get openingAmountInvalid =>
      '0-tól eltérő összeget adj meg (negatívat, ha mínuszban van)';

  @override
  String get mainCurrencyFixed =>
      'A felhasználó létrehozásakor választottad; nem módosítható.';

  @override
  String get rateManual => 'kézi';

  @override
  String get noDownloadedRate => 'nincs letöltött árfolyam';

  @override
  String get useDownloadedRate => 'Vissza a letöltött árfolyamra';

  @override
  String get revaluation => 'Átértékelési különbözet';

  @override
  String get openingEntries => 'Nyitó tételek';

  @override
  String get transfer => 'Átvezetés';

  @override
  String get newTransfer => 'Új átvezetés';

  @override
  String get editTransfer => 'Átvezetés szerkesztése';

  @override
  String get transferFrom => 'Honnan';

  @override
  String get transferTo => 'Hová';

  @override
  String get transferReceived => 'Jóváírt összeg';

  @override
  String get transferSameAccount => 'Másik számlát válassz';

  @override
  String transferRateMade(String code, String rate) {
    return '1 $code = $rate: a két összegből';
  }

  @override
  String get transferWorth => 'Érték';

  @override
  String get deleteTransferConfirm =>
      'Törlöd ezt az átvezetést (mindkét oldalát)?';

  @override
  String get transferText =>
      'Pénz két saját számlád között: se bevétel, se kiadás, a két oldal ugyanannyit ér.';

  @override
  String get transferNotFound => 'Ez az átvezetés már nincs meg.';

  @override
  String transferToAccount(String name) {
    return 'Ide: $name';
  }

  @override
  String transferFromAccount(String name) {
    return 'Innen: $name';
  }

  @override
  String switchUserConfirm(String name) {
    return 'Biztos, hogy átváltasz erre a felhasználóra: $name?';
  }

  @override
  String get switchUserAction => 'Átváltás';

  @override
  String get balanceAfterEntry => 'Egyenleg a tétel után';

  @override
  String get sort => 'Rendezés';

  @override
  String get sortNewest => 'Legújabb elöl';

  @override
  String get sortOldest => 'Legrégebbi elöl';

  @override
  String get sortLargest => 'Legnagyobb összeg elöl';

  @override
  String get sortSmallest => 'Legkisebb összeg elöl';

  @override
  String get accountDescription => 'Leírás';

  @override
  String get bankAccountNumber => 'Számlaszám vagy IBAN';

  @override
  String get bankAccountNumberHelper =>
      'Nem kötelező: 12345678-12345678-12345678 vagy HU42 1177 …';

  @override
  String get bankAccountNumberInvalid => 'Nem érvényes számlaszám vagy IBAN';

  @override
  String get swiftCode => 'SWIFT / BIC';

  @override
  String get swiftCodeInvalid => '8 vagy 11 betű és szám, pl. OTPVHUHB';

  @override
  String get accountClosed => 'Számla lezárva';

  @override
  String get accountClosedText => 'A tételei megmaradnak, új nem kerülhet rá';

  @override
  String get closedDate => 'Lezárás napja';

  @override
  String closeAccountBalance(String balance) {
    return 'Az egyenlege aznap $balance: csak 0 egyenlegű számla zárható le (előbb vezesd át a maradékot).';
  }

  @override
  String closeAccountLaterEntries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tétele van a nap után.',
    );
    return '$_temp0';
  }

  @override
  String closedOn(String date) {
    return 'Lezárva: $date';
  }

  @override
  String get closedAccounts => 'Lezárt számlák';

  @override
  String previousPeriodValue(String amount) {
    return 'előző: $amount';
  }

  @override
  String get revenueRecord => 'Bevételi nyilvántartás';

  @override
  String get incomeAndCostRecord => 'Bevételi és költségnyilvántartás';

  @override
  String get bankAccounts => 'Bankszámlák';

  @override
  String get bankAccountName => 'Bankszámla';

  @override
  String get addBankAccount => 'Új bankszámla';

  @override
  String get editBankAccount => 'Bankszámla szerkesztése';

  @override
  String get bankAccountClosed => 'Bankszámla lezárva';

  @override
  String get closedBankAccounts => 'Lezárt bankszámlák';

  @override
  String outgoingInvoicesYear(int year) {
    return 'Kimenő számlák $year';
  }

  @override
  String incomingInvoicesYear(int year) {
    return 'Bejövő számlák $year';
  }

  @override
  String get revenueRecordText =>
      'A bevétel a befolyás napján számít, a kimenő számla kiegyenlített nettó összegével, forintban. A számla a kiegyenlítésével kerül ide.';

  @override
  String get noRevenue => 'Ebben az évben nincs befolyt bevétel.';

  @override
  String get nextTaxPayment => 'Következő adófizetés';

  @override
  String get latestInvoices => 'Legutóbbi számlák';

  @override
  String revenueOfYear(int year) {
    return '$year. évi bevétel';
  }

  @override
  String get rateSourceOwnBank => 'Saját hitelintézet';

  @override
  String get rateSourceReported =>
      'Ezt választottam, és bejelentettem a NAV-nak';

  @override
  String get rateSourceBusinessText =>
      'A más pénznemű számlán a saját hitelintézeted árfolyamát adod meg (ez az alapeset). Az MNB vagy az EKB árfolyama csak akkor használható, ha ezt választottad, és bejelentetted a NAV-nak. A választás egész évre szól: az árfolyamait január 1-jétől tölti le a program.';

  @override
  String get rateSourceNotReported =>
      'Bejelentés nélkül a saját hitelintézeted árfolyamát adod meg.';

  @override
  String get rateDayFulfillment => 'teljesítés';

  @override
  String get rateDayIssue => 'kiállítás';

  @override
  String invoiceRateHelper(
    String code,
    String source,
    String date,
    String day,
  ) {
    return 'Ft / 1 $code · $source, $date ($day)';
  }

  @override
  String noOfficialRate(String source, String date) {
    return 'Még nincs $source-árfolyam: $date';
  }

  @override
  String get downloadingRates => 'Árfolyamok letöltése…';

  @override
  String get rateDownloadFailed =>
      'A letöltés nem sikerült. Próbáld újra, vagy nézd meg a hálózatot.';

  @override
  String get payments => 'Kiegyenlítések';

  @override
  String get notLinked => 'Nincs számlához kapcsolva';

  @override
  String get notLinkedText =>
      'Számla nélkül sem a bevételbe, sem az áfába nem számít bele.';

  @override
  String unlinkedWarning(int count, String amount) {
    return '$count bevételi tétel ($amount) nincs számlához kapcsolva, ezért nincs benne a számításban.';
  }

  @override
  String get receivedGross => 'Számlákra befolyt, bruttó';

  @override
  String get receivedVat => 'Ebből áfa';

  @override
  String get receivedNet => 'Adóalap (nettó): ez a bevétel';

  @override
  String get recordSummary => 'Összesítés';

  @override
  String get recordSummaryFiltered => 'A szűrt tételek összesítése';

  @override
  String get incomingInvoices => 'Bejövő számlák';

  @override
  String get editRevenue => 'Bevétel szerkesztése';

  @override
  String get receivedDate => 'Befolyás napja';

  @override
  String get receivedDateText =>
      'Amíg nem fizették ki, hagyd üresen a befolyás napját: addig a nyitottak között marad, és nem számít bevételnek.';

  @override
  String openRevenues(int count) {
    return 'Nyitott, még nem folyt be ($count)';
  }

  @override
  String get missingInvoice => 'Hiányoznak a számla adatai';

  @override
  String get recordBuyer => 'Vevő neve / adószáma';

  @override
  String get recordIssued => 'Számla kelte';

  @override
  String get recordFulfilled => 'Teljesítés időpontja (ÁFA)';

  @override
  String get recordReceived => 'Pénzügyi teljesítés (befolyás)';

  @override
  String get recordNet => 'Nettó bevétel (Ft)';

  @override
  String get recordVatRate => 'ÁFA kulcs';

  @override
  String get recordVat => 'ÁFA összege (Ft)';

  @override
  String get recordGross => 'Bruttó bevétel (Ft)';

  @override
  String get linkEntry => 'Rögzített tétel kiválasztása';

  @override
  String get chooseEntry => 'Melyik tétel fizette ki?';

  @override
  String get chooseEntryText =>
      'A tétel a számla kiegyenlítése lesz, az egyenleg nem változik.';

  @override
  String get noLinkableEntries =>
      'Nincs hozzá illő tétel. Olyan választható, amelyiknek a pénzneme a számláéval egyezik, legfeljebb a nyitott összeg, és ugyanott van, ahol a számla többi kiegyenlítése.';

  @override
  String get linkNeedsAmount => 'Előbb add meg a számla összegét.';

  @override
  String get unlinkEntry => 'Leválasztás';

  @override
  String get unlinkEntryConfirm =>
      'Leválasztod ezt a tételt a számláról? Maga a tétel megmarad.';

  @override
  String get linkInvoice => 'Összekapcsolás számlával';

  @override
  String get linkInvoiceText =>
      'A tétellel egyező pénznemű számlák, amelyeken legalább ennyi még nyitott.';

  @override
  String get entryLinked => 'Összekapcsolva a számlával.';

  @override
  String get addPayment => 'Kiegyenlítés';

  @override
  String get noPayments => 'Még nincs kiegyenlítés.';

  @override
  String paidOfGross(String paid, String gross) {
    return 'Kiegyenlítve $paid / $gross';
  }

  @override
  String get wholeAmount => 'a teljes összeg';

  @override
  String paymentAtMost(String amount) {
    return 'Legfeljebb $amount';
  }

  @override
  String get paymentsTooMuch =>
      'A kiegyenlítések többet tesznek ki, mint a számla.';

  @override
  String get deletePaymentConfirm => 'Törlöd ezt a kiegyenlítést?';

  @override
  String get openInvoice => 'Számla megnyitása';

  @override
  String get addRevenue => 'Új bevétel';

  @override
  String get noOpenInvoices => 'Nincs nyitott számla.';

  @override
  String get paymentInvoice => 'Számla';

  @override
  String get chooseInvoice => 'Melyik számlát fizették?';

  @override
  String reportMadeOn(String date) {
    return 'Készült: $date';
  }

  @override
  String get reportRecordNumber => 'Sorszám';

  @override
  String get reportDocument => 'Bizonylat sorszáma';

  @override
  String reportRevenueLimit(int year, String amount) {
    return 'Bevételi határ $year: $amount';
  }

  @override
  String get reportRateNote =>
      'A devizás bevétel a számlája árfolyamán számít: a teljesítés napjáén, vagy a kiállításén, ha az korábbi.';

  @override
  String reportFileName(int year) {
    return 'beveteli-nyilvantartas-$year';
  }

  @override
  String get sendReport => 'Küldés vagy mentés';

  @override
  String get exportTab => 'Export';

  @override
  String get exportAllEntries => 'Az összes alábbi tétel';

  @override
  String get exportAllOrNone => 'Mind / egyik sem';

  @override
  String exportChosen(int count) {
    return '$count tétel kiválasztva';
  }

  @override
  String entriesFileName(String date) {
    return 'tetelek-$date';
  }

  @override
  String sendAs(String format) {
    return 'Küldés $format formátumban';
  }

  @override
  String saveAs(String format) {
    return 'Mentés $format formátumban';
  }

  @override
  String get fileSaved => 'Elmentve.';

  @override
  String get reportError => 'A fájl elkészítése nem sikerült.';

  @override
  String get cumulativeRevenue => 'Bevétel az év elejétől';

  @override
  String get taxesSoFar => 'Adók az év elejétől';

  @override
  String get flatRateSummary => 'Éves összesítő';

  @override
  String get taxesOfYear => 'Az év adói';

  @override
  String get quarters => 'Negyedévek';

  @override
  String flatRateQuarterTitle(int year, int quarter) {
    return 'Átalányadó $year – $quarter. negyedév';
  }

  @override
  String flatRateSummaryTitle(int year) {
    return 'Átalányadó $year – éves összesítő';
  }

  @override
  String flatRateQuarterFile(int year, int quarter) {
    return 'atalanyado-$year-$quarter-negyedev';
  }

  @override
  String flatRateSummaryFile(int year) {
    return 'atalanyado-$year-osszesito';
  }

  @override
  String get reportItem => 'Megnevezés';

  @override
  String get reportBase => 'Alap (Ft)';

  @override
  String get reportAmount => 'Összeg (Ft)';

  @override
  String get reportPayee => 'Kedvezményezett';

  @override
  String get reportTaxCode => 'Adónem';

  @override
  String get reportAccount => 'Bankszámlaszám';

  @override
  String get taxFreeIncome => 'Adómentes jövedelem';

  @override
  String get deadlineLabel => 'Határidő';

  @override
  String get flatRateCost => 'Költség';

  @override
  String costRatioHint(int ratio) {
    return '$ratio% költséghányad';
  }

  @override
  String get taxFreePart => 'Adómentes rész';

  @override
  String taxFreePartHint(String amount) {
    return 'Az éves minimálbér fele: $amount';
  }

  @override
  String taxFreeRevenueNote(String amount) {
    return '$amount bevételig nincs adó (ezzel a költséghányaddal).';
  }

  @override
  String get qualifiedActivity => 'Középfokú végzettséget igényel';

  @override
  String get qualifiedActivityText =>
      'A tevékenységhez legalább középfokú iskolai végzettség vagy szakképzettség kell: a járulékminimum a garantált bérminimum, nem a minimálbér';

  @override
  String get minimumWageName => 'minimálbér';

  @override
  String get guaranteedMinimumWageName => 'garantált bérminimum';

  @override
  String minimumBaseHint(String amount, String monthly) {
    return 'Alap: $amount, a minimum (3 × $monthly)';
  }

  @override
  String minimumBaseNote(String amount, String wage) {
    return 'Főfoglalkozásban a TB-járulék és a szocho alapja havonta legalább $amount ($wage), akkor is, ha a jövedelem ennél kevesebb.';
  }

  @override
  String minimumBasesNote(String amount, String wage, String szocho) {
    return 'Főfoglalkozásban a TB-járulék alapja havonta legalább $amount ($wage), a szochóé $szocho (a minimálbér 112,5%-a), akkor is, ha a jövedelem ennél kevesebb.';
  }

  @override
  String get szjaBase => 'SZJA alapja';

  @override
  String get allowanceMother => 'Anyák szja-mentessége';

  @override
  String get allowanceUnder25 => '25 év alattiak kedvezménye';

  @override
  String get allowancePersonal => 'Személyi kedvezmény';

  @override
  String get allowanceFirstMarriage => 'Első házasok kedvezménye';

  @override
  String get allowanceFamily => 'Családi kedvezmény';

  @override
  String get reducedCapacity => 'Megváltozott munkaképesség';

  @override
  String get familyCredit => 'Családi járulékkedvezmény';

  @override
  String get szochoCredit => 'Szocho-kedvezmény';

  @override
  String minimumBaseHintPlain(String amount) {
    return 'Alap: $amount, a minimum';
  }

  @override
  String get yearData => 'Az év adatai';

  @override
  String yearDataTitle(int year) {
    return '$year adatai';
  }

  @override
  String get yearDataText =>
      'Jogviszony és kedvezmények: egész évre, vagy havonta, ha év közben változnak. Új év az előző év végéből indul.';

  @override
  String get occupation => 'Jogviszony';

  @override
  String get occupationMain => 'Főállás';

  @override
  String get occupationSecondary => 'Mellékállás';

  @override
  String get occupationText =>
      'Főállás: nincs mellette legalább heti 36 órás munkaviszonyod, ezért a járulékoknak van minimuma. Mellékállás: nincs minimum.';

  @override
  String get byMonth => 'Havonta';

  @override
  String get no => 'Nem';

  @override
  String get yes => 'Igen';

  @override
  String get mainMonthsText => 'A főállás hónapjai:';

  @override
  String get allowanceMonthsText => 'A hónapok, amelyekre jár:';

  @override
  String get children => 'Eltartott gyerekek';

  @override
  String get childrenText =>
      'A családi kedvezményben figyelembe vett eltartottak; a 4 négyet vagy többet jelent.';

  @override
  String under25Text(String amount) {
    return 'Havonta legfeljebb $amount jövedelemig nincs SZJA; utoljára abban a hónapban jár, amelyben betöltöd a 25. életévedet.';
  }

  @override
  String get motherText =>
      '30 év alatti, illetve két-, három-, négy- vagy többgyermekes anyaként nincs SZJA (az életkori határok az adott év szabályai szerint).';

  @override
  String get firstMarriageText =>
      'Havonta 5 000 Ft-tal kevesebb SZJA (33 335 Ft adóalap) a házasságkötést követő 24 hónapban; a házastársak megoszthatják.';

  @override
  String get personalAllowanceText =>
      'Súlyos fogyatékosság: havonta a minimálbér harmadával kisebb az SZJA alapja.';

  @override
  String get reducedCapacityText =>
      'Havonta legfeljebb a minimálbér kétszereséig nincs szocho.';

  @override
  String get businessStart => 'Kezdés napja';

  @override
  String get businessStartText =>
      'Ha a vállalkozás (vagy az átalányadózás, pl. KATA után) év közben indult: abban az évben a bevételi határ, a járulékminimum és az iparűzési adó időarányos.';

  @override
  String get noAllowances => 'Kedvezmény nélkül';

  @override
  String occupationAllYear(String main) {
    String _temp0 = intl.Intl.selectLogic(main, {
      'true': 'Főállás',
      'other': 'Mellékállás',
    });
    return '$_temp0 egész évben';
  }

  @override
  String occupationMonths(int count) {
    return 'Főállás $count hónapban';
  }

  @override
  String childrenCount(int count) {
    return '$count gyerek';
  }

  @override
  String partYearNote(String date) {
    return 'Kezdés: $date; a bevételi határ, a járulékminimum és az iparűzési adó ettől időarányos.';
  }

  @override
  String get clear => 'Törlés';

  @override
  String get localTaxBanded => 'Sávos (tételes)';

  @override
  String get localTaxBandedText =>
      'Évi 25 millió Ft bevételig (kiskereskedőnek 120 millióig) a bevételtől függő fix adóalap: 2,5, 6 vagy 8,5 millió Ft. Az év május 31-ig kell választani, visszavonásig érvényes; évente egyszer, május 31-ig fizeted (az előző évi adóval egyező előleget). Adómentesség, kedvezmény nem jár mellé.';

  @override
  String get localTaxGeneral => 'Általános';

  @override
  String get localTaxGeneralText =>
      'A bevétel után (a levonható tételeket, pl. anyagköltség, eladott áruk beszerzési értéke, alvállalkozók, a program nem ismeri). Előleg március 15-én és szeptember 15-én, mindkétszer az előző évi adó fele; a különbözet a következő év május 31-ig.';

  @override
  String get localTaxRate => 'Az önkormányzat adómértéke (%)';

  @override
  String get localTaxRateHelper => 'Legfeljebb 2%, pl. 2 vagy 1,6';

  @override
  String get localTaxRateError => '0 és 2 közötti szám';

  @override
  String localTaxAdvance(int year, String date) {
    return '$year. évi előleg, $date';
  }

  @override
  String localTaxBalance(int year, String date) {
    return '$year. évi különbözet, $date';
  }

  @override
  String localTaxYearBanded(int year, String amount, String base, String rate) {
    return 'A $year. évi iparűzési adó: $amount (sávos, $base alap, $rate).';
  }

  @override
  String localTaxYearGeneral(int year, String amount, String rate) {
    return 'A $year. évi iparűzési adó: $amount (a bevétel után, $rate).';
  }

  @override
  String taxYearProvisional(int year) {
    return 'A $year. évi összegek a még ki nem hirdetett döntések (minimálbér-rendelet, adótörvények) szerint: ellenőrizendők.';
  }

  @override
  String get rateHistory => 'Letöltött árfolyamok';

  @override
  String get rateHistoryText =>
      'Egy pénznem MNB- vagy EKB-árfolyamai naponként';

  @override
  String get rateOfDay => 'Árfolyam egy napra';

  @override
  String ratePublished(String date, String source) {
    return 'Közzétéve: $date ($source)';
  }

  @override
  String get noRateForDay => 'Erre a napra nincs letöltött árfolyam.';

  @override
  String get noRatesInMonth => 'Ebben a hónapban nincs letöltött árfolyam.';

  @override
  String downloadYearRates(int year) {
    return 'A $year. évi árfolyamok letöltése';
  }

  @override
  String get syncTitle => 'Online szinkronizálás (teszt)';

  @override
  String get syncOffText =>
      'Az adataid több eszközön, egy szerveren keresztül. Kikapcsolva semmi nem hagyja el ezt az eszközt.';

  @override
  String get syncSignInText =>
      'Az eszközön lévő összes felhasználó adata, az adóazonosítókkal együtt, a Fineva szerverére kerül, ehhez a fiókhoz. Előtte mentés készül ezen az eszközön.';

  @override
  String get syncEmail => 'E-mail';

  @override
  String get calculatorClear => 'Összes törlése';

  @override
  String get calculatorBack => 'Utolsó törlése';

  @override
  String get calculatorDone => 'Kész';

  @override
  String get calculatorError => 'Nem számolható ki';

  @override
  String get syncPassword => 'Jelszó';

  @override
  String get showPassword => 'Jelszó megjelenítése';

  @override
  String get hidePassword => 'Jelszó elrejtése';

  @override
  String get signIn => 'Bejelentkezés';

  @override
  String get signInRequired => 'Töltsd ki';

  @override
  String get signInRefused => 'Hibás e-mail vagy jelszó';

  @override
  String get signInOffline =>
      'A szerver nem érhető el. Ellenőrizd az internetkapcsolatot.';

  @override
  String get signInOtherAccount =>
      'Ez az eszköz egy másik fiókkal szinkronizál. A váltáshoz előbb válaszd le a szerverről.';

  @override
  String get syncPreparing => 'A szerver adatainak megnézése…';

  @override
  String get syncStarting => 'Első szinkronizálás…';

  @override
  String get syncStartError => 'A szinkronizálást nem sikerült bekapcsolni';

  @override
  String get syncChoiceTitle => 'Mindkét oldalon vannak adatok';

  @override
  String syncChoiceText(String server, String device) {
    return 'A szerveren: $server\nEzen az eszközön: $device';
  }

  @override
  String get syncUseServer => 'A szerver adatai legyenek itt';

  @override
  String get syncUseServerText =>
      'Lecserélik az eszközön minden felhasználó adatait. Az eszköz adatairól mentés marad (Automatikus mentések).';

  @override
  String get syncKeepBoth => 'Mindkettő maradjon meg';

  @override
  String get syncKeepBothText =>
      'Az eszköz felhasználói külön felhasználóként kerülnek a szerverre a meglévők mellé. Semmi nem olvad össze.';

  @override
  String get syncSameUsers =>
      'Ugyanaz a felhasználó mindkét oldalon megvan, ezért nem tarthatók meg külön: csak a szerver adatai használhatók. Amit az eszközön kikapcsolt szinkronnal módosítottál, csak a mentésben marad meg.';

  @override
  String get syncDone => 'Szinkronizálva';

  @override
  String get syncWorking => 'Szinkronizálás…';

  @override
  String get syncOffline => 'Offline; a módosítások később mennek fel';

  @override
  String get syncError => 'Szinkronizálási hiba; újrapróbálja';

  @override
  String get syncSignedOut => 'Kijelentkezve: jelentkezz be újra';

  @override
  String get syncPaused => 'Szünetel; a módosítások gyűlnek';

  @override
  String syncPending(int count) {
    return '$count módosítás nincs még feltöltve';
  }

  @override
  String syncConflicts(int count) {
    return '$count módosítás ütközött egy másik eszközével: válaszd ki, melyik maradjon';
  }

  @override
  String get syncSignInAgain => 'Bejelentkezés újra';

  @override
  String get syncLeave => 'Leválasztás a szerverről';

  @override
  String get syncLeaveText =>
      'Végleg leállítja a szinkronizálást; az adatok itt és a szerveren is megmaradnak';

  @override
  String get syncLeaveConfirm =>
      'A szinkronizálás végleg leáll, az eszköz későbbi módosításai nem mennek fel. Az adatok itt és a szerveren is megmaradnak. Átmeneti leállításhoz a kapcsolót használd.';

  @override
  String syncLeavePending(int count) {
    return '$count módosítás még nincs a szerveren, ezek csak ezen az eszközön maradnak meg.';
  }

  @override
  String get syncLeaveError => 'A leválasztás nem sikerült';

  @override
  String get syncRestoreNote =>
      'Az online szinkronizálás kikapcsol, a szerver adatai változatlanul megmaradnak.';

  @override
  String get autoBackups => 'Automatikus mentések';

  @override
  String get autoBackupsText =>
      'A bekapcsolt szinkron mellett készülnek; bármelyik visszatölthető';

  @override
  String get autoBackupStart => 'A szinkron bekapcsolása előtt';

  @override
  String get autoBackupDaily => 'Napi';

  @override
  String get syncOnboarding => 'Már használom a Finevát egy másik eszközön';

  @override
  String get syncNothingOnServer =>
      'A szerveren még nincs adat. Hozz létre itt egy felhasználót, az szinkronizálódni fog.';

  @override
  String get syncDecisions => 'Szinkron: döntésre vár';

  @override
  String syncDecisionsCount(int count) {
    return '$count dolog vár a döntésedre';
  }

  @override
  String get syncNoDecisions => 'Nincs miről dönteni: az eszközök egyeznek.';

  @override
  String get syncConflictText =>
      'Az egyik eszközödön készült, de közben egy másik eszköz ugyanazt módosította. Amíg nem választasz, a mostani érvényes. Ha több van, felülről lefelé dönts.';

  @override
  String syncConflictMade(String date) {
    return 'Ütköző módosítás, $date';
  }

  @override
  String syncRefusedMade(String date) {
    return 'A szerver által elutasított módosítás, $date';
  }

  @override
  String get syncVersionChanged => 'A módosítás';

  @override
  String get syncVersionCurrent => 'Mostani';

  @override
  String get syncUseChange => 'A módosítás legyen';

  @override
  String get syncKeepCurrent => 'Maradjon a mostani';

  @override
  String get syncDeleted => 'Törölve';

  @override
  String get syncMissing => 'Nincs';

  @override
  String get syncSettled => 'A kettő már megegyezik, nincs miből választani.';

  @override
  String get syncSettle => 'Levétel a listáról';

  @override
  String get syncOtherDetails => 'Más részletek térnek el';

  @override
  String get syncApplyError =>
      'Ez a módosítás nem használható: amihez tartozik, azt törölték, vagy egy másik eszközön már használatban van. A mostani marad.';

  @override
  String get syncDropError =>
      'A szerver nem érhető el. Döntsd el újra, amikor a szinkron működik.';

  @override
  String get syncDecideOnline => 'A döntéshez működő szinkron kell.';

  @override
  String get syncProblems => 'Ellenőrizendő';

  @override
  String get syncProblemsText =>
      'Külön-külön minden módosítás helyes volt, de két eszközön egyszerre készültek, és együtt nem férnek össze.';

  @override
  String get syncOverpaid => 'A kiegyenlítések összege több a számlánál';

  @override
  String syncClosedUsed(String name) {
    return 'Lezárt számla egyenleggel vagy későbbi tétellel: $name';
  }

  @override
  String get changedMeanwhile =>
      'Egy másik eszköz módosította ezt, amíg nálad nyitva volt. A mentéssel a te változatod kerül a helyére. Mented?';

  @override
  String get deletedMeanwhile =>
      'Egy másik eszköz törölte ezt, amíg nálad nyitva volt, ezért nem menthető.';

  @override
  String get importStatement => 'Kivonat importálása';

  @override
  String importStatementOf(String number, String from, String to) {
    return 'Kivonat: $number, $from – $to';
  }

  @override
  String get importReading => 'A kivonat beolvasása…';

  @override
  String get importEngine =>
      'A PDF-olvasó nem indult el, a fájllal ettől még nem biztos, hogy baj van. Zárd be a Finevát, és indítsd újra.';

  @override
  String get importUnreadable =>
      'Ez a fájl nem olvasható. A bank kivonatát válaszd PDF-ben, jelszó nélkül.';

  @override
  String get importNoText =>
      'Ebben a PDF-ben csak kép van, nincs olvasható szöveg. A netbankból letöltött kivonatot válaszd.';

  @override
  String get importUnknown =>
      'Ezt a kivonatot a Fineva nem ismeri. Egyelőre az OTP Bank számlakivonatát olvassa, PDF-ben.';

  @override
  String get importSums =>
      'A beolvasott tételek nem adják ki a kivonat saját egyenlegeit, ezért semmi sem került be.';

  @override
  String importOtherCurrency(String statement, String account) {
    return 'A kivonat devizaneme $statement, ezé a számláé $account.';
  }

  @override
  String importOtherAccount(String number) {
    return 'Ez egy másik számla kivonata: $number.';
  }

  @override
  String importOtherAccountNamed(String name) {
    return 'Ez egy másik számla kivonata: $name.';
  }

  @override
  String importNoNumber(String number, String name) {
    return 'A kivonat a(z) $number számláé, de a(z) „$name” számlához nincs megadva magyar számlaszám, így nem lehet összevetni. Ennek a számlának a kivonata?';
  }

  @override
  String get importYes => 'Igen, tovább';

  @override
  String get importNothing => 'Ezen a kivonaton nincs tétel.';

  @override
  String get importClosing => 'A kivonat záró egyenlege';

  @override
  String get importClosingHere => 'A Finevában aznap, az importtal együtt';

  @override
  String get importMatches => 'A kettő egyezik.';

  @override
  String importDiffers(String amount) {
    return 'Eltérés: $amount. Valami hiányzik a Finevából, vagy más összeggel vagy nappal van rögzítve.';
  }

  @override
  String importRecorded(String entry) {
    return 'Úgy tűnik, már rögzítve van: $entry';
  }

  @override
  String get importBeforeOpening =>
      'A nyitó egyenleg előtti, abban már benne van';

  @override
  String importNoCategory(int count) {
    return '$count kiválasztott tételnek nincs kategóriája';
  }

  @override
  String importItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tétel importálása',
      zero: 'Nincs kiválasztva semmi',
    );
    return '$_temp0';
  }

  @override
  String importDone(int count) {
    return '$count tétel importálva';
  }

  @override
  String get importBankText => 'A bank szövege';

  @override
  String get importTransfer => 'Átvezetés másik számlával';

  @override
  String get importNoTransfer => 'Nem átvezetés';

  @override
  String get importSame =>
      'A hasonló, még nem módosított tételek is ezt kapják.';

  @override
  String get importLeave =>
      'Kilépsz importálás nélkül? Az itt beállítottak elvesznek.';

  @override
  String get importLeaveYes => 'Kilépés';
}
