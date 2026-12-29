-- The database user of PowerSync. Run it once in the Supabase SQL Editor,
-- after schema.sql (which made the "powersync" publication).
-- Replace the password in the editor only, never save it in this file.

create role powersync_role with replication bypassrls login
  password 'REPLACE_WITH_A_LONG_RANDOM_PASSWORD';

grant select on
  public.profiles,
  public.accounts,
  public.categories,
  public.given_categories,
  public.transfers,
  public.invoices,
  public.invoice_payments,
  public.entries,
  public.assets,
  public.tax_months,
  public.manual_rates,
  public.sync_conflicts
  to powersync_role;
