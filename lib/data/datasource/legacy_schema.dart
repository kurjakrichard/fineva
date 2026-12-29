import 'package:sqlite3/common.dart' show CommonDatabase;

/// The database before the sync: whole number ids, schema versions 1 to
/// [version]. Frozen: only `convertLegacyDatabase` uses it, to bring an old
/// database (or backup) to version 20 before copying it into today's
/// (`AppSchema`). The table names are written out, so renaming one of
/// today's doesn't change it.
abstract final class LegacySchema {
  /// The last version.
  static const int version = 20;

  /// Brings [db] from version [from] (0: an empty database) to [to].
  static void upgrade(CommonDatabase db, int from, {int to = version}) {
    db.execute('BEGIN');
    try {
      for (var step = from; step < to; step++) {
        _steps[step].forEach(db.execute);
      }
      db.userVersion = to;
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  /// The step to version n is at n - 1.
  static const List<List<String>> _steps = [
    _v1, _v2, _v3, _v4, _v5, _v6, _v7, _v8, _v9, _v10, //
    _v11, _v12, _v13, _v14, _v15, _v16, _v17, _v18, _v19, _v20,
  ];

  // Version 1: accounts, categories and entries of the only user.
  static const List<String> _v1 = [
    '''
    CREATE TABLE accounts (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      currency TEXT NOT NULL,
      initial_balance INTEGER NOT NULL DEFAULT 0
    )''',
    '''
    CREATE TABLE categories (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      color INTEGER NOT NULL,
      system_key TEXT
    )''',
    '''
    CREATE TABLE entries (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      account_id INTEGER NOT NULL
        REFERENCES accounts(id) ON DELETE CASCADE,
      category_id INTEGER
        REFERENCES categories(id) ON DELETE SET NULL,
      type TEXT NOT NULL,
      amount INTEGER NOT NULL CHECK (amount > 0),
      date TEXT NOT NULL,
      note TEXT NOT NULL DEFAULT ''
    )''',
    'CREATE INDEX entries_date_idx ON entries (date)',
    'CREATE INDEX entries_account_idx ON entries (account_id)',
  ];

  // Version 2: the profile of the only user (one row, id 1).
  static const List<String> _v2 = [
    '''
    CREATE TABLE profile (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      user_type TEXT NOT NULL,
      tax_regime TEXT NOT NULL,
      vat_status TEXT NOT NULL,
      eu_reporting INTEGER NOT NULL DEFAULT 0
    )''',
  ];

  // Version 3: the user's name, address and tax identifiers.
  static const List<String> _v3 = [
    "ALTER TABLE profile ADD COLUMN name TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE profile ADD COLUMN address TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE profile ADD COLUMN tax_id TEXT NOT NULL DEFAULT ''",
    "ALTER TABLE profile ADD COLUMN tax_number TEXT NOT NULL DEFAULT ''",
  ];

  // Version 4: several users, each with their own accounts and categories.
  // The existing data goes to the first user. (user_id can only be added as
  // a nullable column: a NOT NULL one would need a rebuilt table, and
  // dropping a table with foreign keys on deletes its entries.)
  static const List<String> _v4 = [
    '''
    CREATE TABLE profiles (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      name TEXT NOT NULL DEFAULT '',
      address TEXT NOT NULL DEFAULT '',
      tax_id TEXT NOT NULL DEFAULT '',
      tax_number TEXT NOT NULL DEFAULT '',
      user_type TEXT NOT NULL,
      tax_regime TEXT NOT NULL,
      vat_status TEXT NOT NULL,
      eu_reporting INTEGER NOT NULL DEFAULT 0
    )''',
    '''
    INSERT INTO profiles (id, name, address, tax_id, tax_number,
      user_type, tax_regime, vat_status, eu_reporting)
    SELECT id, name, address, tax_id, tax_number,
      user_type, tax_regime, vat_status, eu_reporting
    FROM profile''',
    // Accounts from before the onboarding (version 1) get a user too.
    '''
    INSERT INTO profiles (user_type, tax_regime, vat_status)
    SELECT 'personal', 'flatRate', 'exempt'
    WHERE NOT EXISTS (SELECT * FROM profiles)
      AND EXISTS (SELECT * FROM accounts)''',
    'DROP TABLE profile',
    'ALTER TABLE accounts ADD COLUMN user_id INTEGER '
        'REFERENCES profiles(id) ON DELETE CASCADE',
    'ALTER TABLE categories ADD COLUMN user_id INTEGER '
        'REFERENCES profiles(id) ON DELETE CASCADE',
    'UPDATE accounts SET user_id = (SELECT MIN(id) FROM profiles)',
    'UPDATE categories '
        'SET user_id = (SELECT MIN(id) FROM profiles)',
    // No user yet: every new user gets the built-in categories.
    'DELETE FROM categories WHERE user_id IS NULL',
    'CREATE INDEX accounts_user_idx ON accounts (user_id)',
    'CREATE INDEX categories_user_idx ON categories (user_id)',
  ];

  // Version 5: the EU VAT number (közösségi adószám) for EU reporting.
  static const List<String> _v5 = [
    "ALTER TABLE profiles ADD COLUMN eu_vat_number TEXT NOT NULL "
        "DEFAULT ''",
  ];

  // Version 6: the sole proprietors' invoices, VAT period and flat-rate
  // taxation settings.
  static const List<String> _v6 = [
    "ALTER TABLE profiles ADD COLUMN vat_period TEXT NOT NULL "
        "DEFAULT 'quarterly'",
    'ALTER TABLE profiles ADD COLUMN cost_ratio INTEGER NOT NULL '
        'DEFAULT 45',
    'ALTER TABLE profiles ADD COLUMN main_occupation INTEGER '
        'NOT NULL DEFAULT 1',
    '''
    CREATE TABLE invoices (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL
        REFERENCES profiles(id) ON DELETE CASCADE,
      direction TEXT NOT NULL,
      number TEXT NOT NULL DEFAULT '',
      description TEXT NOT NULL DEFAULT '',
      partner_name TEXT NOT NULL DEFAULT '',
      partner_tax_number TEXT NOT NULL DEFAULT '',
      partner_location TEXT NOT NULL,
      payment_method TEXT NOT NULL,
      issue_date TEXT NOT NULL,
      fulfillment_date TEXT NOT NULL,
      due_date TEXT,
      currency TEXT NOT NULL,
      exchange_rate INTEGER NOT NULL CHECK (exchange_rate > 0),
      net_amount INTEGER NOT NULL,
      vat_code TEXT NOT NULL,
      vat_amount INTEGER NOT NULL DEFAULT 0,
      paid_date TEXT,
      paid_amount INTEGER NOT NULL DEFAULT 0
    )''',
    'CREATE INDEX invoices_user_idx ON invoices (user_id)',
  ];

  // Version 7: itemized taxation (vállalkozói SZJA): the tax treatment of
  // the categories, exchange rates of foreign currency entries, assets.
  static const List<String> _v7 = [
    "ALTER TABLE categories ADD COLUMN tax_treatment TEXT "
        "NOT NULL DEFAULT 'none'",
    'ALTER TABLE entries ADD COLUMN exchange_rate INTEGER',
    '''
    CREATE TABLE assets (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL
        REFERENCES profiles(id) ON DELETE CASCADE,
      name TEXT NOT NULL,
      purchase_date TEXT NOT NULL,
      invoice_number TEXT NOT NULL DEFAULT '',
      supplier TEXT NOT NULL DEFAULT '',
      amount INTEGER NOT NULL CHECK (amount > 0),
      rate INTEGER NOT NULL CHECK (rate > 0)
    )''',
    'CREATE INDEX assets_user_idx ON assets (user_id)',
  ];

  // Version 8: the categories' scope (personal or business: only the
  // current user's kind is shown) and icon; the business "taxes" category
  // for every user.
  static const List<String> _v8 = [
    "ALTER TABLE categories ADD COLUMN scope TEXT NOT NULL "
        "DEFAULT 'personal'",
    'ALTER TABLE categories ADD COLUMN icon TEXT',
    '''
    UPDATE categories SET scope = 'business'
    WHERE system_key IN ('businessIncome', 'businessExpense')
      OR tax_treatment != 'none'
    ''',
    '''
    UPDATE categories SET icon = CASE system_key
        WHEN 'salary' THEN 'work'
        WHEN 'otherIncome' THEN 'redeem'
        WHEN 'food' THEN 'shopping_cart'
        WHEN 'housing' THEN 'home'
        WHEN 'utilities' THEN 'bolt'
        WHEN 'transport' THEN 'directions_bus'
        WHEN 'health' THEN 'local_hospital'
        WHEN 'entertainment' THEN 'theaters'
        WHEN 'taxes' THEN 'account_balance'
        WHEN 'otherExpense' THEN 'more_horiz'
        WHEN 'businessIncome' THEN 'storefront'
        WHEN 'businessExpense' THEN 'business_center'
        WHEN 'businessTaxes' THEN 'account_balance'
        WHEN 'bizRevenue' THEN 'trending_up'
        WHEN 'bizNonTaxableIncome' THEN 'login'
        WHEN 'bizWithdrawal' THEN 'payments'
        WHEN 'bizSzocho' THEN 'health_and_safety'
        WHEN 'bizOther' THEN 'receipt_long'
        WHEN 'bizMaterial' THEN 'inventory'
        WHEN 'bizBank' THEN 'credit_card'
        WHEN 'bizAccounting' THEN 'calculate'
        WHEN 'bizIt' THEN 'computer'
        WHEN 'bizNonDeductible' THEN 'block'
        WHEN 'bizVat' THEN 'percent'
      END
    WHERE system_key IS NOT NULL''',
    '''
    INSERT INTO categories
      (user_id, name, type, color, system_key, tax_treatment, scope, icon)
    SELECT p.id, 'Taxes and contributions', 'expense', 4292352864,
      'businessTaxes', 'none', 'business', 'account_balance'
    FROM profiles p
    WHERE NOT EXISTS (
      SELECT * FROM categories c
      WHERE c.user_id = p.id AND c.system_key = 'businessTaxes')''',
  ];

  // Version 9: the payment of an invoice is booked as entries on an
  // account, in a category, at the payment's exchange rate.
  static const List<String> _v9 = [
    'ALTER TABLE invoices ADD COLUMN paid_account_id INTEGER '
        'REFERENCES accounts(id) ON DELETE SET NULL',
    'ALTER TABLE invoices ADD COLUMN paid_exchange_rate INTEGER',
    'ALTER TABLE invoices ADD COLUMN category_id INTEGER '
        'REFERENCES categories(id) ON DELETE SET NULL',
    'ALTER TABLE entries ADD COLUMN invoice_id INTEGER '
        'REFERENCES invoices(id) ON DELETE CASCADE',
    'CREATE INDEX entries_invoice_idx ON entries (invoice_id)',
  ];

  /// Version 10: every user's main currency and rate source; the exchange
  /// rates (shared by the users).
  static const List<String> _v10 = [
    "ALTER TABLE profiles ADD COLUMN main_currency TEXT NOT NULL "
        "DEFAULT 'HUF'",
    "ALTER TABLE profiles ADD COLUMN rate_source TEXT NOT NULL "
        "DEFAULT 'mnb'",
    '''
    CREATE TABLE exchange_rates (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      source TEXT NOT NULL,
      date TEXT NOT NULL,
      currency TEXT NOT NULL,
      base TEXT NOT NULL,
      rate REAL NOT NULL CHECK (rate > 0),
      UNIQUE (source, currency, base, date)
    )''',
  ];

  /// Version 11: the opening balance is an entry (`opening`), so it can be
  /// deleted like the others, and an account only without entries. Each
  /// account's old opening balance becomes one, on the day of its first
  /// entry (today if it has none); the column stays, at 0.
  static const List<String> _v11 = [
    'ALTER TABLE entries ADD COLUMN opening INTEGER NOT NULL '
        'DEFAULT 0',
    '''
    INSERT INTO entries (account_id, type, amount, date, opening)
    SELECT a.id,
           CASE WHEN a.initial_balance > 0 THEN 'income' ELSE 'expense' END,
           ABS(a.initial_balance),
           COALESCE(
             (SELECT MIN(e.date) FROM entries e
              WHERE e.account_id = a.id),
             date('now', 'localtime')),
           1
    FROM accounts a
    WHERE a.initial_balance != 0''',
    'UPDATE accounts SET initial_balance = 0',
  ];

  /// Version 12: an entry's rate in the user's main currency, as a double
  /// (a weak currency's rate needs more digits than the old HUF rate times
  /// 10000), and where it came from. The old `exchange_rate` (HUF, a sole
  /// proprietor's main currency) is copied; the column stays, unused.
  static const List<String> _v12 = [
    'ALTER TABLE entries ADD COLUMN rate REAL',
    'ALTER TABLE entries ADD COLUMN rate_source TEXT',
    'UPDATE entries SET rate = exchange_rate / 10000.0 '
        'WHERE exchange_rate IS NOT NULL',
  ];

  /// Version 13: transfers between a user's accounts; their two sides are
  /// entries, deleted with the transfer.
  static const List<String> _v13 = [
    '''
    CREATE TABLE transfers (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL
        REFERENCES profiles(id) ON DELETE CASCADE
    )''',
    'ALTER TABLE entries ADD COLUMN transfer_id INTEGER '
        'REFERENCES transfers(id) ON DELETE CASCADE',
    'CREATE INDEX entries_transfer_idx ON entries (transfer_id)',
  ];

  /// Version 14: an account's optional details (description, account
  /// number, SWIFT) and its closing day.
  static const List<String> _v14 = [
    "ALTER TABLE accounts ADD COLUMN description TEXT NOT NULL "
        "DEFAULT ''",
    "ALTER TABLE accounts ADD COLUMN bank_account TEXT NOT NULL "
        "DEFAULT ''",
    "ALTER TABLE accounts ADD COLUMN swift TEXT NOT NULL DEFAULT ''",
    'ALTER TABLE accounts ADD COLUMN closed_date TEXT',
  ];

  /// Version 15: the built-in categories (since then from
  /// assets/categories.json, see `BuiltInCategories`) each user has been
  /// given, so at every start they get the new ones of their sets once,
  /// and one they deleted doesn't come back. Every user has been given the
  /// ones they have, and those of their kind's set as it was then (and of
  /// the itemized set if they have one of it). The keys here are frozen.
  static const List<String> _v15 = [
    '''
    CREATE TABLE given_categories (
      user_id INTEGER NOT NULL
        REFERENCES profiles(id) ON DELETE CASCADE,
      key TEXT NOT NULL,
      PRIMARY KEY (user_id, key)
    )''',
    '''
    INSERT OR IGNORE INTO given_categories (user_id, key)
    SELECT DISTINCT user_id, system_key FROM categories
    WHERE user_id IS NOT NULL AND system_key IS NOT NULL''',
    '''
    INSERT OR IGNORE INTO given_categories (user_id, key)
    SELECT p.id, k.column1
    FROM profiles p,
      (VALUES ('salary'), ('otherIncome'), ('food'), ('housing'),
        ('utilities'), ('transport'), ('health'), ('entertainment'),
        ('taxes'), ('otherExpense')) k
    WHERE p.user_type != 'soleProprietor'
    ''',
    '''
    INSERT OR IGNORE INTO given_categories (user_id, key)
    SELECT p.id, k.column1
    FROM profiles p,
      (VALUES ('businessIncome'), ('businessExpense'), ('businessTaxes')) k
    WHERE p.user_type = 'soleProprietor'
    ''',
    '''
    INSERT OR IGNORE INTO given_categories (user_id, key)
    SELECT p.id, k.column1
    FROM profiles p,
      (VALUES ('bizRevenue'), ('bizNonTaxableIncome'), ('bizWithdrawal'),
        ('bizSzocho'), ('bizOther'), ('bizMaterial'), ('bizBank'),
        ('bizAccounting'), ('bizIt'), ('bizNonDeductible'), ('bizVat')) k
    WHERE EXISTS (
      SELECT * FROM categories c
      WHERE c.user_id = p.id AND c.system_key IN ('bizRevenue',
        'bizNonTaxableIncome', 'bizWithdrawal', 'bizSzocho', 'bizOther',
        'bizMaterial', 'bizBank', 'bizAccounting', 'bizIt',
        'bizNonDeductible', 'bizVat'))''',
  ];

  /// Version 16: an invoice can be paid in parts: its payments
  /// (`InvoicePayment`) instead of one paid date and amount. Each old
  /// payment becomes one, by the invoice's payment method; the old columns
  /// stay, emptied. A sole proprietor's choice of the MNB's or the ECB's
  /// rates is reported to NAV (not yet for anyone: their own bank's rate).
  static const List<String> _v16 = [
    'ALTER TABLE profiles ADD COLUMN rate_source_reported INTEGER '
        'NOT NULL DEFAULT 0',
    '''
    CREATE TABLE invoice_payments (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      invoice_id INTEGER NOT NULL
        REFERENCES invoices(id) ON DELETE CASCADE,
      date TEXT NOT NULL,
      amount INTEGER NOT NULL,
      method TEXT NOT NULL,
      note TEXT NOT NULL DEFAULT ''
    )''',
    'CREATE INDEX payments_invoice_idx ON invoice_payments '
        '(invoice_id)',
    '''
    INSERT INTO invoice_payments (invoice_id, date, amount, method)
    SELECT id, paid_date, paid_amount, payment_method FROM invoices
    WHERE paid_date IS NOT NULL AND paid_amount != 0''',
    'UPDATE invoices SET paid_date = NULL, paid_amount = 0',
  ];

  /// Version 17: the revenue record's sorszám of each payment of an
  /// outgoing invoice (stored, in date order, see `revenueOrder`). The
  /// payments there are numbered.
  static const List<String> _v17 = [
    'ALTER TABLE invoice_payments ADD COLUMN record_number INTEGER',
    // The order of `revenueOrder` then, frozen here.
    '''
    UPDATE invoice_payments SET record_number = (
      SELECT n FROM (
        SELECT p.id AS pid, ROW_NUMBER() OVER (
          PARTITION BY i.user_id, substr(p.date, 1, 4)
          ORDER BY p.date, i.fulfillment_date, i.number, p.id) AS n
        FROM invoice_payments p
        JOIN invoices i ON i.id = p.invoice_id
        WHERE i.direction = 'outgoing')
      WHERE pid = invoice_payments.id)''',
  ];

  /// Version 18: whether a sole proprietor's activity needs a
  /// secondary-level qualification (the minimum contribution base is then
  /// the garantált bérminimum, otherwise the minimálbér). Yes for everyone
  /// so far: the calculation used the garantált bérminimum.
  static const List<String> _v18 = [
    'ALTER TABLE profiles ADD COLUMN qualified_activity INTEGER '
        'NOT NULL DEFAULT 1',
  ];

  /// Version 19: a sole proprietor's situation month by month for the
  /// flat-rate tax (`TaxMonth`: occupation, allowances; a year's twelve
  /// saved together), and the start of the business (none so far).
  static const List<String> _v19 = [
    'ALTER TABLE profiles ADD COLUMN business_start TEXT',
    '''
    CREATE TABLE tax_months (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL
        REFERENCES profiles(id) ON DELETE CASCADE,
      year INTEGER NOT NULL,
      month INTEGER NOT NULL CHECK (month BETWEEN 1 AND 12),
      main_occupation INTEGER NOT NULL DEFAULT 1,
      children INTEGER NOT NULL DEFAULT 0 CHECK (children >= 0),
      under25 INTEGER NOT NULL DEFAULT 0,
      mother INTEGER NOT NULL DEFAULT 0,
      first_marriage INTEGER NOT NULL DEFAULT 0,
      severely_disabled INTEGER NOT NULL DEFAULT 0,
      reduced_capacity INTEGER NOT NULL DEFAULT 0,
      UNIQUE (user_id, year, month)
    )''',
  ];

  /// Version 20: a sole proprietor's local business tax: the
  /// municipality's rate (2%, the most, so far) and the way of its base
  /// (the banded one so far, as calculated before).
  static const List<String> _v20 = [
    'ALTER TABLE profiles ADD COLUMN local_tax_rate INTEGER '
        'NOT NULL DEFAULT 200',
    "ALTER TABLE profiles ADD COLUMN local_tax_method TEXT "
        "NOT NULL DEFAULT 'banded'",
  ];
}
