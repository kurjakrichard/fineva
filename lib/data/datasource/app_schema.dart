import 'package:powersync/powersync.dart'
    show
        Column,
        RawTable,
        RawTableSchema,
        Schema,
        Table,
        TableOptions,
        TrackPreviousValuesOptions;

/// The tables of the app's database, made for syncing
/// (docs/szinkron_terv.md): the ids are UUIDs (see `RowIds`), every synced
/// table has the time its rows were made, and the foreign keys are checked
/// at the end of a transaction (downloaded rows come in any order).
///
/// Versions 1 to 20 were the ones before, see `LegacySchema`.
abstract final class AppSchema {
  /// Raising it needs a step in [upgrades].
  static const int version = 22;

  static const String profiles = 'profiles';
  static const String accounts = 'accounts';
  static const String categories = 'categories';
  static const String givenCategories = 'given_categories';
  static const String transfers = 'transfers';
  static const String invoices = 'invoices';
  static const String invoicePayments = 'invoice_payments';
  static const String entries = 'entries';
  static const String assets = 'assets';
  static const String taxMonths = 'tax_months';
  static const String manualRates = 'manual_rates';
  static const String exchangeRates = 'exchange_rates';

  /// The columns (beside `id`) of every table that syncs, parents first:
  /// the server gets the rows in this order.
  ///
  /// `created_at`: when the row was made, in microseconds since 1970; rows
  /// are listed by it, then by `id`. A row converted from the old database
  /// has its old id here, so it is before every new one, in the old order.
  static const Map<String, List<String>> synced = {
    profiles: [
      'created_at', 'name', 'address', 'tax_id', 'tax_number', //
      'user_type', 'tax_regime', 'vat_status', 'eu_reporting',
      'eu_vat_number', 'vat_period', 'cost_ratio', 'main_occupation',
      'qualified_activity', 'main_currency', 'rate_source',
      'rate_source_reported', 'business_start', 'local_tax_rate',
      'local_tax_method',
    ],
    accounts: [
      'created_at', 'user_id', 'name', 'type', 'currency', //
      'description', 'bank_account', 'swift', 'closed_date',
    ],
    categories: [
      'created_at', 'user_id', 'name', 'type', 'color', //
      'system_key', 'tax_treatment', 'scope', 'icon',
    ],
    givenCategories: ['created_at', 'user_id', 'key'],
    transfers: ['created_at', 'user_id'],
    invoices: [
      'created_at', 'user_id', 'direction', 'number', 'description', //
      'partner_name', 'partner_tax_number', 'partner_location',
      'payment_method', 'issue_date', 'fulfillment_date', 'due_date',
      'currency', 'exchange_rate', 'net_amount', 'vat_code', 'vat_amount',
      'paid_account_id', 'paid_exchange_rate', 'category_id',
      'vat_deductible',
    ],
    // Without `record_number`: each device counts it.
    invoicePayments: [
      'created_at', 'invoice_id', 'date', 'amount', 'method', 'note', //
    ],
    entries: [
      'created_at', 'account_id', 'category_id', 'type', 'amount', //
      'date', 'note', 'rate', 'rate_source', 'opening', 'invoice_id',
      'payment_id', 'transfer_id',
    ],
    assets: [
      'created_at', 'user_id', 'name', 'purchase_date', //
      'invoice_number', 'supplier', 'amount', 'rate',
    ],
    taxMonths: [
      'created_at', 'user_id', 'year', 'month', 'main_occupation', //
      'children', 'under25', 'mother', 'first_marriage',
      'severely_disabled', 'reduced_capacity',
    ],
    manualRates: ['created_at', 'date', 'currency', 'base', 'rate'],
  };

  /// The tables the server merges column by column (supabase/schema.sql);
  /// a row of the others is one version or the other.
  static const Set<String> mergedByColumn = {
    profiles,
    accounts,
    categories,
    givenCategories,
  };

  /// Every table with all its columns, for copying a database.
  static Map<String, List<String>> get allColumns => {
    for (final MapEntry(:key, :value) in synced.entries)
      key: ['id', ...value, if (key == invoicePayments) 'record_number'],
    exchangeRates: const ['source', 'date', 'currency', 'base', 'rate'],
  };

