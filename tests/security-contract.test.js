import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const sql=readFileSync(new URL('../supabase/schema.sql',import.meta.url),'utf8');
const ui=readFileSync(new URL('../src/ui.jsx',import.meta.url),'utf8');
test('financial tables have owner-scoped read policies and no broad write policy',()=>{
 assert.match(sql,/enable row level security/);
 assert.match(sql,/create policy owner_read on public\.%I for select to authenticated using\(user_id=auth\.uid\(\)\)/);
 assert.doesNotMatch(sql,/create policy owner_all/i);
 assert.match(sql,/revoke all on public\.%I from public, anon, authenticated/);
 assert.match(sql,/grant select on public\.%I to authenticated/);
});
test('financial writes are exposed through authenticated RPCs only',()=>{
 for(const fn of ['record_sale','record_customer_payment','record_supplier_payment','record_expense','add_item','add_customer','add_supplier','add_account']){
   assert.match(sql,new RegExp(`function public\\.${fn}\\([\\s\\S]*?security definer`),`${fn} should run as a guarded database function`);
 }
 assert.match(sql,/from public,anon;[\s\S]*?to authenticated/);
 assert.match(sql,/revoke create on schema public from public, anon, authenticated/);
});
test('sales UI separates payment choices and confirms before saving',()=>{
 assert.match(ui,/window\.confirm\('ይህን ሽያጭ እናስቀምጥ\?'\s*\)/);
 assert.match(ui,/paymentType==='partial'/);
 assert.match(ui,/paymentType==='cash'\|\|paymentType==='partial'/);
});
test('expense categories are presented with friendly Amharic labels',()=>{
 assert.match(ui,/daily:'ዕለታዊ ወጪ',monthly:'ወርሃዊ ወጪ',salary:'የሠራተኛ ደመወዝ'/);
});
