-- Fineva's server: the synced tables and the only way to write them.
-- Run it once, in the SQL Editor of a new Supabase project made for Fineva.
-- A project made before a change of it needs the files of upgrades/ since.
-- The columns are those of AppSchema (lib/data/datasource/app_schema.dart;
-- test/server_schema_test.dart checks it). See docs/szinkron_terv.md.

begin;

-- ---- Tables ----
-- An owner is the account signed in with; it can have several Fineva users
-- (profiles). The owner is part of every key, so a row can only refer to
-- the same owner's, and two owners can have the same fixed id
-- (manual_rates). Deleting a row that others still refer to is refused,
-- not cascaded: a device uploads what it deletes, the rest is another
-- device's.

create table public.profiles (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  name text not null,
  address text not null,
  tax_id text not null,
  tax_number text not null,
  user_type text not null,
  tax_regime text not null,
  vat_status text not null,
  eu_reporting integer not null,
  eu_vat_number text not null,
  vat_period text not null,
  cost_ratio integer not null,
  main_occupation integer not null,
  qualified_activity integer not null,
  main_currency text not null,
  rate_source text not null,
  rate_source_reported integer not null,
  business_start text,
  local_tax_rate integer not null,
  local_tax_method text not null,
  primary key (owner_id, id)
);