  /// [synced] for PowerSync. An update that changes no synced column isn't
  /// uploaded; a change or a deletion has the whole row before it, so the
  /// server sees if another device changed it (supabase/schema.sql).
  static final List<RawTable> rawTables = [
    for (final MapEntry(:key, :value) in synced.entries)
      RawTable.inferred(
        name: key,
        schema: RawTableSchema(
          syncedColumns: value,
          options: TableOptions(
            ignoreEmptyUpdates: true,
            trackPreviousValues: TrackPreviousValuesOptions(
              columnFilter: value,
            ),
          ),
        ),
      ),
  ];

  /// The changes the server didn't apply, for the user to decide. Only
  /// downloaded, never written here: PowerSync keeps it, it isn't in
  /// [create] and in the backups.
  static const String syncConflicts = 'sync_conflicts';

  /// What PowerSync is opened with.
  static final Schema powerSync = Schema(const [
    Table(syncConflicts, [
      Column.integer('created_at'),
      Column.text('kind'),
      Column.text('detail'),
      Column.text('changes'),
      Column.text('server_rows'),
    ]),
  ], rawTables: rawTables);

  static String _ref(String table, String onDelete) =>
      'REFERENCES $table(id) ON DELETE $onDelete '
      'DEFERRABLE INITIALLY DEFERRED';

  static final String _user = 'TEXT NOT NULL ${_ref(profiles, 'CASCADE')}';

  static const String _head = '''
      id TEXT PRIMARY KEY NOT NULL,
      created_at INTEGER NOT NULL''';

