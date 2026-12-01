-- Apply once to an existing installation created from the earlier schema.sql.
-- Transaction functions run as their owner and validate auth.uid() plus ownership for each referenced record.
revoke create on schema public from public, anon, authenticated;
grant usage on schema public to authenticated;
do $$ declare t text; begin foreach t in array array['items','customers','suppliers','accounts','expenses','sales','customer_payments','supplier_payments'] loop
 execute format('alter table public.%I enable row level security',t);
 execute format('drop policy if exists owner_all on public.%I',t);
 execute format('drop policy if exists owner_read on public.%I',t);
 execute format('create policy owner_read on public.%I for select to authenticated using(user_id=auth.uid())',t);
end loop; end $$;
alter function public.record_sale(uuid,numeric,numeric,uuid,text,text,numeric,uuid,date) security definer;
alter function public.record_sale(uuid,numeric,numeric,uuid,text,text,numeric,uuid,date) set search_path=public,pg_temp;
alter function public.record_customer_payment(uuid,numeric,uuid,date) security definer;
alter function public.record_customer_payment(uuid,numeric,uuid,date) set search_path=public,pg_temp;
alter function public.record_supplier_payment(uuid,numeric,uuid,date) security definer;
alter function public.record_supplier_payment(uuid,numeric,uuid,date) set search_path=public,pg_temp;
alter function public.record_expense(text,text,numeric,date,text,uuid) security definer;
alter function public.record_expense(text,text,numeric,date,text,uuid) set search_path=public,pg_temp;
-- Restrict all authenticated clients to SELECT. Writes must use the audited RPCs below.
do $$ declare t text; begin foreach t in array array['items','customers','suppliers','accounts','expenses','sales','customer_payments','supplier_payments'] loop
 execute format('revoke all on public.%I from public, anon, authenticated',t);
 execute format('grant select on public.%I to authenticated',t);
end loop; end $$;
alter table public.suppliers add column if not exists original_debt numeric(14,2) not null default 0 check(original_debt>=0);
-- Simple owner-scoped setup operations (no ledger side effects).
create or replace function public.add_item(p_name text,p_cost numeric,p_suggested numeric) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$ declare uid uuid:=auth.uid(); rid uuid; begin
 if uid is null or nullif(trim(p_name),'') is null or p_suggested<0 or (p_cost is not null and p_cost<0) then raise exception 'Check the item details'; end if;
 insert into public.items(user_id,name,cost_price,suggested_price) values(uid,trim(p_name),p_cost,p_suggested) returning id into rid; return rid; end $$;
create or replace function public.add_customer(p_name text,p_phone text default null) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$ declare uid uuid:=auth.uid(); rid uuid; begin
 if uid is null or nullif(trim(p_name),'') is null then raise exception 'Customer name is required'; end if;
 insert into public.customers(user_id,name,phone) values(uid,trim(p_name),nullif(trim(p_phone),'')) returning id into rid; return rid; end $$;
create or replace function public.add_supplier(p_name text,p_phone text,p_opening_debt numeric) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$ declare uid uuid:=auth.uid(); rid uuid; amount numeric:=coalesce(p_opening_debt,0); begin
 if uid is null or nullif(trim(p_name),'') is null or amount<0 then raise exception 'Check the supplier details'; end if;
 insert into public.suppliers(user_id,name,phone,original_debt,balance_due) values(uid,trim(p_name),nullif(trim(p_phone),''),amount,amount) returning id into rid; return rid; end $$;
create or replace function public.add_account(p_name text,p_kind text,p_opening_balance numeric) returns uuid language plpgsql security definer set search_path=public,pg_temp as $$ declare uid uuid:=auth.uid(); rid uuid; begin
 if uid is null or nullif(trim(p_name),'') is null or p_kind not in ('bank','cash') or coalesce(p_opening_balance,0)<0 then raise exception 'Check the account details'; end if;
 insert into public.accounts(user_id,name,kind,balance) values(uid,trim(p_name),p_kind,coalesce(p_opening_balance,0)) returning id into rid; return rid; end $$;
-- Remove public/anonymous execution and expose only the required RPC entry points.
revoke all on function public.record_sale(uuid,numeric,numeric,uuid,text,text,numeric,uuid,date),public.record_customer_payment(uuid,numeric,uuid,date),public.record_supplier_payment(uuid,numeric,uuid,date),public.record_expense(text,text,numeric,date,text,uuid),public.add_item(text,numeric,numeric),public.add_customer(text,text),public.add_supplier(text,text,numeric),public.add_account(text,text,numeric) from public,anon;
grant execute on function public.record_sale(uuid,numeric,numeric,uuid,text,text,numeric,uuid,date),public.record_customer_payment(uuid,numeric,uuid,date),public.record_supplier_payment(uuid,numeric,uuid,date),public.record_expense(text,text,numeric,date,text,uuid),public.add_item(text,numeric,numeric),public.add_customer(text,text),public.add_supplier(text,text,numeric),public.add_account(text,text,numeric) to authenticated;
update public.suppliers s set original_debt=s.balance_due+coalesce((select sum(p.amount) from public.supplier_payments p where p.supplier_id=s.id and p.user_id=s.user_id),0) where s.original_debt=0;
revoke create on schema public from public, anon, authenticated;
grant usage on schema public to authenticated;