create table public.accounts (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  name text not null,
  type text not null,
  currency text not null,
  description text not null,
  bank_account text not null,
  swift text not null,
  closed_date text,
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index accounts_user_id_idx on public.accounts (owner_id, user_id);

create table public.categories (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  name text not null,
  type text not null,
  color bigint not null,
  system_key text,
  tax_treatment text not null,
  scope text not null,
  icon text,
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index categories_user_id_idx on public.categories (owner_id, user_id);

create table public.given_categories (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  key text not null,
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index given_categories_user_id_idx on public.given_categories (owner_id, user_id);

create table public.transfers (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index transfers_user_id_idx on public.transfers (owner_id, user_id);

create table public.invoices (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  direction text not null,
  number text not null,
  description text not null,
  partner_name text not null,
  partner_tax_number text not null,
  partner_location text not null,
  payment_method text not null,
  issue_date text not null,
  fulfillment_date text not null,
  due_date text,
  currency text not null,
  exchange_rate bigint not null check (exchange_rate > 0),
  net_amount bigint not null,
  vat_code text not null,
  vat_amount bigint not null,
  paid_account_id uuid,
  paid_exchange_rate bigint,
  category_id uuid,
  vat_deductible integer check (vat_deductible between 0 and 100),
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred,
  foreign key (owner_id, paid_account_id) references public.accounts (owner_id, id)
    deferrable initially deferred,
  foreign key (owner_id, category_id) references public.categories (owner_id, id) on delete set null (category_id)
    deferrable initially deferred
);
create index invoices_user_id_idx on public.invoices (owner_id, user_id);
create index invoices_paid_account_id_idx on public.invoices (owner_id, paid_account_id);
create index invoices_category_id_idx on public.invoices (owner_id, category_id);

create table public.invoice_payments (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  invoice_id uuid not null,
  date text not null,
  amount bigint not null,
  method text not null,
  note text not null,
  primary key (owner_id, id),
  foreign key (owner_id, invoice_id) references public.invoices (owner_id, id)
    deferrable initially deferred
);
create index invoice_payments_invoice_id_idx on public.invoice_payments (owner_id, invoice_id);

create table public.entries (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  account_id uuid not null,
  category_id uuid,
  type text not null,
  amount bigint not null check (amount > 0),
  date text not null,
  note text not null,
  rate double precision,
  rate_source text,
  opening integer not null,
  invoice_id uuid,
  payment_id uuid,
  transfer_id uuid,
  primary key (owner_id, id),
  foreign key (owner_id, account_id) references public.accounts (owner_id, id)
    deferrable initially deferred,
  foreign key (owner_id, category_id) references public.categories (owner_id, id) on delete set null (category_id)
    deferrable initially deferred,
  foreign key (owner_id, invoice_id) references public.invoices (owner_id, id)
    deferrable initially deferred,
  foreign key (owner_id, payment_id) references public.invoice_payments (owner_id, id)
    deferrable initially deferred,
  foreign key (owner_id, transfer_id) references public.transfers (owner_id, id)
    deferrable initially deferred
);
create index entries_account_id_idx on public.entries (owner_id, account_id);
create index entries_category_id_idx on public.entries (owner_id, category_id);
create index entries_invoice_id_idx on public.entries (owner_id, invoice_id);
create index entries_payment_id_idx on public.entries (owner_id, payment_id);
create index entries_transfer_id_idx on public.entries (owner_id, transfer_id);

create table public.assets (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  name text not null,
  purchase_date text not null,
  invoice_number text not null,
  supplier text not null,
  amount bigint not null check (amount > 0),
  rate integer not null check (rate > 0),
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index assets_user_id_idx on public.assets (owner_id, user_id);

create table public.tax_months (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  user_id uuid not null,
  year integer not null,
  month integer not null check (month between 1 and 12),
  main_occupation integer not null,
  children integer not null check (children >= 0),
  under25 integer not null,
  mother integer not null,
  first_marriage integer not null,
  severely_disabled integer not null,
  reduced_capacity integer not null,
  primary key (owner_id, id),
  foreign key (owner_id, user_id) references public.profiles (owner_id, id)
    deferrable initially deferred
);
create index tax_months_user_id_idx on public.tax_months (owner_id, user_id);

create table public.manual_rates (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  date text not null,
  currency text not null,
  base text not null,
  rate double precision not null check (rate > 0),
  primary key (owner_id, id)
);

-- The changes that weren't applied, for the user to decide.
create table public.sync_conflicts (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  created_at bigint not null,
  -- conflict: another device changed the same; refused: not valid
  kind text not null check (kind in ('conflict', 'refused')),
  detail text not null,
  changes jsonb not null,
  server_rows jsonb not null,
  primary key (owner_id, id)
);

create schema fineva_private;

-- The uploads done: one sent again (its answer was lost) isn't done twice.
create table fineva_private.uploads (
  owner_id uuid not null references auth.users (id) on delete cascade,
  id uuid not null,
  answer jsonb not null,
  created_at timestamptz not null default now(),
  primary key (owner_id, id)
);

-- ---- Rights ----
-- Nobody reads or writes the tables directly: PowerSync reads them, and
-- the functions below write them.

do $$
declare t text;
begin
  foreach t in array array['profiles', 'accounts', 'categories', 'given_categories', 'transfers', 'invoices', 'invoice_payments', 'entries', 'assets', 'tax_months', 'manual_rates', 'sync_conflicts'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from public, anon, authenticated', t);
  end loop;
end $$;
revoke all on schema fineva_private from public;

-- ---- Applying changes ----

-- Whether [p_owner] may sync. Everyone signed in for now (the test); the
-- subscription will be checked here.
create function fineva_private.may_sync(p_owner uuid) returns boolean
language sql stable set search_path = '' as $$
  select p_owner is not null
$$;

-- A row of [p_table] made from its columns in [p_row], back as json: the
-- same values are written the same way.
create function fineva_private.normal(p_table text, p_row jsonb) returns jsonb
language plpgsql stable set search_path = '' as $$
declare result jsonb;
begin
  execute format(
    'select to_jsonb(jsonb_populate_record(null::public.%I, $1)) - ''owner_id''',
    p_table
  ) into result using p_row;
  return result;
end $$;

create function fineva_private.current_row(p_owner uuid, p_table text, p_id uuid)
returns jsonb
language plpgsql stable set search_path = '' as $$
declare result jsonb;
begin
  execute format(
    'select to_jsonb(t) - ''owner_id'' from public.%I t where owner_id = $1 and id = $2',
    p_table
  ) into result using p_owner, p_id;
  return result;
end $$;

-- Applies [p_changes], a transaction of a device: a list of
--   {op: PUT | PATCH | DELETE, table, id, data, old}
-- (old: the whole row before the change). Raises FV001 if a row isn't what
-- the device saw, unless [p_force].
create function fineva_private.apply_changes(
  p_owner uuid, p_changes jsonb, p_force boolean
) returns void
language plpgsql set search_path = '' as $$
declare
  tables constant text[] := array['profiles', 'accounts', 'categories', 'given_categories', 'transfers', 'invoices', 'invoice_payments', 'entries', 'assets', 'tax_months', 'manual_rates'];
  -- Changed column by column: the last upload of a column stays.
  by_column constant text[] := array['profiles', 'accounts', 'categories', 'given_categories'];
  c jsonb;
  t text;
  row_id uuid;
  data jsonb;
  cur jsonb;
  old jsonb;
  new jsonb;
  cols text;
  extra text;
begin
  for c in select value from jsonb_array_elements(p_changes) loop
    t := c->>'table';
    if t is null or not t = any (tables) then
      raise exception 'Unknown table %', t using errcode = 'FV002';
    end if;
    row_id := (c->>'id')::uuid;
    data := coalesce(nullif(c->'data', 'null'), '{}') - 'id' - 'owner_id';
    -- A column this server doesn't know would be lost without a word.
    select min(k) into extra from jsonb_object_keys(data) k
      where not fineva_private.normal(t, '{}') ? k;
    if extra is not null then
      raise exception 'Unknown column %.%', t, extra using errcode = 'FV002';
    end if;
    cur := fineva_private.current_row(p_owner, t, row_id);
    old := case when jsonb_typeof(c->'old') = 'object' then
      fineva_private.normal(t, (c->'old') || jsonb_build_object('id', row_id)) end;
    new := null;

    case c->>'op'
      when 'PUT' then
        new := fineva_private.normal(t, data || jsonb_build_object('id', row_id));
        if cur is not null then
          if cur - 'created_at' = new - 'created_at' then
            continue;
          elsif t = any (by_column) then
            -- A built-in category given by two devices: the first stays, it
            -- may have been renamed since.
            if not p_force then continue; end if;
          elsif t <> 'manual_rates' and not p_force then
            raise exception '% % exists', t, row_id using errcode = 'FV001';
          end if;
          new := new || jsonb_build_object('created_at', cur->'created_at');
        end if;
      when 'PATCH' then
        if cur is null then
          if not p_force or old is null then
            raise exception '% % is deleted', t, row_id using errcode = 'FV001';
          end if;
          new := fineva_private.normal(t, old || data);
        else
          new := fineva_private.normal(t, cur || data);
          continue when new = cur;
          if not p_force and not t = any (by_column) and t <> 'manual_rates'
              and old is distinct from cur then
            raise exception '% % is changed', t, row_id using errcode = 'FV001';
          end if;
        end if;
      when 'DELETE' then
        continue when cur is null;
        if not p_force and not t = any (by_column) and t <> 'manual_rates'
            and old is distinct from cur then
          raise exception '% % is changed', t, row_id using errcode = 'FV001';
        end if;
        execute format('delete from public.%I where owner_id = $1 and id = $2', t)
          using p_owner, row_id;
        continue;
      else
        raise exception 'Unknown operation %', c->>'op' using errcode = 'FV002';
    end case;

    new := new || jsonb_build_object('owner_id', p_owner);
    if cur is null then
      execute format(
        'insert into public.%1$I select * from jsonb_populate_record(null::public.%1$I, $1)', t
      ) using new;
    else
      select string_agg(quote_ident(k), ', ') into cols
        from jsonb_object_keys(new) k where k not in ('owner_id', 'id');
      execute format(
        'update public.%1$I set (%2$s) = (select %2$s from '
        'jsonb_populate_record(null::public.%1$I, $1)) where owner_id = $2 and id = $3',
        t, cols
      ) using new, p_owner, row_id;
    end if;
  end loop;
  -- The references are checked here, not at the end of the transaction.
  set constraints all immediate;
  set constraints all deferred;
end $$;

-- What the server has of the rows of [p_changes]; row is null without one.
create function fineva_private.rows_of(p_owner uuid, p_changes jsonb)
returns jsonb
language sql stable set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'table', x.t, 'id', x.id,
    'row', fineva_private.current_row(p_owner, x.t, x.id::uuid)
  )), '[]') from (
    select distinct c->>'table' as t, c->>'id' as id
    from jsonb_array_elements(p_changes) c
  ) x where x.t = any (array['profiles', 'accounts', 'categories', 'given_categories', 'transfers', 'invoices', 'invoice_payments', 'entries', 'assets', 'tax_months', 'manual_rates'])
$$;

-- ---- What the app calls ----

-- Uploads a transaction of a device ([p_id]: its own id, the same if sent
-- again): all of it or nothing. Answers
--   {status: applied} or
--   {status: conflict | refused, rows: [{table, id, row}]}
-- with the server's rows; the changes are then kept in sync_conflicts.
create function public.upload_changes(p_id uuid, p_changes jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := auth.uid();
  answer jsonb;
  failed text;
  message text;
begin
  if not fineva_private.may_sync(me) then
    raise exception 'No sync for this account' using errcode = '42501';
  end if;
  -- The devices of an account one after the other.
  perform pg_advisory_xact_lock(hashtextextended(me::text, 0));
  select u.answer into answer from fineva_private.uploads u
    where u.owner_id = me and u.id = p_id;
  if found then return answer; end if;

  begin
    perform fineva_private.apply_changes(me, p_changes, false);
    answer := '{"status": "applied"}';
  exception
    when sqlstate 'FV001' or foreign_key_violation then
      failed := 'conflict';
      message := sqlerrm;
    when sqlstate 'FV002' or integrity_constraint_violation or data_exception then
      failed := 'refused';
      message := sqlerrm;
  end;
  if failed is not null then
    set constraints all deferred;
    answer := jsonb_build_object(
      'status', failed, 'rows', fineva_private.rows_of(me, p_changes));
    insert into public.sync_conflicts
      (owner_id, id, created_at, kind, detail, changes, server_rows)
    values (me, p_id, (extract(epoch from clock_timestamp()) * 1000000)::bigint,
      failed, message, p_changes, answer->'rows');
  end if;
  insert into fineva_private.uploads (owner_id, id, answer) values (me, p_id, answer);
  delete from fineva_private.uploads
    where owner_id = me and created_at < now() - interval '90 days';
  return answer;
end $$;

-- The user's decision about a conflict: [p_mine] applies the changes that
-- weren't, over the server's; otherwise they are dropped. Answers
-- {status: applied | dropped}, or refused (the conflict stays) if they
-- can't be applied, e.g. what they refer to is deleted.
create function public.resolve_conflict(p_id uuid, p_mine boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  me constant uuid := auth.uid();
  saved jsonb;
begin
  if not fineva_private.may_sync(me) then
    raise exception 'No sync for this account' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(me::text, 0));
  select changes into saved from public.sync_conflicts
    where owner_id = me and id = p_id;
  -- Decided on another device already.
  if not found then return '{"status": "dropped"}'; end if;
  if p_mine then
    begin
      perform fineva_private.apply_changes(me, saved, true);
    exception when sqlstate 'FV001' or sqlstate 'FV002'
        or integrity_constraint_violation or data_exception then
      return jsonb_build_object('status', 'refused', 'detail', sqlerrm);
    end;
  end if;
  delete from public.sync_conflicts where owner_id = me and id = p_id;
  return jsonb_build_object('status', case when p_mine then 'applied' else 'dropped' end);
end $$;

revoke all on all functions in schema fineva_private from public, anon, authenticated;
revoke all on function public.upload_changes(uuid, jsonb) from public, anon;
revoke all on function public.resolve_conflict(uuid, boolean) from public, anon;
grant execute on function public.upload_changes(uuid, jsonb) to authenticated;
grant execute on function public.resolve_conflict(uuid, boolean) to authenticated;

-- PowerSync follows the changes of these tables.
create publication powersync for table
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
  public.sync_conflicts;

commit;
