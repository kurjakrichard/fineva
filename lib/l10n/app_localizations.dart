import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hu.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hu'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Fineva'**
  String get appTitle;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Your finances in order'**
  String get tagline;

  /// No description provided for @accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get accounts;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @entries.
  ///
  /// In en, this message translates to:
  /// **'Entries'**
  String get entries;

  /// No description provided for @balance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get balance;

  /// No description provided for @income.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get income;

  /// No description provided for @expense.
  ///
  /// In en, this message translates to:
  /// **'Expense'**
  String get expense;

  /// No description provided for @addEntry.
  ///
  /// In en, this message translates to:
  /// **'New entry'**
  String get addEntry;

  /// No description provided for @editEntry.
  ///
  /// In en, this message translates to:
  /// **'Edit entry'**
  String get editEntry;

  /// No description provided for @amount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get amount;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount greater than zero'**
  String get amountInvalid;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @date.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get date;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @saveError.
  ///
  /// In en, this message translates to:
  /// **'Saving failed'**
  String get saveError;

  /// No description provided for @deleteError.
  ///
  /// In en, this message translates to:
  /// **'Deleting failed'**
  String get deleteError;

  /// No description provided for @deleteEntryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this entry?'**
  String get deleteEntryConfirm;

  /// No description provided for @noEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries yet. Add one with the + button.'**
  String get noEntries;

  /// No description provided for @noAccounts.
  ///
  /// In en, this message translates to:
  /// **'Add an account first to record income and expenses.'**
  String get noAccounts;

  /// No description provided for @addAccount.
  ///
  /// In en, this message translates to:
  /// **'New account'**
  String get addAccount;

  /// No description provided for @editAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get editAccount;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get nameRequired;

  /// No description provided for @accountType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get accountType;

  /// No description provided for @accountTypeCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get accountTypeCash;

  /// No description provided for @accountTypeBank.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get accountTypeBank;

  /// No description provided for @accountTypeCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get accountTypeCard;

  /// No description provided for @accountTypeSavings.
  ///
  /// In en, this message translates to:
  /// **'Savings'**
  String get accountTypeSavings;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get currency;

  /// No description provided for @currencyName.
  ///
  /// In en, this message translates to:
  /// **'{code, select, HUF{Hungarian forint} EUR{Euro} USD{US dollar} GBP{Pound sterling} CHF{Swiss franc} CZK{Czech koruna} PLN{Polish złoty} RON{Romanian leu} SEK{Swedish krona} NOK{Norwegian krone} DKK{Danish krone} ISK{Icelandic króna} TRY{Turkish lira} JPY{Japanese yen} CNY{Chinese yuan} HKD{Hong Kong dollar} KRW{South Korean won} SGD{Singapore dollar} INR{Indian rupee} IDR{Indonesian rupiah} MYR{Malaysian ringgit} PHP{Philippine peso} THB{Thai baht} ILS{Israeli new shekel} AUD{Australian dollar} NZD{New Zealand dollar} CAD{Canadian dollar} MXN{Mexican peso} BRL{Brazilian real} ZAR{South African rand} other{{code}}}'**
  String currencyName(String code);

  /// No description provided for @initialBalance.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get initialBalance;

  /// No description provided for @initialBalanceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number'**
  String get initialBalanceInvalid;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Delete the account {name}?} =1{Delete the account {name} and its entry?} other{Delete the account {name} and its {count} entries?}}'**
  String deleteAccountConfirm(String name, int count);

  /// No description provided for @addCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get addCategory;

  /// No description provided for @editCategory.
  ///
  /// In en, this message translates to:
  /// **'Edit category'**
  String get editCategory;

  /// No description provided for @deleteCategoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this category? Its entries stay, without a category.'**
  String get deleteCategoryConfirm;

  /// No description provided for @color.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get color;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'Device setting'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @errorMessage.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong: {message}'**
  String errorMessage(String message);

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'The data couldn\'t be loaded: {message}'**
  String loadError(String message);

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Fineva!'**
  String get welcomeTitle;

  /// No description provided for @welcomeText.
  ///
  /// In en, this message translates to:
  /// **'Let\'s set it up in a few steps.'**
  String get welcomeText;

  /// No description provided for @usageTitle.
  ///
  /// In en, this message translates to:
  /// **'What will you use Fineva for?'**
  String get usageTitle;

  /// No description provided for @userTypePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal finances'**
  String get userTypePersonal;

  /// No description provided for @userTypePersonalText.
  ///
  /// In en, this message translates to:
  /// **'Your own income, expenses and accounts'**
  String get userTypePersonalText;

  /// No description provided for @userTypeSoleProprietor.
  ///
  /// In en, this message translates to:
  /// **'Sole proprietor finances'**
  String get userTypeSoleProprietor;

  /// No description provided for @userTypeSoleProprietorText.
  ///
  /// In en, this message translates to:
  /// **'Your business\'s income and expenses, set up for your taxation'**
  String get userTypeSoleProprietorText;

  /// No description provided for @businessTitle.
  ///
  /// In en, this message translates to:
  /// **'Your business'**
  String get businessTitle;

  /// No description provided for @taxRegime.
  ///
  /// In en, this message translates to:
  /// **'Taxation'**
  String get taxRegime;

  /// No description provided for @taxRegimeItemized.
  ///
  /// In en, this message translates to:
  /// **'Entrepreneurial personal income tax'**
  String get taxRegimeItemized;

  /// No description provided for @taxRegimeItemizedText.
  ///
  /// In en, this message translates to:
  /// **'Taxed on your actual, documented costs'**
  String get taxRegimeItemizedText;

  /// No description provided for @taxRegimeFlatRate.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate tax'**
  String get taxRegimeFlatRate;

  /// No description provided for @taxRegimeFlatRateText.
  ///
  /// In en, this message translates to:
  /// **'Your revenue minus a fixed cost ratio is taxed'**
  String get taxRegimeFlatRateText;

  /// No description provided for @taxRegimeKata.
  ///
  /// In en, this message translates to:
  /// **'KATA'**
  String get taxRegimeKata;

  /// No description provided for @taxRegimeKataText.
  ///
  /// In en, this message translates to:
  /// **'Fixed monthly tax, for sales to private persons'**
  String get taxRegimeKataText;

  /// No description provided for @vat.
  ///
  /// In en, this message translates to:
  /// **'VAT'**
  String get vat;

  /// No description provided for @vatRegistered.
  ///
  /// In en, this message translates to:
  /// **'VAT registered'**
  String get vatRegistered;

  /// No description provided for @vatRegisteredText.
  ///
  /// In en, this message translates to:
  /// **'You charge VAT and file VAT returns'**
  String get vatRegisteredText;

  /// No description provided for @vatExempt.
  ///
  /// In en, this message translates to:
  /// **'VAT exempt'**
  String get vatExempt;

  /// No description provided for @vatExemptText.
  ///
  /// In en, this message translates to:
  /// **'Your yearly revenue is under the VAT exemption limit'**
  String get vatExemptText;

  /// No description provided for @euReporting.
  ///
  /// In en, this message translates to:
  /// **'EU reporting'**
  String get euReporting;

  /// No description provided for @euReportingText.
  ///
  /// In en, this message translates to:
  /// **'EU VAT number, recapitulative statement of intra-EU transactions'**
  String get euReportingText;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @dashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard;

  /// No description provided for @latestEntries.
  ///
  /// In en, this message translates to:
  /// **'Latest entries'**
  String get latestEntries;

  /// No description provided for @allEntries.
  ///
  /// In en, this message translates to:
  /// **'All entries'**
  String get allEntries;

  /// No description provided for @detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Your details'**
  String get detailsTitle;

  /// No description provided for @address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get address;

  /// No description provided for @addressHint.
  ///
  /// In en, this message translates to:
  /// **'1234 Budapest, Main street 1.'**
  String get addressHint;

  /// No description provided for @taxId.
  ///
  /// In en, this message translates to:
  /// **'Tax identification number'**
  String get taxId;

  /// No description provided for @taxIdHelper.
  ///
  /// In en, this message translates to:
  /// **'10 digits starting with 8, on your tax card'**
  String get taxIdHelper;

  /// No description provided for @taxIdInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a valid tax identification number'**
  String get taxIdInvalid;

  /// No description provided for @taxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax number'**
  String get taxNumber;

  /// No description provided for @taxNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a valid tax number (12345678-1-12)'**
  String get taxNumberInvalid;

  /// No description provided for @statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statistics;

  /// No description provided for @newUser.
  ///
  /// In en, this message translates to:
  /// **'New user'**
  String get newUser;

  /// No description provided for @newUserText.
  ///
  /// In en, this message translates to:
  /// **'Set up Fineva for someone else, with their own accounts and entries'**
  String get newUserText;

  /// No description provided for @deleteUser.
  ///
  /// In en, this message translates to:
  /// **'Delete user'**
  String get deleteUser;

  /// No description provided for @deleteUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete {name} with all their accounts, entries and categories?'**
  String deleteUserConfirm(String name);

  /// No description provided for @switchUser.
  ///
  /// In en, this message translates to:
  /// **'Switch user'**
  String get switchUser;

  /// No description provided for @unnamedUser.
  ///
  /// In en, this message translates to:
  /// **'Unnamed user'**
  String get unnamedUser;

  /// No description provided for @whoUses.
  ///
  /// In en, this message translates to:
  /// **'Who uses Fineva now?'**
  String get whoUses;

  /// No description provided for @welcomeBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome back!'**
  String get welcomeBackTitle;

  /// No description provided for @welcomeBackText.
  ///
  /// In en, this message translates to:
  /// **'Choose the user, then check the details. Skip goes straight on.'**
  String get welcomeBackText;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @onboardingAtStart.
  ///
  /// In en, this message translates to:
  /// **'Onboarding at every start'**
  String get onboardingAtStart;

  /// No description provided for @onboardingAtStartText.
  ///
  /// In en, this message translates to:
  /// **'Choose the user and check the details when Fineva starts'**
  String get onboardingAtStartText;

  /// No description provided for @data.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Back up data'**
  String get backup;

  /// No description provided for @backupText.
  ///
  /// In en, this message translates to:
  /// **'Save every user\'s data into a file'**
  String get backupText;

  /// No description provided for @backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// No description provided for @backupError.
  ///
  /// In en, this message translates to:
  /// **'The backup couldn\'t be saved'**
  String get backupError;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore data'**
  String get restore;

  /// No description provided for @restoreText.
  ///
  /// In en, this message translates to:
  /// **'Replace all data with a backup'**
  String get restoreText;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restoring replaces all current data, of every user, with the backup. Go on?'**
  String get restoreConfirm;

  /// No description provided for @restored.
  ///
  /// In en, this message translates to:
  /// **'Data restored'**
  String get restored;

  /// No description provided for @restoreInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file is not a Fineva backup'**
  String get restoreInvalid;

  /// No description provided for @restoreNewer.
  ///
  /// In en, this message translates to:
  /// **'This backup was made by a newer Fineva. Update the app first.'**
  String get restoreNewer;

  /// No description provided for @restoreError.
  ///
  /// In en, this message translates to:
  /// **'The data couldn\'t be restored'**
  String get restoreError;

  /// No description provided for @summary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get summary;

  /// No description provided for @cashFlow.
  ///
  /// In en, this message translates to:
  /// **'Cash flow'**
  String get cashFlow;

  /// No description provided for @netResult.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netResult;

  /// No description provided for @savingsRate.
  ///
  /// In en, this message translates to:
  /// **'Savings rate'**
  String get savingsRate;

  /// No description provided for @closingBalance.
  ///
  /// In en, this message translates to:
  /// **'Closing balance'**
  String get closingBalance;

  /// No description provided for @changeInPeriod.
  ///
  /// In en, this message translates to:
  /// **'Change in the period:'**
  String get changeInPeriod;

  /// No description provided for @categoryTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {amount}'**
  String categoryTotal(String amount);

  /// No description provided for @allTime.
  ///
  /// In en, this message translates to:
  /// **'All time'**
  String get allTime;

  /// No description provided for @period.
  ///
  /// In en, this message translates to:
  /// **'Period'**
  String get period;

  /// No description provided for @choosePeriod.
  ///
  /// In en, this message translates to:
  /// **'Choose period'**
  String get choosePeriod;

  /// No description provided for @periodWeek.
  ///
  /// In en, this message translates to:
  /// **'Week'**
  String get periodWeek;

  /// No description provided for @periodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get periodMonth;

  /// No description provided for @periodQuarter.
  ///
  /// In en, this message translates to:
  /// **'Quarter'**
  String get periodQuarter;

  /// No description provided for @periodYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get periodYear;

  /// No description provided for @periodCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get periodCustom;

  /// No description provided for @quarterOfYear.
  ///
  /// In en, this message translates to:
  /// **'Q{quarter} {year}'**
  String quarterOfYear(int quarter, int year);

  /// No description provided for @quarterOfYearShort.
  ///
  /// In en, this message translates to:
  /// **'Q{quarter} {year}'**
  String quarterOfYearShort(int quarter, int year);

  /// No description provided for @noEntriesInPeriod.
  ///
  /// In en, this message translates to:
  /// **'No entries in this period.'**
  String get noEntriesInPeriod;

  /// No description provided for @allEntriesCount.
  ///
  /// In en, this message translates to:
  /// **'All ({count})'**
  String allEntriesCount(int count);

  /// No description provided for @previousPeriod.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previousPeriod;

  /// No description provided for @nextPeriod.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get nextPeriod;

  /// No description provided for @euVatNumber.
  ///
  /// In en, this message translates to:
  /// **'EU VAT number'**
  String get euVatNumber;

  /// No description provided for @euVatNumberHelper.
  ///
  /// In en, this message translates to:
  /// **'HU and the first 8 digits of your tax number'**
  String get euVatNumberHelper;

  /// No description provided for @euVatNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'EU reporting needs your EU VAT number'**
  String get euVatNumberRequired;

  /// No description provided for @euVatNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a valid EU VAT number (HU12345678)'**
  String get euVatNumberInvalid;

  /// No description provided for @euVatNumberMismatch.
  ///
  /// In en, this message translates to:
  /// **'It differs from your tax number: HU and its first 8 digits'**
  String get euVatNumberMismatch;

  /// No description provided for @taxNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'A sole proprietor needs a Hungarian tax number'**
  String get taxNumberRequired;

  /// No description provided for @taxNumberHelper.
  ///
  /// In en, this message translates to:
  /// **'Your tax number: 12345678-1-12'**
  String get taxNumberHelper;

  /// No description provided for @costRatio.
  ///
  /// In en, this message translates to:
  /// **'Cost ratio'**
  String get costRatio;

  /// No description provided for @costRatioGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get costRatioGeneral;

  /// No description provided for @costRatioListed.
  ///
  /// In en, this message translates to:
  /// **'Activities listed in the law'**
  String get costRatioListed;

  /// No description provided for @costRatioRetail.
  ///
  /// In en, this message translates to:
  /// **'Retail trade'**
  String get costRatioRetail;

  /// No description provided for @vatPeriod.
  ///
  /// In en, this message translates to:
  /// **'VAT return'**
  String get vatPeriod;

  /// No description provided for @vatPeriodMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get vatPeriodMonthly;

  /// No description provided for @vatPeriodQuarterly.
  ///
  /// In en, this message translates to:
  /// **'Quarterly'**
  String get vatPeriodQuarterly;

  /// No description provided for @vatPeriodYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get vatPeriodYearly;

  /// No description provided for @businessOnlyText.
  ///
  /// In en, this message translates to:
  /// **'Only for sole proprietors.'**
  String get businessOnlyText;

  /// No description provided for @noTaxationText.
  ///
  /// In en, this message translates to:
  /// **'There is no tax calculation for this kind of taxation.'**
  String get noTaxationText;

  /// No description provided for @businessIncompleteText.
  ///
  /// In en, this message translates to:
  /// **'Your tax number is missing. Complete your profile to keep the business records.'**
  String get businessIncompleteText;

  /// No description provided for @invoices.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoices;

  /// No description provided for @previousYear.
  ///
  /// In en, this message translates to:
  /// **'Previous year'**
  String get previousYear;

  /// No description provided for @nextYear.
  ///
  /// In en, this message translates to:
  /// **'Next year'**
  String get nextYear;

  /// No description provided for @addInvoice.
  ///
  /// In en, this message translates to:
  /// **'New invoice'**
  String get addInvoice;

  /// No description provided for @editInvoice.
  ///
  /// In en, this message translates to:
  /// **'Edit invoice'**
  String get editInvoice;

  /// No description provided for @deleteInvoiceConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this invoice?'**
  String get deleteInvoiceConfirm;

  /// No description provided for @amountRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount'**
  String get amountRequired;

  /// No description provided for @invoiceOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing (revenue)'**
  String get invoiceOutgoing;

  /// No description provided for @invoiceIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming (cost)'**
  String get invoiceIncoming;

  /// No description provided for @invoiceNumber.
  ///
  /// In en, this message translates to:
  /// **'Invoice number'**
  String get invoiceNumber;

  /// No description provided for @invoiceNumberRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the invoice number'**
  String get invoiceNumberRequired;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get paymentMethod;

  /// No description provided for @paymentTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get paymentTransfer;

  /// No description provided for @paymentCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentCash;

  /// No description provided for @paymentCard.
  ///
  /// In en, this message translates to:
  /// **'Card'**
  String get paymentCard;

  /// No description provided for @invoiceDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get invoiceDescription;

  /// No description provided for @partner.
  ///
  /// In en, this message translates to:
  /// **'Partner'**
  String get partner;

  /// No description provided for @partnerDomestic.
  ///
  /// In en, this message translates to:
  /// **'Domestic'**
  String get partnerDomestic;

  /// No description provided for @partnerEu.
  ///
  /// In en, this message translates to:
  /// **'EU'**
  String get partnerEu;

  /// No description provided for @partnerThirdCountry.
  ///
  /// In en, this message translates to:
  /// **'Third country'**
  String get partnerThirdCountry;

  /// No description provided for @partnerName.
  ///
  /// In en, this message translates to:
  /// **'Partner name'**
  String get partnerName;

  /// No description provided for @foreignTaxNumber.
  ///
  /// In en, this message translates to:
  /// **'Tax number'**
  String get foreignTaxNumber;

  /// No description provided for @partnerEuVatNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Country code and number, e.g. DE123456789'**
  String get partnerEuVatNumberInvalid;

  /// No description provided for @dates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get dates;

  /// No description provided for @issueDate.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get issueDate;

  /// No description provided for @fulfillmentDate.
  ///
  /// In en, this message translates to:
  /// **'Fulfilled'**
  String get fulfillmentDate;

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get dueDate;

  /// No description provided for @exchangeRate.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate'**
  String get exchangeRate;

  /// No description provided for @exchangeRateHelper.
  ///
  /// In en, this message translates to:
  /// **'HUF for 1 {code}'**
  String exchangeRateHelper(String code);

  /// No description provided for @exchangeRateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter the exchange rate'**
  String get exchangeRateInvalid;

  /// No description provided for @vatCode.
  ///
  /// In en, this message translates to:
  /// **'VAT'**
  String get vatCode;

  /// No description provided for @netAmount.
  ///
  /// In en, this message translates to:
  /// **'Net'**
  String get netAmount;

  /// No description provided for @vatAmount.
  ///
  /// In en, this message translates to:
  /// **'VAT'**
  String get vatAmount;

  /// No description provided for @grossAmount.
  ///
  /// In en, this message translates to:
  /// **'Gross'**
  String get grossAmount;

  /// No description provided for @reverseChargeText.
  ///
  /// In en, this message translates to:
  /// **'Reverse charge: you pay the {rate}% VAT, and deduct it if you are VAT registered.'**
  String reverseChargeText(int rate);

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paid;

  /// No description provided for @paidRevenueText.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate revenue counts when it is paid'**
  String get paidRevenueText;

  /// No description provided for @paidCostText.
  ///
  /// In en, this message translates to:
  /// **'When you paid it'**
  String get paidCostText;

  /// No description provided for @paidDate.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get paidDate;

  /// No description provided for @paidAmount.
  ///
  /// In en, this message translates to:
  /// **'Paid amount'**
  String get paidAmount;

  /// No description provided for @vatCode27.
  ///
  /// In en, this message translates to:
  /// **'27% VAT'**
  String get vatCode27;

  /// No description provided for @vatCode18.
  ///
  /// In en, this message translates to:
  /// **'18% VAT'**
  String get vatCode18;

  /// No description provided for @vatCode5.
  ///
  /// In en, this message translates to:
  /// **'5% VAT'**
  String get vatCode5;

  /// No description provided for @vatCode0.
  ///
  /// In en, this message translates to:
  /// **'0% VAT'**
  String get vatCode0;

  /// No description provided for @vatCodeAam.
  ///
  /// In en, this message translates to:
  /// **'AAM – subjective VAT exemption'**
  String get vatCodeAam;

  /// No description provided for @vatCodeTam.
  ///
  /// In en, this message translates to:
  /// **'TAM – exempt activity'**
  String get vatCodeTam;

  /// No description provided for @vatCodeAtk.
  ///
  /// In en, this message translates to:
  /// **'ATK – outside the scope of VAT'**
  String get vatCodeAtk;

  /// No description provided for @vatCodeFad.
  ///
  /// In en, this message translates to:
  /// **'FAD – domestic reverse charge'**
  String get vatCodeFad;

  /// No description provided for @vatCodeKbaet.
  ///
  /// In en, this message translates to:
  /// **'KBAET – exempt intra-EU supply of goods'**
  String get vatCodeKbaet;

  /// No description provided for @vatCodeEufad37.
  ///
  /// In en, this message translates to:
  /// **'EUFAD37 – service to an EU business (reverse charge)'**
  String get vatCodeEufad37;

  /// No description provided for @vatCodeEufade.
  ///
  /// In en, this message translates to:
  /// **'EUFADE – other reverse charge supply in the EU'**
  String get vatCodeEufade;

  /// No description provided for @vatCodeEue.
  ///
  /// In en, this message translates to:
  /// **'EUE – supply in another member state'**
  String get vatCodeEue;

  /// No description provided for @vatCodeEuGoods.
  ///
  /// In en, this message translates to:
  /// **'Intra-EU acquisition of goods (reverse charge)'**
  String get vatCodeEuGoods;

  /// No description provided for @vatCodeEuServices.
  ///
  /// In en, this message translates to:
  /// **'Service from the EU (reverse charge)'**
  String get vatCodeEuServices;

  /// No description provided for @vatCodeEam.
  ///
  /// In en, this message translates to:
  /// **'EAM – export, exempt'**
  String get vatCodeEam;

  /// No description provided for @vatCodeHo.
  ///
  /// In en, this message translates to:
  /// **'HO – supply in a third country'**
  String get vatCodeHo;

  /// No description provided for @vatCodeNam.
  ///
  /// In en, this message translates to:
  /// **'NAM – other international exemption'**
  String get vatCodeNam;

  /// No description provided for @vatCodeImportServices.
  ///
  /// In en, this message translates to:
  /// **'Service from a third country (reverse charge)'**
  String get vatCodeImportServices;

  /// No description provided for @vatCodeImportGoods.
  ///
  /// In en, this message translates to:
  /// **'Import of goods (reverse charge)'**
  String get vatCodeImportGoods;

  /// No description provided for @incomeRecord.
  ///
  /// In en, this message translates to:
  /// **'Income record {year}'**
  String incomeRecord(int year);

  /// No description provided for @grossTotal.
  ///
  /// In en, this message translates to:
  /// **'Gross total'**
  String get grossTotal;

  /// No description provided for @openTotal.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get openTotal;

  /// No description provided for @flatRateRevenue.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate revenue (paid, net)'**
  String get flatRateRevenue;

  /// No description provided for @kataRevenue.
  ///
  /// In en, this message translates to:
  /// **'KATA revenue'**
  String get kataRevenue;

  /// No description provided for @kataTaxText.
  ///
  /// In en, this message translates to:
  /// **'KATA tax: {amount} a month'**
  String kataTaxText(String amount);

  /// No description provided for @noInvoices.
  ///
  /// In en, this message translates to:
  /// **'No invoices in this year.'**
  String get noInvoices;

  /// No description provided for @openAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} open'**
  String openAmount(String amount);

  /// No description provided for @flatRateYear.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate taxation {year}'**
  String flatRateYear(int year);

  /// No description provided for @flatRateOverLimit.
  ///
  /// In en, this message translates to:
  /// **'Over the revenue limit: flat-rate taxation ends.'**
  String get flatRateOverLimit;

  /// No description provided for @taxFreeRevenue.
  ///
  /// In en, this message translates to:
  /// **'Tax-free revenue'**
  String get taxFreeRevenue;

  /// No description provided for @taxFreeRevenueHint.
  ///
  /// In en, this message translates to:
  /// **'{income} tax-free income at a {ratio}% cost ratio'**
  String taxFreeRevenueHint(String income, int ratio);

  /// No description provided for @yearlyTaxes.
  ///
  /// In en, this message translates to:
  /// **'Taxes of the year'**
  String get yearlyTaxes;

  /// No description provided for @taxYearUnknown.
  ///
  /// In en, this message translates to:
  /// **'The amounts of {year} are not known yet: those of {known} are used.'**
  String taxYearUnknown(int year, int known);

  /// No description provided for @quarterName.
  ///
  /// In en, this message translates to:
  /// **'Q{quarter}'**
  String quarterName(int quarter);

  /// No description provided for @deadline.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String deadline(String date);

  /// No description provided for @revenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get revenue;

  /// No description provided for @flatRateIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get flatRateIncome;

  /// No description provided for @taxableIncome.
  ///
  /// In en, this message translates to:
  /// **'Taxable income'**
  String get taxableIncome;

  /// No description provided for @taxFreeIncomeHint.
  ///
  /// In en, this message translates to:
  /// **'Tax free: {amount}'**
  String taxFreeIncomeHint(String amount);

  /// No description provided for @szja.
  ///
  /// In en, this message translates to:
  /// **'Personal income tax (15%)'**
  String get szja;

  /// No description provided for @tbContribution.
  ///
  /// In en, this message translates to:
  /// **'Social security contribution (18.5%)'**
  String get tbContribution;

  /// No description provided for @szocho.
  ///
  /// In en, this message translates to:
  /// **'Social contribution tax (13%)'**
  String get szocho;

  /// No description provided for @localTax.
  ///
  /// In en, this message translates to:
  /// **'Local business tax'**
  String get localTax;

  /// No description provided for @chamberFee.
  ///
  /// In en, this message translates to:
  /// **'Chamber fee'**
  String get chamberFee;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @baseHint.
  ///
  /// In en, this message translates to:
  /// **'Base: {amount}'**
  String baseHint(String amount);

  /// No description provided for @toTransfer.
  ///
  /// In en, this message translates to:
  /// **'To transfer'**
  String get toTransfer;

  /// No description provided for @taxCode.
  ///
  /// In en, this message translates to:
  /// **'Tax code {code}'**
  String taxCode(String code);

  /// No description provided for @municipalityAccount.
  ///
  /// In en, this message translates to:
  /// **'to the municipality\'s account'**
  String get municipalityAccount;

  /// No description provided for @taxKindSzja.
  ///
  /// In en, this message translates to:
  /// **'NAV personal income tax'**
  String get taxKindSzja;

  /// No description provided for @taxKindSzocho.
  ///
  /// In en, this message translates to:
  /// **'NAV social contribution tax'**
  String get taxKindSzocho;

  /// No description provided for @taxKindTb.
  ///
  /// In en, this message translates to:
  /// **'NAV social security contribution'**
  String get taxKindTb;

  /// No description provided for @taxKindLocalTax.
  ///
  /// In en, this message translates to:
  /// **'Local business tax'**
  String get taxKindLocalTax;

  /// No description provided for @taxKindChamberFee.
  ///
  /// In en, this message translates to:
  /// **'Hungarian Chamber of Commerce and Industry'**
  String get taxKindChamberFee;

  /// No description provided for @copyAccount.
  ///
  /// In en, this message translates to:
  /// **'Copy the account number'**
  String get copyAccount;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied: {text}'**
  String copied(String text);

  /// No description provided for @vatPayable.
  ///
  /// In en, this message translates to:
  /// **'Payable VAT'**
  String get vatPayable;

  /// No description provided for @vatDeductible.
  ///
  /// In en, this message translates to:
  /// **'Deductible VAT'**
  String get vatDeductible;

  /// No description provided for @vatDeductibleAmount.
  ///
  /// In en, this message translates to:
  /// **'Deducted: {amount}'**
  String vatDeductibleAmount(String amount);

  /// No description provided for @vatDeductibleHint.
  ///
  /// In en, this message translates to:
  /// **'Deductible VAT: {percent}%'**
  String vatDeductibleHint(int percent);

  /// No description provided for @vatDeductibleOwn.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get vatDeductibleOwn;

  /// No description provided for @vatDeductiblePercent.
  ///
  /// In en, this message translates to:
  /// **'Deductible part'**
  String get vatDeductiblePercent;

  /// No description provided for @vatDeductibleInvalid.
  ///
  /// In en, this message translates to:
  /// **'A whole number from 0 to 100'**
  String get vatDeductibleInvalid;

  /// No description provided for @vatNotDeductible.
  ///
  /// In en, this message translates to:
  /// **'Not deductible'**
  String get vatNotDeductible;

  /// No description provided for @reverseCharge.
  ///
  /// In en, this message translates to:
  /// **'Reverse charge'**
  String get reverseCharge;

  /// No description provided for @vatTotalRounded.
  ///
  /// In en, this message translates to:
  /// **'Total (in thousands)'**
  String get vatTotalRounded;

  /// No description provided for @vatExemptReverseChargeText.
  ///
  /// In en, this message translates to:
  /// **'As VAT exempt you pay the reverse charge VAT without deduction.'**
  String get vatExemptReverseChargeText;

  /// No description provided for @vatToPay.
  ///
  /// In en, this message translates to:
  /// **'Balance: to pay'**
  String get vatToPay;

  /// No description provided for @vatToReclaim.
  ///
  /// In en, this message translates to:
  /// **'Balance: to reclaim or carry forward'**
  String get vatToReclaim;

  /// No description provided for @salesWithoutVat.
  ///
  /// In en, this message translates to:
  /// **'Sales without VAT'**
  String get salesWithoutVat;

  /// No description provided for @vatDateRuleText.
  ///
  /// In en, this message translates to:
  /// **'By VAT date: an outgoing invoice counts on its payment date if paid within {days} days of the fulfillment, otherwise on the fulfillment + {days} days; an incoming one on its fulfillment date.'**
  String vatDateRuleText(int days);

  /// No description provided for @vatDateLine.
  ///
  /// In en, this message translates to:
  /// **'VAT date: {date} (the payment date within {days} days of the fulfillment, otherwise the fulfillment + {days} days)'**
  String vatDateLine(String date, int days);

  /// No description provided for @taxTreatment.
  ///
  /// In en, this message translates to:
  /// **'Business tax'**
  String get taxTreatment;

  /// No description provided for @taxTreatmentNone.
  ///
  /// In en, this message translates to:
  /// **'Not a business item'**
  String get taxTreatmentNone;

  /// No description provided for @taxTreatmentRevenue.
  ///
  /// In en, this message translates to:
  /// **'Taxable revenue'**
  String get taxTreatmentRevenue;

  /// No description provided for @taxTreatmentNonTaxableIncome.
  ///
  /// In en, this message translates to:
  /// **'Non-taxable income'**
  String get taxTreatmentNonTaxableIncome;

  /// No description provided for @taxTreatmentWithdrawal.
  ///
  /// In en, this message translates to:
  /// **'Cost: withdrawal (gross)'**
  String get taxTreatmentWithdrawal;

  /// No description provided for @taxTreatmentSzocho.
  ///
  /// In en, this message translates to:
  /// **'Cost: SZOCHO'**
  String get taxTreatmentSzocho;

  /// No description provided for @taxTreatmentOtherCost.
  ///
  /// In en, this message translates to:
  /// **'Cost: other'**
  String get taxTreatmentOtherCost;

  /// No description provided for @taxTreatmentMaterialCost.
  ///
  /// In en, this message translates to:
  /// **'Cost: material'**
  String get taxTreatmentMaterialCost;

  /// No description provided for @taxTreatmentBankCost.
  ///
  /// In en, this message translates to:
  /// **'Cost: bank charges'**
  String get taxTreatmentBankCost;

  /// No description provided for @taxTreatmentAccountingCost.
  ///
  /// In en, this message translates to:
  /// **'Cost: accounting'**
  String get taxTreatmentAccountingCost;

  /// No description provided for @taxTreatmentItCost.
  ///
  /// In en, this message translates to:
  /// **'Cost: IT'**
  String get taxTreatmentItCost;

  /// No description provided for @taxTreatmentNonDeductible.
  ///
  /// In en, this message translates to:
  /// **'Non-deductible spending'**
  String get taxTreatmentNonDeductible;

  /// No description provided for @taxTreatmentVat.
  ///
  /// In en, this message translates to:
  /// **'VAT (not a cost)'**
  String get taxTreatmentVat;

  /// No description provided for @entryExchangeRateHelper.
  ///
  /// In en, this message translates to:
  /// **'{main} / 1 {code} on the day'**
  String entryExchangeRateHelper(String main, String code);

  /// No description provided for @itemizedTab.
  ///
  /// In en, this message translates to:
  /// **'Itemized tax'**
  String get itemizedTab;

  /// No description provided for @assets.
  ///
  /// In en, this message translates to:
  /// **'Assets'**
  String get assets;

  /// No description provided for @itemizedSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Business categories'**
  String get itemizedSetupTitle;

  /// No description provided for @itemizedSetupText.
  ///
  /// In en, this message translates to:
  /// **'The itemized tax is calculated from the entries of the categories with a business tax treatment. Add the categories of the cash-flow ledger (taxable revenue, withdrawal, costs, …), or set the treatment of your own categories.'**
  String get itemizedSetupText;

  /// No description provided for @addBusinessCategories.
  ///
  /// In en, this message translates to:
  /// **'Add the business categories'**
  String get addBusinessCategories;

  /// No description provided for @missingExchangeRates.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry of a foreign currency account has no exchange rate: it is left out.} other{{count} entries of foreign currency accounts have no exchange rate: they are left out.}}'**
  String missingExchangeRates(int count);

  /// No description provided for @itemizedYear.
  ///
  /// In en, this message translates to:
  /// **'Itemized tax {year}'**
  String itemizedYear(int year);

  /// No description provided for @taxableRevenue.
  ///
  /// In en, this message translates to:
  /// **'Taxable revenue'**
  String get taxableRevenue;

  /// No description provided for @costs.
  ///
  /// In en, this message translates to:
  /// **'Costs'**
  String get costs;

  /// No description provided for @depreciationHint.
  ///
  /// In en, this message translates to:
  /// **'Depreciation included: {amount}'**
  String depreciationHint(String amount);

  /// No description provided for @taxBase.
  ///
  /// In en, this message translates to:
  /// **'Tax base'**
  String get taxBase;

  /// No description provided for @vszja.
  ///
  /// In en, this message translates to:
  /// **'Entrepreneurial income tax (9%)'**
  String get vszja;

  /// No description provided for @dividendBase.
  ///
  /// In en, this message translates to:
  /// **'Entrepreneurial dividend base'**
  String get dividendBase;

  /// No description provided for @dividendSzja.
  ///
  /// In en, this message translates to:
  /// **'SZJA on the dividend base (15%)'**
  String get dividendSzja;

  /// No description provided for @szochoOnDividend.
  ///
  /// In en, this message translates to:
  /// **'SZOCHO on the dividend base, after the year'**
  String get szochoOnDividend;

  /// No description provided for @szochoCapHint.
  ///
  /// In en, this message translates to:
  /// **'Up to the cap of {cap}, {paid} paid on the withdrawal'**
  String szochoCapHint(String cap, String paid);

  /// No description provided for @byTreatment.
  ///
  /// In en, this message translates to:
  /// **'By business category'**
  String get byTreatment;

  /// No description provided for @depreciation.
  ///
  /// In en, this message translates to:
  /// **'Depreciation'**
  String get depreciation;

  /// No description provided for @lossCarried.
  ///
  /// In en, this message translates to:
  /// **'Loss of the quarter before'**
  String get lossCarried;

  /// No description provided for @depreciationOfYear.
  ///
  /// In en, this message translates to:
  /// **'Depreciation this year: {amount}'**
  String depreciationOfYear(String amount);

  /// No description provided for @addAsset.
  ///
  /// In en, this message translates to:
  /// **'New asset'**
  String get addAsset;

  /// No description provided for @editAsset.
  ///
  /// In en, this message translates to:
  /// **'Edit asset'**
  String get editAsset;

  /// No description provided for @noAssets.
  ///
  /// In en, this message translates to:
  /// **'No assets yet.'**
  String get noAssets;

  /// No description provided for @assetRemaining.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String assetRemaining(String amount);

  /// No description provided for @deleteAssetConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this asset?'**
  String get deleteAssetConfirm;

  /// No description provided for @purchaseDate.
  ///
  /// In en, this message translates to:
  /// **'Put into use'**
  String get purchaseDate;

  /// No description provided for @supplier.
  ///
  /// In en, this message translates to:
  /// **'Supplier'**
  String get supplier;

  /// No description provided for @assetCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get assetCost;

  /// No description provided for @depreciationRate.
  ///
  /// In en, this message translates to:
  /// **'Yearly depreciation rate'**
  String get depreciationRate;

  /// No description provided for @depreciationRateHelper.
  ///
  /// In en, this message translates to:
  /// **'E.g. 33 for computers, 14.5 for other machines; 100 writes off a small asset at once'**
  String get depreciationRateHelper;

  /// No description provided for @depreciationRateInvalid.
  ///
  /// In en, this message translates to:
  /// **'A rate from 0 to 100'**
  String get depreciationRateInvalid;

  /// No description provided for @vatPeriodBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance of the period'**
  String get vatPeriodBalance;

  /// No description provided for @vatCarriedIn.
  ///
  /// In en, this message translates to:
  /// **'Carried forward from before'**
  String get vatCarriedIn;

  /// No description provided for @searchEntries.
  ///
  /// In en, this message translates to:
  /// **'Note, category, account, amount'**
  String get searchEntries;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get clearSearch;

  /// No description provided for @filterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get filterType;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @noMatchingEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries match the search and filters.'**
  String get noMatchingEntries;

  /// No description provided for @entryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry} other{{count} entries}}'**
  String entryCount(int count);

  /// No description provided for @icon.
  ///
  /// In en, this message translates to:
  /// **'Icon'**
  String get icon;

  /// No description provided for @balanceAt.
  ///
  /// In en, this message translates to:
  /// **'Balance on {date}'**
  String balanceAt(String date);

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @removeFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove the filter'**
  String get removeFilter;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @userTypeFixed.
  ///
  /// In en, this message translates to:
  /// **'A user\'s kind can\'t change after it is created.'**
  String get userTypeFixed;

  /// No description provided for @bookingText.
  ///
  /// In en, this message translates to:
  /// **'The payment is booked as an entry on the account, so it is in the entries and the balances.'**
  String get bookingText;

  /// No description provided for @bookedOn.
  ///
  /// In en, this message translates to:
  /// **'Booked on'**
  String get bookedOn;

  /// No description provided for @notBooked.
  ///
  /// In en, this message translates to:
  /// **'Not booked'**
  String get notBooked;

  /// No description provided for @paidExchangeRate.
  ///
  /// In en, this message translates to:
  /// **'Exchange rate of the payment'**
  String get paidExchangeRate;

  /// No description provided for @paidExchangeRateHelper.
  ///
  /// In en, this message translates to:
  /// **'Empty: the invoice\'s rate'**
  String get paidExchangeRateHelper;

  /// No description provided for @openInvoices.
  ///
  /// In en, this message translates to:
  /// **'Open invoices'**
  String get openInvoices;

  /// No description provided for @receivables.
  ///
  /// In en, this message translates to:
  /// **'Owed to you'**
  String get receivables;

  /// No description provided for @payables.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get payables;

  /// No description provided for @exchangeRates.
  ///
  /// In en, this message translates to:
  /// **'Exchange rates'**
  String get exchangeRates;

  /// No description provided for @exchangeRatesText.
  ///
  /// In en, this message translates to:
  /// **'Main currency, source, rates typed in'**
  String get exchangeRatesText;

  /// No description provided for @updateRates.
  ///
  /// In en, this message translates to:
  /// **'Download the rates now'**
  String get updateRates;

  /// No description provided for @mainCurrency.
  ///
  /// In en, this message translates to:
  /// **'Main currency'**
  String get mainCurrency;

  /// No description provided for @mainCurrencyText.
  ///
  /// In en, this message translates to:
  /// **'The dashboard and the statistics show everything in it. It can\'t be changed later.'**
  String get mainCurrencyText;

  /// No description provided for @mainCurrencySoleProprietor.
  ///
  /// In en, this message translates to:
  /// **'Always the forint for a sole proprietor: the taxes are in forints.'**
  String get mainCurrencySoleProprietor;

  /// No description provided for @rateSource.
  ///
  /// In en, this message translates to:
  /// **'Source of the rates'**
  String get rateSource;

  /// No description provided for @rateSourceMnb.
  ///
  /// In en, this message translates to:
  /// **'MNB'**
  String get rateSourceMnb;

  /// No description provided for @rateSourceEcb.
  ///
  /// In en, this message translates to:
  /// **'ECB'**
  String get rateSourceEcb;

  /// No description provided for @rateSourceManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get rateSourceManual;

  /// No description provided for @rateSourceText.
  ///
  /// In en, this message translates to:
  /// **'MNB: the Magyar Nemzeti Bank\'s official rates. ECB: the European Central Bank\'s reference rates. Manual: only the rates typed in. A rate typed in always goes before a downloaded one of the same day.'**
  String get rateSourceText;

  /// No description provided for @ratesAtStart.
  ///
  /// In en, this message translates to:
  /// **'Download at every start'**
  String get ratesAtStart;

  /// No description provided for @ratesAtStartText.
  ///
  /// In en, this message translates to:
  /// **'The missing rates, if there is a network'**
  String get ratesAtStartText;

  /// No description provided for @ratesDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading the rates…'**
  String get ratesDownloading;

  /// No description provided for @ratesDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed: {error}'**
  String ratesDownloadFailed(String error);

  /// No description provided for @ratesDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded at {time}: {count, plural, =0{no new rate} =1{1 rate} other{{count} rates}}'**
  String ratesDownloaded(String time, int count);

  /// No description provided for @currentRates.
  ///
  /// In en, this message translates to:
  /// **'Today\'s rates'**
  String get currentRates;

  /// No description provided for @noForeignCurrency.
  ///
  /// In en, this message translates to:
  /// **'Every account and invoice is in {code}.'**
  String noForeignCurrency(String code);

  /// No description provided for @missingRates.
  ///
  /// In en, this message translates to:
  /// **'No exchange rate: {codes}'**
  String missingRates(String codes);

  /// No description provided for @manualRates.
  ///
  /// In en, this message translates to:
  /// **'Rates typed in'**
  String get manualRates;

  /// No description provided for @noManualRates.
  ///
  /// In en, this message translates to:
  /// **'None yet.'**
  String get noManualRates;

  /// No description provided for @newManualRate.
  ///
  /// In en, this message translates to:
  /// **'Manual rate'**
  String get newManualRate;

  /// No description provided for @manualRateValue.
  ///
  /// In en, this message translates to:
  /// **'Rate: 1 {code} = ? {main}'**
  String manualRateValue(String code, String main);

  /// No description provided for @manualRateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Give a positive number'**
  String get manualRateInvalid;

  /// No description provided for @accountNotFound.
  ///
  /// In en, this message translates to:
  /// **'This account no longer exists.'**
  String get accountNotFound;

  /// No description provided for @noAccountEntries.
  ///
  /// In en, this message translates to:
  /// **'No entries on this account yet. Add one with the + button.'**
  String get noAccountEntries;

  /// No description provided for @dayBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance'**
  String get dayBalance;

  /// No description provided for @entry.
  ///
  /// In en, this message translates to:
  /// **'Entry'**
  String get entry;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @discardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard the changes'**
  String get discardChanges;

  /// No description provided for @paysInvoice.
  ///
  /// In en, this message translates to:
  /// **'The payment of'**
  String get paysInvoice;

  /// No description provided for @bookedEntryText.
  ///
  /// In en, this message translates to:
  /// **'The payment of an invoice: it is changed on the invoice.'**
  String get bookedEntryText;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @openingBalanceHelper.
  ///
  /// In en, this message translates to:
  /// **'It becomes the account\'s opening entry; later it is changed or deleted there.'**
  String get openingBalanceHelper;

  /// No description provided for @openingDate.
  ///
  /// In en, this message translates to:
  /// **'Opening date'**
  String get openingDate;

  /// No description provided for @accountHasEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It has an entry (the opening one counts too): only an account without entries can be deleted.} other{It has {count} entries (the opening one counts too): only an account without entries can be deleted.}}'**
  String accountHasEntries(int count);

  /// No description provided for @openingEntry.
  ///
  /// In en, this message translates to:
  /// **'Opening balance'**
  String get openingEntry;

  /// No description provided for @newOpeningEntry.
  ///
  /// In en, this message translates to:
  /// **'Give the opening balance'**
  String get newOpeningEntry;

  /// No description provided for @openingAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Give an amount other than 0 (negative if overdrawn)'**
  String get openingAmountInvalid;

  /// No description provided for @mainCurrencyFixed.
  ///
  /// In en, this message translates to:
  /// **'Chosen when the user was made; it can\'t be changed.'**
  String get mainCurrencyFixed;

  /// No description provided for @rateManual.
  ///
  /// In en, this message translates to:
  /// **'typed in'**
  String get rateManual;

  /// No description provided for @noDownloadedRate.
  ///
  /// In en, this message translates to:
  /// **'no downloaded rate'**
  String get noDownloadedRate;

  /// No description provided for @useDownloadedRate.
  ///
  /// In en, this message translates to:
  /// **'Back to the downloaded rate'**
  String get useDownloadedRate;

  /// No description provided for @revaluation.
  ///
  /// In en, this message translates to:
  /// **'Revaluation difference'**
  String get revaluation;

  /// No description provided for @openingEntries.
  ///
  /// In en, this message translates to:
  /// **'Opening entries'**
  String get openingEntries;

  /// No description provided for @transfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get transfer;

  /// No description provided for @newTransfer.
  ///
  /// In en, this message translates to:
  /// **'New transfer'**
  String get newTransfer;

  /// No description provided for @editTransfer.
  ///
  /// In en, this message translates to:
  /// **'Edit transfer'**
  String get editTransfer;

  /// No description provided for @transferFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get transferFrom;

  /// No description provided for @transferTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get transferTo;

  /// No description provided for @transferReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get transferReceived;

  /// No description provided for @transferSameAccount.
  ///
  /// In en, this message translates to:
  /// **'Choose another account'**
  String get transferSameAccount;

  /// No description provided for @transferRateMade.
  ///
  /// In en, this message translates to:
  /// **'1 {code} = {rate}: made from the two amounts'**
  String transferRateMade(String code, String rate);

  /// No description provided for @transferWorth.
  ///
  /// In en, this message translates to:
  /// **'Worth'**
  String get transferWorth;

  /// No description provided for @deleteTransferConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this transfer (both its sides)?'**
  String get deleteTransferConfirm;

  /// No description provided for @transferText.
  ///
  /// In en, this message translates to:
  /// **'Money moved between two of your accounts: no income or expense, the same worth on both sides.'**
  String get transferText;

  /// No description provided for @transferNotFound.
  ///
  /// In en, this message translates to:
  /// **'This transfer no longer exists.'**
  String get transferNotFound;

  /// No description provided for @transferToAccount.
  ///
  /// In en, this message translates to:
  /// **'To {name}'**
  String transferToAccount(String name);

  /// No description provided for @transferFromAccount.
  ///
  /// In en, this message translates to:
  /// **'From {name}'**
  String transferFromAccount(String name);

  /// No description provided for @switchUserConfirm.
  ///
  /// In en, this message translates to:
  /// **'Switch to {name}?'**
  String switchUserConfirm(String name);

  /// No description provided for @switchUserAction.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchUserAction;

  /// No description provided for @balanceAfterEntry.
  ///
  /// In en, this message translates to:
  /// **'Balance after it'**
  String get balanceAfterEntry;

  /// No description provided for @sort.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get sort;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'The newest first'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'The oldest first'**
  String get sortOldest;

  /// No description provided for @sortLargest.
  ///
  /// In en, this message translates to:
  /// **'The largest amount first'**
  String get sortLargest;

  /// No description provided for @sortSmallest.
  ///
  /// In en, this message translates to:
  /// **'The smallest amount first'**
  String get sortSmallest;

  /// No description provided for @accountDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get accountDescription;

  /// No description provided for @bankAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number or IBAN'**
  String get bankAccountNumber;

  /// No description provided for @bankAccountNumberHelper.
  ///
  /// In en, this message translates to:
  /// **'Optional: 12345678-12345678-12345678 or HU42 1177 …'**
  String get bankAccountNumberHelper;

  /// No description provided for @bankAccountNumberInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a valid account number or IBAN'**
  String get bankAccountNumberInvalid;

  /// No description provided for @swiftCode.
  ///
  /// In en, this message translates to:
  /// **'SWIFT / BIC'**
  String get swiftCode;

  /// No description provided for @swiftCodeInvalid.
  ///
  /// In en, this message translates to:
  /// **'8 or 11 letters and digits, e.g. OTPVHUHB'**
  String get swiftCodeInvalid;

  /// No description provided for @accountClosed.
  ///
  /// In en, this message translates to:
  /// **'Account closed'**
  String get accountClosed;

  /// No description provided for @accountClosedText.
  ///
  /// In en, this message translates to:
  /// **'Its entries stay, no new ones can go on it'**
  String get accountClosedText;

  /// No description provided for @closedDate.
  ///
  /// In en, this message translates to:
  /// **'Closed on'**
  String get closedDate;

  /// No description provided for @closeAccountBalance.
  ///
  /// In en, this message translates to:
  /// **'Its balance is {balance} on that day: only a 0 balance can be closed (move the rest first).'**
  String closeAccountBalance(String balance);

  /// No description provided for @closeAccountLaterEntries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{It has an entry after that day.} other{It has {count} entries after that day.}}'**
  String closeAccountLaterEntries(int count);

  /// No description provided for @closedOn.
  ///
  /// In en, this message translates to:
  /// **'Closed on {date}'**
  String closedOn(String date);

  /// No description provided for @closedAccounts.
  ///
  /// In en, this message translates to:
  /// **'Closed accounts'**
  String get closedAccounts;

  /// No description provided for @previousPeriodValue.
  ///
  /// In en, this message translates to:
  /// **'previous: {amount}'**
  String previousPeriodValue(String amount);

  /// No description provided for @revenueRecord.
  ///
  /// In en, this message translates to:
  /// **'Revenue record'**
  String get revenueRecord;

  /// No description provided for @incomeAndCostRecord.
  ///
  /// In en, this message translates to:
  /// **'Income and cost record'**
  String get incomeAndCostRecord;

  /// No description provided for @bankAccounts.
  ///
  /// In en, this message translates to:
  /// **'Bank accounts'**
  String get bankAccounts;

  /// No description provided for @bankAccountName.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get bankAccountName;

  /// No description provided for @addBankAccount.
  ///
  /// In en, this message translates to:
  /// **'New bank account'**
  String get addBankAccount;

  /// No description provided for @editBankAccount.
  ///
  /// In en, this message translates to:
  /// **'Edit bank account'**
  String get editBankAccount;

  /// No description provided for @bankAccountClosed.
  ///
  /// In en, this message translates to:
  /// **'Bank account closed'**
  String get bankAccountClosed;

  /// No description provided for @closedBankAccounts.
  ///
  /// In en, this message translates to:
  /// **'Closed bank accounts'**
  String get closedBankAccounts;

  /// No description provided for @outgoingInvoicesYear.
  ///
  /// In en, this message translates to:
  /// **'Outgoing invoices {year}'**
  String outgoingInvoicesYear(int year);

  /// No description provided for @incomingInvoicesYear.
  ///
  /// In en, this message translates to:
  /// **'Incoming invoices {year}'**
  String incomingInvoicesYear(int year);

  /// No description provided for @revenueRecordText.
  ///
  /// In en, this message translates to:
  /// **'A revenue counts on the day it is received, with the paid net amount of the outgoing invoice in forints. An invoice gets here when it is paid.'**
  String get revenueRecordText;

  /// No description provided for @noRevenue.
  ///
  /// In en, this message translates to:
  /// **'No revenue received in this year.'**
  String get noRevenue;

  /// No description provided for @nextTaxPayment.
  ///
  /// In en, this message translates to:
  /// **'Next tax payment'**
  String get nextTaxPayment;

  /// No description provided for @latestInvoices.
  ///
  /// In en, this message translates to:
  /// **'Latest invoices'**
  String get latestInvoices;

  /// No description provided for @revenueOfYear.
  ///
  /// In en, this message translates to:
  /// **'Revenue {year}'**
  String revenueOfYear(int year);

  /// No description provided for @rateSourceOwnBank.
  ///
  /// In en, this message translates to:
  /// **'Own bank'**
  String get rateSourceOwnBank;

  /// No description provided for @rateSourceReported.
  ///
  /// In en, this message translates to:
  /// **'I chose it and reported it to NAV'**
  String get rateSourceReported;

  /// No description provided for @rateSourceBusinessText.
  ///
  /// In en, this message translates to:
  /// **'On an invoice in another currency the rate of your own credit institution is typed in (the default). The MNB\'s or the ECB\'s rate can be used only if you chose it and reported it to NAV. The choice is for the whole year: its rates are downloaded from 1 January.'**
  String get rateSourceBusinessText;

  /// No description provided for @rateSourceNotReported.
  ///
  /// In en, this message translates to:
  /// **'Not reported: your own bank\'s rate is typed in.'**
  String get rateSourceNotReported;

  /// No description provided for @rateDayFulfillment.
  ///
  /// In en, this message translates to:
  /// **'fulfillment'**
  String get rateDayFulfillment;

  /// No description provided for @rateDayIssue.
  ///
  /// In en, this message translates to:
  /// **'issue'**
  String get rateDayIssue;

  /// No description provided for @invoiceRateHelper.
  ///
  /// In en, this message translates to:
  /// **'HUF for 1 {code} · {source}, {date} ({day})'**
  String invoiceRateHelper(String code, String source, String date, String day);

  /// No description provided for @noOfficialRate.
  ///
  /// In en, this message translates to:
  /// **'No {source} rate of {date} yet'**
  String noOfficialRate(String source, String date);

  /// No description provided for @downloadingRates.
  ///
  /// In en, this message translates to:
  /// **'Downloading the rates…'**
  String get downloadingRates;

  /// No description provided for @rateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'The download failed. Try again, or check the network.'**
  String get rateDownloadFailed;

  /// No description provided for @payments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get payments;

  /// No description provided for @notLinked.
  ///
  /// In en, this message translates to:
  /// **'Not connected to an invoice'**
  String get notLinked;

  /// No description provided for @notLinkedText.
  ///
  /// In en, this message translates to:
  /// **'Without an invoice it isn\'t in the revenue or the VAT.'**
  String get notLinkedText;

  /// No description provided for @unlinkedWarning.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 revenue entry} other{{count} revenue entries}} ({amount}) not connected to an invoice: not in the calculation.'**
  String unlinkedWarning(int count, String amount);

  /// No description provided for @receivedGross.
  ///
  /// In en, this message translates to:
  /// **'Received for invoices, gross'**
  String get receivedGross;

  /// No description provided for @receivedVat.
  ///
  /// In en, this message translates to:
  /// **'VAT in it'**
  String get receivedVat;

  /// No description provided for @receivedNet.
  ///
  /// In en, this message translates to:
  /// **'Base (net): the revenue'**
  String get receivedNet;

  /// No description provided for @recordSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get recordSummary;

  /// No description provided for @recordSummaryFiltered.
  ///
  /// In en, this message translates to:
  /// **'Summary of the filtered entries'**
  String get recordSummaryFiltered;

  /// No description provided for @incomingInvoices.
  ///
  /// In en, this message translates to:
  /// **'Incoming invoices'**
  String get incomingInvoices;

  /// No description provided for @editRevenue.
  ///
  /// In en, this message translates to:
  /// **'Edit revenue'**
  String get editRevenue;

  /// No description provided for @receivedDate.
  ///
  /// In en, this message translates to:
  /// **'Received on'**
  String get receivedDate;

  /// No description provided for @receivedDateText.
  ///
  /// In en, this message translates to:
  /// **'Leave the day received empty until it is paid: it stays among the open ones and doesn\'t count as revenue.'**
  String get receivedDateText;

  /// No description provided for @openRevenues.
  ///
  /// In en, this message translates to:
  /// **'Open, not received yet ({count})'**
  String openRevenues(int count);

  /// No description provided for @missingInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice data missing'**
  String get missingInvoice;

  /// No description provided for @recordBuyer.
  ///
  /// In en, this message translates to:
  /// **'Customer / tax number'**
  String get recordBuyer;

  /// No description provided for @recordIssued.
  ///
  /// In en, this message translates to:
  /// **'Issued on'**
  String get recordIssued;

  /// No description provided for @recordFulfilled.
  ///
  /// In en, this message translates to:
  /// **'Fulfilled on (VAT)'**
  String get recordFulfilled;

  /// No description provided for @recordReceived.
  ///
  /// In en, this message translates to:
  /// **'Received on'**
  String get recordReceived;

  /// No description provided for @recordNet.
  ///
  /// In en, this message translates to:
  /// **'Net revenue (HUF)'**
  String get recordNet;

  /// No description provided for @recordVatRate.
  ///
  /// In en, this message translates to:
  /// **'VAT rate'**
  String get recordVatRate;

  /// No description provided for @recordVat.
  ///
  /// In en, this message translates to:
  /// **'VAT (HUF)'**
  String get recordVat;

  /// No description provided for @recordGross.
  ///
  /// In en, this message translates to:
  /// **'Gross revenue (HUF)'**
  String get recordGross;

  /// No description provided for @linkEntry.
  ///
  /// In en, this message translates to:
  /// **'Choose a recorded entry'**
  String get linkEntry;

  /// No description provided for @chooseEntry.
  ///
  /// In en, this message translates to:
  /// **'Which entry paid it?'**
  String get chooseEntry;

  /// No description provided for @chooseEntryText.
  ///
  /// In en, this message translates to:
  /// **'The entry becomes the payment of the invoice, the balance doesn\'t change.'**
  String get chooseEntryText;

  /// No description provided for @noLinkableEntries.
  ///
  /// In en, this message translates to:
  /// **'No fitting entry. It must be in the invoice\'s currency, at most the open amount, and on the account of its other payments.'**
  String get noLinkableEntries;

  /// No description provided for @linkNeedsAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter the amount of the invoice first.'**
  String get linkNeedsAmount;

  /// No description provided for @unlinkEntry.
  ///
  /// In en, this message translates to:
  /// **'Disconnect'**
  String get unlinkEntry;

  /// No description provided for @unlinkEntryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Disconnect this entry from the invoice? The entry itself stays.'**
  String get unlinkEntryConfirm;

  /// No description provided for @linkInvoice.
  ///
  /// In en, this message translates to:
  /// **'Connect to an invoice'**
  String get linkInvoice;

  /// No description provided for @linkInvoiceText.
  ///
  /// In en, this message translates to:
  /// **'The open invoices in the entry\'s currency, with at least its amount open.'**
  String get linkInvoiceText;

  /// No description provided for @entryLinked.
  ///
  /// In en, this message translates to:
  /// **'Connected to the invoice.'**
  String get entryLinked;

  /// No description provided for @addPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get addPayment;

  /// No description provided for @noPayments.
  ///
  /// In en, this message translates to:
  /// **'Not paid yet.'**
  String get noPayments;

  /// No description provided for @paidOfGross.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} of {gross}'**
  String paidOfGross(String paid, String gross);

  /// No description provided for @wholeAmount.
  ///
  /// In en, this message translates to:
  /// **'the whole amount'**
  String get wholeAmount;

  /// No description provided for @paymentAtMost.
  ///
  /// In en, this message translates to:
  /// **'At most {amount}'**
  String paymentAtMost(String amount);

  /// No description provided for @paymentsTooMuch.
  ///
  /// In en, this message translates to:
  /// **'The payments add up to more than the invoice.'**
  String get paymentsTooMuch;

  /// No description provided for @deletePaymentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this payment?'**
  String get deletePaymentConfirm;

  /// No description provided for @openInvoice.
  ///
  /// In en, this message translates to:
  /// **'Open the invoice'**
  String get openInvoice;

  /// No description provided for @addRevenue.
  ///
  /// In en, this message translates to:
  /// **'New revenue'**
  String get addRevenue;

  /// No description provided for @noOpenInvoices.
  ///
  /// In en, this message translates to:
  /// **'No open invoices.'**
  String get noOpenInvoices;

  /// No description provided for @paymentInvoice.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get paymentInvoice;

  /// No description provided for @chooseInvoice.
  ///
  /// In en, this message translates to:
  /// **'Which invoice was paid?'**
  String get chooseInvoice;

  /// No description provided for @reportMadeOn.
  ///
  /// In en, this message translates to:
  /// **'Made on {date}'**
  String reportMadeOn(String date);

  /// No description provided for @reportRecordNumber.
  ///
  /// In en, this message translates to:
  /// **'No.'**
  String get reportRecordNumber;

  /// No description provided for @reportDocument.
  ///
  /// In en, this message translates to:
  /// **'Document no.'**
  String get reportDocument;

  /// No description provided for @reportRevenueLimit.
  ///
  /// In en, this message translates to:
  /// **'Revenue limit {year}: {amount}'**
  String reportRevenueLimit(int year, String amount);

  /// No description provided for @reportRateNote.
  ///
  /// In en, this message translates to:
  /// **'A revenue in another currency counts at the rate of its invoice: of its fulfillment, or of its issue if that was earlier.'**
  String get reportRateNote;

  /// No description provided for @reportFileName.
  ///
  /// In en, this message translates to:
  /// **'revenue-record-{year}'**
  String reportFileName(int year);

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Send or save'**
  String get sendReport;

  /// No description provided for @exportTab.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get exportTab;

  /// No description provided for @exportAllEntries.
  ///
  /// In en, this message translates to:
  /// **'All of the entries below'**
  String get exportAllEntries;

  /// No description provided for @exportAllOrNone.
  ///
  /// In en, this message translates to:
  /// **'All / none'**
  String get exportAllOrNone;

  /// No description provided for @exportChosen.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 entry chosen} other{{count} entries chosen}}'**
  String exportChosen(int count);

  /// No description provided for @entriesFileName.
  ///
  /// In en, this message translates to:
  /// **'entries-{date}'**
  String entriesFileName(String date);

  /// No description provided for @sendAs.
  ///
  /// In en, this message translates to:
  /// **'Send as {format}'**
  String sendAs(String format);

  /// No description provided for @saveAs.
  ///
  /// In en, this message translates to:
  /// **'Save as {format}'**
  String saveAs(String format);

  /// No description provided for @fileSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get fileSaved;

  /// No description provided for @reportError.
  ///
  /// In en, this message translates to:
  /// **'The file couldn\'t be made.'**
  String get reportError;

  /// No description provided for @cumulativeRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue so far this year'**
  String get cumulativeRevenue;

  /// No description provided for @taxesSoFar.
  ///
  /// In en, this message translates to:
  /// **'Taxes so far this year'**
  String get taxesSoFar;

  /// No description provided for @flatRateSummary.
  ///
  /// In en, this message translates to:
  /// **'Year summary'**
  String get flatRateSummary;

  /// No description provided for @taxesOfYear.
  ///
  /// In en, this message translates to:
  /// **'Taxes of the year'**
  String get taxesOfYear;

  /// No description provided for @quarters.
  ///
  /// In en, this message translates to:
  /// **'Quarters'**
  String get quarters;

  /// No description provided for @flatRateQuarterTitle.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate tax {year} – Q{quarter}'**
  String flatRateQuarterTitle(int year, int quarter);

  /// No description provided for @flatRateSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Flat-rate tax {year} – year summary'**
  String flatRateSummaryTitle(int year);

  /// No description provided for @flatRateQuarterFile.
  ///
  /// In en, this message translates to:
  /// **'flat-rate-tax-{year}-q{quarter}'**
  String flatRateQuarterFile(int year, int quarter);

  /// No description provided for @flatRateSummaryFile.
  ///
  /// In en, this message translates to:
  /// **'flat-rate-tax-{year}-summary'**
  String flatRateSummaryFile(int year);

  /// No description provided for @reportItem.
  ///
  /// In en, this message translates to:
  /// **'Item'**
  String get reportItem;

  /// No description provided for @reportBase.
  ///
  /// In en, this message translates to:
  /// **'Base (HUF)'**
  String get reportBase;

  /// No description provided for @reportAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount (HUF)'**
  String get reportAmount;

  /// No description provided for @reportPayee.
  ///
  /// In en, this message translates to:
  /// **'Payee'**
  String get reportPayee;

  /// No description provided for @reportTaxCode.
  ///
  /// In en, this message translates to:
  /// **'Tax code'**
  String get reportTaxCode;

  /// No description provided for @reportAccount.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get reportAccount;

  /// No description provided for @taxFreeIncome.
  ///
  /// In en, this message translates to:
  /// **'Tax-free income'**
  String get taxFreeIncome;

  /// No description provided for @deadlineLabel.
  ///
  /// In en, this message translates to:
  /// **'Deadline'**
  String get deadlineLabel;

  /// No description provided for @flatRateCost.
  ///
  /// In en, this message translates to:
  /// **'Costs'**
  String get flatRateCost;

  /// No description provided for @costRatioHint.
  ///
  /// In en, this message translates to:
  /// **'{ratio}% cost ratio'**
  String costRatioHint(int ratio);

  /// No description provided for @taxFreePart.
  ///
  /// In en, this message translates to:
  /// **'Tax-free part'**
  String get taxFreePart;

  /// No description provided for @taxFreePartHint.
  ///
  /// In en, this message translates to:
  /// **'Half the minimum wage of the year: {amount}'**
  String taxFreePartHint(String amount);

  /// No description provided for @taxFreeRevenueNote.
  ///
  /// In en, this message translates to:
  /// **'No tax up to a revenue of {amount} (with this cost ratio).'**
  String taxFreeRevenueNote(String amount);

  /// No description provided for @qualifiedActivity.
  ///
  /// In en, this message translates to:
  /// **'Needs a secondary qualification'**
  String get qualifiedActivity;

  /// No description provided for @qualifiedActivityText.
  ///
  /// In en, this message translates to:
  /// **'The activity needs at least a secondary school or vocational qualification: the minimum contribution base is the guaranteed minimum wage, not the minimum wage'**
  String get qualifiedActivityText;

  /// No description provided for @minimumWageName.
  ///
  /// In en, this message translates to:
  /// **'minimum wage'**
  String get minimumWageName;

  /// No description provided for @guaranteedMinimumWageName.
  ///
  /// In en, this message translates to:
  /// **'guaranteed minimum wage'**
  String get guaranteedMinimumWageName;

  /// No description provided for @minimumBaseHint.
  ///
  /// In en, this message translates to:
  /// **'Base: {amount}, the minimum (3 × {monthly})'**
  String minimumBaseHint(String amount, String monthly);

  /// No description provided for @minimumBaseNote.
  ///
  /// In en, this message translates to:
  /// **'Main occupation: the TB contribution and the SZOCHO are due on at least {amount} a month ({wage}), also when the income is less.'**
  String minimumBaseNote(String amount, String wage);

  /// No description provided for @minimumBasesNote.
  ///
  /// In en, this message translates to:
  /// **'Main occupation: the TB contribution is due on at least {amount} a month ({wage}), the SZOCHO on at least {szocho} (112.5% of the minimum wage), also when the income is less.'**
  String minimumBasesNote(String amount, String wage, String szocho);

  /// No description provided for @szjaBase.
  ///
  /// In en, this message translates to:
  /// **'SZJA base'**
  String get szjaBase;

  /// No description provided for @allowanceMother.
  ///
  /// In en, this message translates to:
  /// **'Mothers\' SZJA exemption'**
  String get allowanceMother;

  /// No description provided for @allowanceUnder25.
  ///
  /// In en, this message translates to:
  /// **'Under 25s\' allowance'**
  String get allowanceUnder25;

  /// No description provided for @allowancePersonal.
  ///
  /// In en, this message translates to:
  /// **'Personal allowance'**
  String get allowancePersonal;

  /// No description provided for @allowanceFirstMarriage.
  ///
  /// In en, this message translates to:
  /// **'First marriage allowance'**
  String get allowanceFirstMarriage;

  /// No description provided for @allowanceFamily.
  ///
  /// In en, this message translates to:
  /// **'Family allowance'**
  String get allowanceFamily;

  /// No description provided for @reducedCapacity.
  ///
  /// In en, this message translates to:
  /// **'Reduced work capacity'**
  String get reducedCapacity;

  /// No description provided for @familyCredit.
  ///
  /// In en, this message translates to:
  /// **'Family contribution allowance'**
  String get familyCredit;

  /// No description provided for @szochoCredit.
  ///
  /// In en, this message translates to:
  /// **'SZOCHO allowance'**
  String get szochoCredit;

  /// No description provided for @minimumBaseHintPlain.
  ///
  /// In en, this message translates to:
  /// **'Base: {amount}, the minimum'**
  String minimumBaseHintPlain(String amount);

  /// No description provided for @yearData.
  ///
  /// In en, this message translates to:
  /// **'The year\'s details'**
  String get yearData;

  /// No description provided for @yearDataTitle.
  ///
  /// In en, this message translates to:
  /// **'Details of {year}'**
  String yearDataTitle(int year);

  /// No description provided for @yearDataText.
  ///
  /// In en, this message translates to:
  /// **'Occupation and allowances month by month: for the whole year, or month by month if they change in it. A new year starts from the last one.'**
  String get yearDataText;

  /// No description provided for @occupation.
  ///
  /// In en, this message translates to:
  /// **'Occupation'**
  String get occupation;

  /// No description provided for @occupationMain.
  ///
  /// In en, this message translates to:
  /// **'Main'**
  String get occupationMain;

  /// No description provided for @occupationSecondary.
  ///
  /// In en, this message translates to:
  /// **'Secondary'**
  String get occupationSecondary;

  /// No description provided for @occupationText.
  ///
  /// In en, this message translates to:
  /// **'Main: no employment of at least 36 hours a week beside it, so the contributions have a minimum. Secondary: no minimum.'**
  String get occupationText;

  /// No description provided for @byMonth.
  ///
  /// In en, this message translates to:
  /// **'By month'**
  String get byMonth;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @mainMonthsText.
  ///
  /// In en, this message translates to:
  /// **'The months of main occupation:'**
  String get mainMonthsText;

  /// No description provided for @allowanceMonthsText.
  ///
  /// In en, this message translates to:
  /// **'The months it is due in:'**
  String get allowanceMonthsText;

  /// No description provided for @children.
  ///
  /// In en, this message translates to:
  /// **'Dependent children'**
  String get children;

  /// No description provided for @childrenText.
  ///
  /// In en, this message translates to:
  /// **'Children counted for the family allowance; 4 means four or more.'**
  String get childrenText;

  /// No description provided for @under25Text.
  ///
  /// In en, this message translates to:
  /// **'No SZJA on up to {amount} a month; due last in the month you turn 25.'**
  String under25Text(String amount);

  /// No description provided for @motherText.
  ///
  /// In en, this message translates to:
  /// **'No SZJA for mothers under 30, or with two, three, four or more children (the age limits as the law says in the year).'**
  String get motherText;

  /// No description provided for @firstMarriageText.
  ///
  /// In en, this message translates to:
  /// **'5 000 Ft less SZJA a month (a tax base of 33 335 Ft) for 24 months after the wedding; the spouses can share it.'**
  String get firstMarriageText;

  /// No description provided for @personalAllowanceText.
  ///
  /// In en, this message translates to:
  /// **'Severe disability: the SZJA base is a third of the minimum wage less a month.'**
  String get personalAllowanceText;

  /// No description provided for @reducedCapacityText.
  ///
  /// In en, this message translates to:
  /// **'No SZOCHO on up to twice the minimum wage a month.'**
  String get reducedCapacityText;

  /// No description provided for @businessStart.
  ///
  /// In en, this message translates to:
  /// **'Start of the business'**
  String get businessStart;

  /// No description provided for @businessStartText.
  ///
  /// In en, this message translates to:
  /// **'If it started during the year (or flat-rate taxation, e.g. after KATA): in that year the revenue limit, the minimum contributions and the local tax are for its days.'**
  String get businessStartText;

  /// No description provided for @noAllowances.
  ///
  /// In en, this message translates to:
  /// **'No allowances'**
  String get noAllowances;

  /// No description provided for @occupationAllYear.
  ///
  /// In en, this message translates to:
  /// **'{main, select, true{Main occupation} other{Secondary occupation}} all year'**
  String occupationAllYear(String main);

  /// No description provided for @occupationMonths.
  ///
  /// In en, this message translates to:
  /// **'Main occupation in {count} months'**
  String occupationMonths(int count);

  /// No description provided for @childrenCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 child} other{{count} children}}'**
  String childrenCount(int count);

  /// No description provided for @partYearNote.
  ///
  /// In en, this message translates to:
  /// **'Started on {date}: the revenue limit, the minimum contributions and the local tax are for the days since.'**
  String partYearNote(String date);

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @localTaxBanded.
  ///
  /// In en, this message translates to:
  /// **'Banded (fixed base)'**
  String get localTaxBanded;

  /// No description provided for @localTaxBandedText.
  ///
  /// In en, this message translates to:
  /// **'Up to a yearly revenue of 25 million Ft (a retailer\'s 120 million) a fixed base by the revenue: 2.5, 6 or 8.5 million Ft. To be chosen by 31 May of the year, it stays until revoked; paid once a year by 31 May (an advance equal to the tax of the year before). No exemptions or allowances with it.'**
  String get localTaxBandedText;

  /// No description provided for @localTaxGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get localTaxGeneral;

  /// No description provided for @localTaxGeneralText.
  ///
  /// In en, this message translates to:
  /// **'On the revenue (the deductions, e.g. materials, the cost of goods sold, subcontractors, aren\'t known here). Advances on 15 March and 15 September, half of the tax of the year before each; the balance by 31 May of the next year.'**
  String get localTaxGeneralText;

  /// No description provided for @localTaxRate.
  ///
  /// In en, this message translates to:
  /// **'The municipality\'s rate (%)'**
  String get localTaxRate;

  /// No description provided for @localTaxRateHelper.
  ///
  /// In en, this message translates to:
  /// **'At most 2%, e.g. 2 or 1.6'**
  String get localTaxRateHelper;

  /// No description provided for @localTaxRateError.
  ///
  /// In en, this message translates to:
  /// **'A number from 0 to 2'**
  String get localTaxRateError;

  /// No description provided for @localTaxAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance for {year}, {date}'**
  String localTaxAdvance(int year, String date);

  /// No description provided for @localTaxBalance.
  ///
  /// In en, this message translates to:
  /// **'Balance of {year}, {date}'**
  String localTaxBalance(int year, String date);

  /// No description provided for @localTaxYearBanded.
  ///
  /// In en, this message translates to:
  /// **'The local business tax of {year}: {amount} (banded, base {base}, {rate}).'**
  String localTaxYearBanded(int year, String amount, String base, String rate);

  /// No description provided for @localTaxYearGeneral.
  ///
  /// In en, this message translates to:
  /// **'The local business tax of {year}: {amount} (on the revenue, {rate}).'**
  String localTaxYearGeneral(int year, String amount, String rate);

  /// No description provided for @taxYearProvisional.
  ///
  /// In en, this message translates to:
  /// **'The amounts of {year} follow the decisions not yet published (the minimum wage decree, the tax laws): to be checked.'**
  String taxYearProvisional(int year);

  /// No description provided for @rateHistory.
  ///
  /// In en, this message translates to:
  /// **'Downloaded rates'**
  String get rateHistory;

  /// No description provided for @rateHistoryText.
  ///
  /// In en, this message translates to:
  /// **'A currency\'s MNB or ECB rates day by day'**
  String get rateHistoryText;

  /// No description provided for @rateOfDay.
  ///
  /// In en, this message translates to:
  /// **'Rate for a day'**
  String get rateOfDay;

  /// No description provided for @ratePublished.
  ///
  /// In en, this message translates to:
  /// **'Published {date} ({source})'**
  String ratePublished(String date, String source);

  /// No description provided for @noRateForDay.
  ///
  /// In en, this message translates to:
  /// **'No downloaded rate for this day.'**
  String get noRateForDay;

  /// No description provided for @noRatesInMonth.
  ///
  /// In en, this message translates to:
  /// **'No downloaded rates in this month.'**
  String get noRatesInMonth;

  /// No description provided for @downloadYearRates.
  ///
  /// In en, this message translates to:
  /// **'Download the rates of {year}'**
  String downloadYearRates(int year);

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Online sync (test)'**
  String get syncTitle;

  /// No description provided for @syncOffText.
  ///
  /// In en, this message translates to:
  /// **'Your data on several devices, through a server. Off: nothing leaves this device.'**
  String get syncOffText;

  /// No description provided for @syncSignInText.
  ///
  /// In en, this message translates to:
  /// **'The data of every user on this device, with the tax identifiers, will be stored on Fineva\'s server under this account. Before that a backup is made on this device.'**
  String get syncSignInText;

  /// No description provided for @syncEmail.
  ///
  /// In en, this message translates to:
  /// **'E-mail'**
  String get syncEmail;

  /// No description provided for @calculatorClear.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get calculatorClear;

  /// No description provided for @calculatorBack.
  ///
  /// In en, this message translates to:
  /// **'Delete the last'**
  String get calculatorBack;

  /// No description provided for @calculatorDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get calculatorDone;

  /// No description provided for @calculatorError.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be calculated'**
  String get calculatorError;

  /// No description provided for @syncPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get syncPassword;

  /// No description provided for @showPassword.
  ///
  /// In en, this message translates to:
  /// **'Show the password'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide the password'**
  String get hidePassword;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Fill this in'**
  String get signInRequired;

  /// No description provided for @signInRefused.
  ///
  /// In en, this message translates to:
  /// **'Wrong e-mail or password'**
  String get signInRefused;

  /// No description provided for @signInOffline.
  ///
  /// In en, this message translates to:
  /// **'The server can\'t be reached. Check the network connection.'**
  String get signInOffline;

  /// No description provided for @signInOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'This device syncs with another account. To change it, leave the server first.'**
  String get signInOtherAccount;

  /// No description provided for @syncPreparing.
  ///
  /// In en, this message translates to:
  /// **'Looking at the server\'s data…'**
  String get syncPreparing;

  /// No description provided for @syncStarting.
  ///
  /// In en, this message translates to:
  /// **'Syncing for the first time…'**
  String get syncStarting;

  /// No description provided for @syncStartError.
  ///
  /// In en, this message translates to:
  /// **'The sync couldn\'t be switched on'**
  String get syncStartError;

  /// No description provided for @syncChoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'There is data on both sides'**
  String get syncChoiceTitle;

  /// No description provided for @syncChoiceText.
  ///
  /// In en, this message translates to:
  /// **'On the server: {server}\nOn this device: {device}'**
  String syncChoiceText(String server, String device);

  /// No description provided for @syncUseServer.
  ///
  /// In en, this message translates to:
  /// **'Use the server\'s data'**
  String get syncUseServer;

  /// No description provided for @syncUseServerText.
  ///
  /// In en, this message translates to:
  /// **'It replaces every user\'s data on this device. A backup of this device\'s data is kept (Automatic backups).'**
  String get syncUseServerText;

  /// No description provided for @syncKeepBoth.
  ///
  /// In en, this message translates to:
  /// **'Keep both'**
  String get syncKeepBoth;

  /// No description provided for @syncKeepBothText.
  ///
  /// In en, this message translates to:
  /// **'This device\'s users go up beside the server\'s, as separate users. Nothing is merged.'**
  String get syncKeepBothText;

  /// No description provided for @syncSameUsers.
  ///
  /// In en, this message translates to:
  /// **'The same user is on both sides, so they can\'t be kept apart: only the server\'s data can be used. What was changed on this device while the sync was off stays only in the backup.'**
  String get syncSameUsers;

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'Synced'**
  String get syncDone;

  /// No description provided for @syncWorking.
  ///
  /// In en, this message translates to:
  /// **'Syncing…'**
  String get syncWorking;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline; the changes go up later'**
  String get syncOffline;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Sync error; it tries again'**
  String get syncError;

  /// No description provided for @syncSignedOut.
  ///
  /// In en, this message translates to:
  /// **'Signed out: sign in again'**
  String get syncSignedOut;

  /// No description provided for @syncPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused; the changes are collected'**
  String get syncPaused;

  /// No description provided for @syncPending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change not uploaded} other{{count} changes not uploaded}}'**
  String syncPending(int count);

  /// No description provided for @syncConflicts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change} other{{count} changes}} clashed with another device\'s: choose which one stays'**
  String syncConflicts(int count);

  /// No description provided for @syncSignInAgain.
  ///
  /// In en, this message translates to:
  /// **'Sign in again'**
  String get syncSignInAgain;

  /// No description provided for @syncLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave the server'**
  String get syncLeave;

  /// No description provided for @syncLeaveText.
  ///
  /// In en, this message translates to:
  /// **'Stops the sync for good; the data stays on this device and on the server'**
  String get syncLeaveText;

  /// No description provided for @syncLeaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'The sync stops for good, and this device\'s later changes won\'t go up. The data stays on this device and on the server. To stop it only for a while, use the switch.'**
  String get syncLeaveConfirm;

  /// No description provided for @syncLeavePending.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 change isn\'t} other{{count} changes aren\'t}} on the server yet, and will stay only on this device.'**
  String syncLeavePending(int count);

  /// No description provided for @syncLeaveError.
  ///
  /// In en, this message translates to:
  /// **'Leaving the server failed'**
  String get syncLeaveError;

  /// No description provided for @syncRestoreNote.
  ///
  /// In en, this message translates to:
  /// **'The online sync will be switched off, the server\'s data stays as it is.'**
  String get syncRestoreNote;

  /// No description provided for @autoBackups.
  ///
  /// In en, this message translates to:
  /// **'Automatic backups'**
  String get autoBackups;

  /// No description provided for @autoBackupsText.
  ///
  /// In en, this message translates to:
  /// **'Made while the sync is on; restore one of them'**
  String get autoBackupsText;

  /// No description provided for @autoBackupStart.
  ///
  /// In en, this message translates to:
  /// **'Before the sync was switched on'**
  String get autoBackupStart;

  /// No description provided for @autoBackupDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get autoBackupDaily;

  /// No description provided for @syncOnboarding.
  ///
  /// In en, this message translates to:
  /// **'I already use Fineva on another device'**
  String get syncOnboarding;

  /// No description provided for @syncNothingOnServer.
  ///
  /// In en, this message translates to:
  /// **'There is no data on the server yet. Set up a user here, it will be synced.'**
  String get syncNothingOnServer;

  /// No description provided for @syncDecisions.
  ///
  /// In en, this message translates to:
  /// **'Sync: to be decided'**
  String get syncDecisions;

  /// No description provided for @syncDecisionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 thing waits} other{{count} things wait}} for you'**
  String syncDecisionsCount(int count);

  /// No description provided for @syncNoDecisions.
  ///
  /// In en, this message translates to:
  /// **'Nothing to decide: the devices agree.'**
  String get syncNoDecisions;

  /// No description provided for @syncConflictText.
  ///
  /// In en, this message translates to:
  /// **'Made on one of your devices, but another device had changed the same. Until you choose, the current one is valid. If there are several, decide them from the top.'**
  String get syncConflictText;

  /// No description provided for @syncConflictMade.
  ///
  /// In en, this message translates to:
  /// **'Clashing change, {date}'**
  String syncConflictMade(String date);

  /// No description provided for @syncRefusedMade.
  ///
  /// In en, this message translates to:
  /// **'Change refused by the server, {date}'**
  String syncRefusedMade(String date);

  /// No description provided for @syncVersionChanged.
  ///
  /// In en, this message translates to:
  /// **'The change'**
  String get syncVersionChanged;

  /// No description provided for @syncVersionCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current'**
  String get syncVersionCurrent;

  /// No description provided for @syncUseChange.
  ///
  /// In en, this message translates to:
  /// **'Use the change'**
  String get syncUseChange;

  /// No description provided for @syncKeepCurrent.
  ///
  /// In en, this message translates to:
  /// **'Keep the current'**
  String get syncKeepCurrent;

  /// No description provided for @syncDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get syncDeleted;

  /// No description provided for @syncMissing.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get syncMissing;

  /// No description provided for @syncSettled.
  ///
  /// In en, this message translates to:
  /// **'The two are the same by now, there is nothing to choose.'**
  String get syncSettled;

  /// No description provided for @syncSettle.
  ///
  /// In en, this message translates to:
  /// **'Remove from the list'**
  String get syncSettle;

  /// No description provided for @syncOtherDetails.
  ///
  /// In en, this message translates to:
  /// **'Other details differ'**
  String get syncOtherDetails;

  /// No description provided for @syncApplyError.
  ///
  /// In en, this message translates to:
  /// **'This change can\'t be used: what it belongs to is deleted, or it is in use on another device. The current one stays.'**
  String get syncApplyError;

  /// No description provided for @syncDropError.
  ///
  /// In en, this message translates to:
  /// **'The server can\'t be reached. Decide it again when the sync works.'**
  String get syncDropError;

  /// No description provided for @syncDecideOnline.
  ///
  /// In en, this message translates to:
  /// **'Deciding needs a working sync.'**
  String get syncDecideOnline;

  /// No description provided for @syncProblems.
  ///
  /// In en, this message translates to:
  /// **'To be checked'**
  String get syncProblems;

  /// No description provided for @syncProblemsText.
  ///
  /// In en, this message translates to:
  /// **'Each change was right by itself, but made on two devices at once they don\'t fit together.'**
  String get syncProblemsText;

  /// No description provided for @syncOverpaid.
  ///
  /// In en, this message translates to:
  /// **'The payments add up to more than the invoice'**
  String get syncOverpaid;

  /// No description provided for @syncClosedUsed.
  ///
  /// In en, this message translates to:
  /// **'Closed account with a balance or later entries: {name}'**
  String syncClosedUsed(String name);

  /// No description provided for @changedMeanwhile.
  ///
  /// In en, this message translates to:
  /// **'Another device changed this while you had it open. Saving puts your version in place of that one. Save it?'**
  String get changedMeanwhile;

  /// No description provided for @deletedMeanwhile.
  ///
  /// In en, this message translates to:
  /// **'Another device deleted this while you had it open, it can\'t be saved.'**
  String get deletedMeanwhile;

  /// No description provided for @importStatement.
  ///
  /// In en, this message translates to:
  /// **'Import a statement'**
  String get importStatement;

  /// No description provided for @importStatementOf.
  ///
  /// In en, this message translates to:
  /// **'Statement: {number}, {from} – {to}'**
  String importStatementOf(String number, String from, String to);

  /// No description provided for @importReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the statement…'**
  String get importReading;

  /// No description provided for @importEngine.
  ///
  /// In en, this message translates to:
  /// **'The PDF reader couldn\'t start, the file itself may be right. Close Fineva and start it again.'**
  String get importEngine;

  /// No description provided for @importUnreadable.
  ///
  /// In en, this message translates to:
  /// **'This file can\'t be read. Choose the PDF of the bank\'s statement, one without a password.'**
  String get importUnreadable;

  /// No description provided for @importNoText.
  ///
  /// In en, this message translates to:
  /// **'There is only a picture in this PDF, no text to read. Choose the statement downloaded from the internet bank.'**
  String get importNoText;

  /// No description provided for @importUnknown.
  ///
  /// In en, this message translates to:
  /// **'This isn\'t a statement Fineva knows. For now it reads OTP Bank\'s account statements in PDF.'**
  String get importUnknown;

  /// No description provided for @importSums.
  ///
  /// In en, this message translates to:
  /// **'The items read don\'t add up to the statement\'s own balances, so nothing is imported.'**
  String get importSums;

  /// No description provided for @importOtherCurrency.
  ///
  /// In en, this message translates to:
  /// **'The statement is in {statement}, this account in {account}.'**
  String importOtherCurrency(String statement, String account);

  /// No description provided for @importOtherAccount.
  ///
  /// In en, this message translates to:
  /// **'The statement is of another account: {number}.'**
  String importOtherAccount(String number);

  /// No description provided for @importOtherAccountNamed.
  ///
  /// In en, this message translates to:
  /// **'The statement is of another account: {name}.'**
  String importOtherAccountNamed(String name);

  /// No description provided for @importNoNumber.
  ///
  /// In en, this message translates to:
  /// **'The statement is of the account {number}, but no Hungarian account number is given for \"{name}\", so it can\'t be compared. Is it of this account?'**
  String importNoNumber(String number, String name);

  /// No description provided for @importYes.
  ///
  /// In en, this message translates to:
  /// **'Yes, go on'**
  String get importYes;

  /// No description provided for @importNothing.
  ///
  /// In en, this message translates to:
  /// **'There are no items on this statement.'**
  String get importNothing;

  /// No description provided for @importClosing.
  ///
  /// In en, this message translates to:
  /// **'Closing balance of the statement'**
  String get importClosing;

  /// No description provided for @importClosingHere.
  ///
  /// In en, this message translates to:
  /// **'In Fineva that day, with the import'**
  String get importClosingHere;

  /// No description provided for @importMatches.
  ///
  /// In en, this message translates to:
  /// **'The two are the same.'**
  String get importMatches;

  /// No description provided for @importDiffers.
  ///
  /// In en, this message translates to:
  /// **'Difference: {amount}. Something is missing from Fineva, or is recorded with another amount or day.'**
  String importDiffers(String amount);

  /// No description provided for @importRecorded.
  ///
  /// In en, this message translates to:
  /// **'Seems recorded already: {entry}'**
  String importRecorded(String entry);

  /// No description provided for @importBeforeOpening.
  ///
  /// In en, this message translates to:
  /// **'Before the opening balance, which has it already'**
  String get importBeforeOpening;

  /// No description provided for @importNoCategory.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chosen item has} other{{count} chosen items have}} no category'**
  String importNoCategory(int count);

  /// No description provided for @importItems.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing chosen} =1{Import 1 item} other{Import {count} items}}'**
  String importItems(int count);

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 item} other{{count} items}} imported'**
  String importDone(int count);

  /// No description provided for @importBankText.
  ///
  /// In en, this message translates to:
  /// **'The bank\'s text'**
  String get importBankText;

  /// No description provided for @importTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer with'**
  String get importTransfer;

  /// No description provided for @importNoTransfer.
  ///
  /// In en, this message translates to:
  /// **'Not a transfer'**
  String get importNoTransfer;

  /// No description provided for @importSame.
  ///
  /// In en, this message translates to:
  /// **'The same is set for the similar items not changed yet.'**
  String get importSame;

  /// No description provided for @importLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave without importing? What you set here will be lost.'**
  String get importLeave;

  /// No description provided for @importLeaveYes.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get importLeaveYes;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hu'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hu':
      return AppLocalizationsHu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
