-- For a server made before the app's schema version 22: how much of an
-- incoming invoice's VAT may be deducted, in percent (null: all of it).
-- Run it in the SQL Editor, then deploy sync-config.yaml in PowerSync, and
-- only then update the app on the devices. Running it again does nothing.

alter table public.invoices add column if not exists
  vat_deductible integer check (vat_deductible between 0 and 100);