  /// Makes [version]'s tables.
  static final List<String> create = [
    '''
    CREATE TABLE $profiles (
      $_head,
      name TEXT NOT NULL,
      address TEXT NOT NULL,
      tax_id TEXT NOT NULL,
      tax_number TEXT NOT NULL,
      user_type TEXT NOT NULL,
      tax_regime TEXT NOT NULL,
      vat_status TEXT NOT NULL,
      eu_reporting INTEGER NOT NULL,
      eu_vat_number TEXT NOT NULL,
      vat_period TEXT NOT NULL,
      cost_ratio INTEGER NOT NULL,
      main_occupation INTEGER NOT NULL,
      qualified_activity INTEGER NOT NULL,
      main_currency TEXT NOT NULL,
      rate_source TEXT NOT NULL,
      rate_source_reported INTEGER NOT NULL,
      business_start TEXT,
      local_tax_rate INTEGER NOT NULL,
      local_tax_method TEXT NOT NULL
    )''',
    '''
    CREATE TABLE $accounts (
      $_head,
      user_id $_user,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      currency TEXT NOT NULL,
      description TEXT NOT NULL,
      bank_account TEXT NOT NULL,
      swift TEXT NOT NULL,
      closed_date TEXT
    )''',
    'CREATE INDEX accounts_user_idx ON $accounts (user_id)',
    '''
    CREATE TABLE $categories (
      $_head,
      user_id $_user,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      color INTEGER NOT NULL,
      system_key TEXT,
      tax_treatment TEXT NOT NULL,
      scope TEXT NOT NULL,
      icon TEXT
    )''',
    'CREATE INDEX categories_user_idx ON $categories (user_id)',
    '''
    CREATE TABLE $givenCategories (
      $_head,
      user_id $_user,
      key TEXT NOT NULL
    )''',
    'CREATE INDEX given_categories_user_idx ON $givenCategories (user_id)',
    '''
    CREATE TABLE $transfers (
      $_head,
      user_id $_user
    )''',
    'CREATE INDEX transfers_user_idx ON $transfers (user_id)',
    '''
    CREATE TABLE $invoices (
      $_head,
      user_id $_user,
      direction TEXT NOT NULL,
      number TEXT NOT NULL,
      description TEXT NOT NULL,
      partner_name TEXT NOT NULL,
      partner_tax_number TEXT NOT NULL,
      partner_location TEXT NOT NULL,
      payment_method TEXT NOT NULL,
      issue_date TEXT NOT NULL,
      fulfillment_date TEXT NOT NULL,
      due_date TEXT,
      currency TEXT NOT NULL,
      exchange_rate INTEGER NOT NULL CHECK (exchange_rate > 0),
      net_amount INTEGER NOT NULL,
      vat_code TEXT NOT NULL,
      vat_amount INTEGER NOT NULL,
      paid_account_id TEXT ${_ref(accounts, 'SET NULL')},
      paid_exchange_rate INTEGER,
      category_id TEXT ${_ref(categories, 'SET NULL')},
      vat_deductible INTEGER
    )''',
    'CREATE INDEX invoices_user_idx ON $invoices (user_id)',
    '''
    CREATE TABLE $invoicePayments (
      $_head,
      invoice_id TEXT NOT NULL ${_ref(invoices, 'CASCADE')},
      date TEXT NOT NULL,
      amount INTEGER NOT NULL,
      method TEXT NOT NULL,
      note TEXT NOT NULL,
      record_number INTEGER
    )''',
    'CREATE INDEX payments_invoice_idx ON $invoicePayments (invoice_id)',
    '''
    CREATE TABLE $entries (
      $_head,
      account_id TEXT NOT NULL ${_ref(accounts, 'CASCADE')},
      category_id TEXT ${_ref(categories, 'SET NULL')},
      type TEXT NOT NULL,
      amount INTEGER NOT NULL CHECK (amount > 0),
      date TEXT NOT NULL,
      note TEXT NOT NULL,
      rate REAL,
      rate_source TEXT,
      opening INTEGER NOT NULL,
      invoice_id TEXT ${_ref(invoices, 'CASCADE')},
      payment_id TEXT ${_ref(invoicePayments, 'CASCADE')},
      transfer_id TEXT ${_ref(transfers, 'CASCADE')}
    )''',
    'CREATE INDEX entries_date_idx ON $entries (date)',
    'CREATE INDEX entries_account_idx ON $entries (account_id)',
    'CREATE INDEX entries_category_idx ON $entries (category_id)',
    'CREATE INDEX entries_invoice_idx ON $entries (invoice_id)',
    'CREATE INDEX entries_payment_idx ON $entries (payment_id)',
    'CREATE INDEX entries_transfer_idx ON $entries (transfer_id)',
    '''
    CREATE TABLE $assets (
      $_head,
      user_id $_user,
      name TEXT NOT NULL,
      purchase_date TEXT NOT NULL,
      invoice_number TEXT NOT NULL,
      supplier TEXT NOT NULL,
      amount INTEGER NOT NULL CHECK (amount > 0),
      rate INTEGER NOT NULL CHECK (rate > 0)
    )''',
    'CREATE INDEX assets_user_idx ON $assets (user_id)',
    '''
    CREATE TABLE $taxMonths (
      $_head,
      user_id $_user,
      year INTEGER NOT NULL,
      month INTEGER NOT NULL CHECK (month BETWEEN 1 AND 12),
      main_occupation INTEGER NOT NULL,
      children INTEGER NOT NULL CHECK (children >= 0),
      under25 INTEGER NOT NULL,
      mother INTEGER NOT NULL,
      first_marriage INTEGER NOT NULL,
      severely_disabled INTEGER NOT NULL,
      reduced_capacity INTEGER NOT NULL
    )''',
    'CREATE INDEX tax_months_user_idx ON $taxMonths (user_id)',
    // The rates typed in, shared by the users.
    '''
    CREATE TABLE $manualRates (
      $_head,
      date TEXT NOT NULL,
      currency TEXT NOT NULL,
      base TEXT NOT NULL,
      rate REAL NOT NULL CHECK (rate > 0)
    )''',
    // The downloaded ones: every device downloads them, they don't sync.
    '''
    CREATE TABLE $exchangeRates (
      source TEXT NOT NULL,
      date TEXT NOT NULL,
      currency TEXT NOT NULL,
      base TEXT NOT NULL,
      rate REAL NOT NULL CHECK (rate > 0),
      PRIMARY KEY (source, currency, base, date)
    ) WITHOUT ROWID''',
  ];

  /// The steps from a version to the next, by the version they start from:
  /// `21: [...]` brings version 21 to 22. After a step the triggers of the
  /// synced tables are made again (`SyncQueue`), if there are any. The
  /// server has to be changed before (supabase/upgrades).
  ///
  /// A new synced column is nullable, null meaning what there was before
  /// it: the rows an app without it uploads don't differ then from the
  /// server's. Such an app may have downloaded values it had no column for:
  /// they are taken from what PowerSync keeps of the downloads.
  static const Map<int, List<String>> upgrades = {
    21: [
      'ALTER TABLE $invoices ADD COLUMN vat_deductible INTEGER',
      '''
      UPDATE $invoices SET vat_deductible = (
        SELECT json_extract(data, '\$.vat_deductible') FROM ps_oplog
        WHERE row_type = '$invoices' AND row_id = $invoices.id
      ) WHERE EXISTS (
        SELECT 1 FROM ps_oplog
        WHERE row_type = '$invoices' AND row_id = $invoices.id
      )''',
    ],
  };
}
