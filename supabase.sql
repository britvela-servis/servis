-- Britvela servis – baza (Supabase → SQL Editor → New query → zalijepiti sve → Run)

-- Osoblje koje smije raditi s nalozima (e-mail mora biti isti kao korisnik u Authentication → Users)
create table if not exists osoblje (
  email text primary key
);
alter table osoblje enable row level security;
-- (namjerno bez politika: popis se uređuje samo iz Supabase sučelja)

create or replace function je_osoblje() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from osoblje where lower(email) = lower(auth.jwt() ->> 'email'));
$$;

-- Nalozi
create table if not exists nalozi (
  id uuid primary key default gen_random_uuid(),
  godina int not null,
  seq int not null,
  broj text not null unique,
  kod text not null,
  status text not null default 'zaprimljeno',
  d jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (godina, seq)
);

-- Broj naloga (GGGG-0001) i šifra za kupca dodjeljuju se automatski
create or replace function nalozi_novi() returns trigger
language plpgsql as $$
declare
  abc text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  k text := '';
  i int;
begin
  if new.godina is null then new.godina := extract(year from now())::int; end if;
  perform pg_advisory_xact_lock(new.godina);
  select coalesce(max(seq), 0) + 1 into new.seq from nalozi where godina = new.godina;
  new.broj := new.godina || '-' || lpad(new.seq::text, 4, '0');
  for i in 1..6 loop
    k := k || substr(abc, 1 + floor(random() * length(abc))::int, 1);
  end loop;
  new.kod := k;
  return new;
end $$;

drop trigger if exists t_nalozi_novi on nalozi;
create trigger t_nalozi_novi before insert on nalozi
  for each row execute function nalozi_novi();

create or replace function nalozi_izmjena() returns trigger
language plpgsql as $$
begin
  new.updated_at := now();
  new.broj := old.broj; new.kod := old.kod; new.seq := old.seq; new.godina := old.godina;
  return new;
end $$;

drop trigger if exists t_nalozi_izmjena on nalozi;
create trigger t_nalozi_izmjena before update on nalozi
  for each row execute function nalozi_izmjena();

alter table nalozi enable row level security;
drop policy if exists osoblje_sve on nalozi;
create policy osoblje_sve on nalozi for all to authenticated
  using (je_osoblje()) with check (je_osoblje());

-- Postavke (jedan redak)
create table if not exists postavke (
  id int primary key default 1 check (id = 1),
  d jsonb not null default '{}'::jsonb
);
alter table postavke enable row level security;
drop policy if exists osoblje_sve on postavke;
create policy osoblje_sve on postavke for all to authenticated
  using (je_osoblje()) with check (je_osoblje());

-- Javna provjera statusa za kupce: vraća samo osnovne podatke, i to samo uz točan broj + šifru
create or replace function status_naloga(p_broj text, p_kod text) returns json
language sql stable security definer set search_path = public as $$
  select json_build_object(
    'broj', n.broj,
    'status', n.status,
    'vrsta', n.d ->> 'vrsta',
    'marka', n.d ->> 'marka',
    'model', n.d ->> 'model',
    'zaprimljeno', n.d ->> 'zaprimljeno',
    'obavijesten', n.d ->> 'obavijesten',
    'preuzeto', n.d ->> 'preuzeto',
    'nalaz', n.d ->> 'nalaz',
    'garancija', coalesce((n.d ->> 'garancija')::boolean, false),
    'za_platiti', n.d -> 'za_platiti',
    'rok', p.d -> 'rok',
    'lezarina', p.d -> 'lezarina',
    'azurirano', n.updated_at
  )
  from nalozi n left join postavke p on p.id = 1
  where n.broj = upper(trim(p_broj))
    and n.kod = upper(regexp_replace(coalesce(p_kod, ''), '[^A-Za-z0-9]', '', 'g'))
  limit 1;
$$;

revoke all on function status_naloga(text, text) from public;
grant execute on function status_naloga(text, text) to anon, authenticated;
revoke all on function je_osoblje() from public;
grant execute on function je_osoblje() to authenticated;

-- Pristup tablicama samo za prijavljeno osoblje (RLS gore dodatno provjerava popis osoblja)
revoke all on nalozi, postavke, osoblje from anon;
grant select, insert, update, delete on nalozi, postavke to authenticated;

-- Promjene uživo između računala u radnji
do $$ begin
  alter publication supabase_realtime add table nalozi;
exception when others then null; end $$;
