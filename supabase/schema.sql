-- Database van L'ombrelle (al toegepast op het Supabase-project "lombrelle")
create table public.products (
  id text primary key, name text not null, color_hex text not null,
  price_cents int not null default 1500 check (price_cents >= 0),
  in_stock boolean not null default true, visible boolean not null default true, sort int not null default 0
);
create table public.site_settings (key text primary key, value text not null default '');
create table public.admins (user_id uuid primary key references auth.users(id) on delete cascade);
create sequence public.order_seq start 10001;
create table public.orders (
  id uuid primary key default gen_random_uuid(), order_number text unique not null,
  name text not null, email text not null, street text not null, postcode text not null, city text not null,
  country text not null check (country in ('Nederland','België')),
  total_cents int not null default 0,
  status text not null default 'nieuw' check (status in ('nieuw','verzonden')),
  created_at timestamptz not null default now()
);
create table public.order_items (
  id bigint generated always as identity primary key,
  order_id uuid not null references public.orders(id) on delete cascade,
  product_id text not null references public.products(id),
  quantity int not null check (quantity between 1 and 50), unit_price_cents int not null
);
create index on public.order_items (order_id);
create table public.messages (
  id uuid primary key default gen_random_uuid(),
  name text not null check (char_length(name) between 1 and 120),
  email text not null check (char_length(email) between 3 and 200),
  body text not null check (char_length(body) between 1 and 4000),
  is_read boolean not null default false, created_at timestamptz not null default now()
);
create or replace function public.is_admin() returns boolean language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.admins where user_id = (select auth.uid())) $$;
alter table public.products enable row level security; alter table public.site_settings enable row level security;
alter table public.admins enable row level security; alter table public.orders enable row level security;
alter table public.order_items enable row level security; alter table public.messages enable row level security;
create policy "iedereen leest producten" on public.products for select to anon, authenticated using (true);
create policy "admin beheert producten" on public.products for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "iedereen leest instellingen" on public.site_settings for select to anon, authenticated using (true);
create policy "admin beheert instellingen" on public.site_settings for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "admin ziet zichzelf" on public.admins for select to authenticated using (user_id = (select auth.uid()));
create policy "admin beheert bestellingen" on public.orders for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "admin beheert bestelregels" on public.order_items for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
create policy "bezoekers sturen berichten" on public.messages for insert to anon, authenticated with check (true);
create policy "admin beheert berichten" on public.messages for all to authenticated using ((select public.is_admin())) with check ((select public.is_admin()));
-- Bestellen gaat via deze functie: de prijzen komen uit de database, niet van de bezoeker.
create or replace function public.place_order(p_name text, p_email text, p_street text, p_postcode text, p_city text, p_country text, p_items jsonb)
returns text language plpgsql security definer set search_path = '' as $$
declare v_id uuid; v_num text; v_total int := 0; it jsonb; pr record; q int;
begin
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) = 0 then raise exception 'Je winkelwagen is leeg.'; end if;
  if coalesce(char_length(p_name),0) not between 1 and 120 or coalesce(char_length(p_email),0) not between 3 and 200
     or coalesce(char_length(p_street),0) not between 1 and 200 or coalesce(char_length(p_postcode),0) not between 1 and 20
     or coalesce(char_length(p_city),0) not between 1 and 120 then raise exception 'Controleer je gegevens.'; end if;
  v_num := 'LO-' || nextval('public.order_seq');
  insert into public.orders (order_number, name, email, street, postcode, city, country)
  values (v_num, p_name, p_email, p_street, p_postcode, p_city, p_country) returning id into v_id;
  for it in select * from jsonb_array_elements(p_items) loop
    q := (it->>'quantity')::int;
    select * into pr from public.products where id = it->>'product_id' and visible and in_stock;
    if not found then raise exception 'Deze kleur is niet beschikbaar.'; end if;
    insert into public.order_items (order_id, product_id, quantity, unit_price_cents) values (v_id, pr.id, q, pr.price_cents);
    v_total := v_total + q * pr.price_cents;
  end loop;
  update public.orders set total_cents = v_total where id = v_id;
  return v_num;
end $$;
revoke all on function public.place_order(text,text,text,text,text,text,jsonb) from public;
grant execute on function public.place_order(text,text,text,text,text,text,jsonb) to anon, authenticated;
insert into public.products (id, name, color_hex, sort) values
 ('creme','Crème','#efe6d8',1),('sable','Sable','#d9c4a1',2),('rose','Rose poudré','#e8c9c9',3),('beurre','Beurre','#f1dc94',4);
insert into public.site_settings (key, value) values
 ('hero_text','Jouw stijlvolle bescherming tegen de regen. Klein, praktisch en altijd elegant.'),('banner','');
revoke all on function public.is_admin() from public, anon;
grant execute on function public.is_admin() to authenticated;
