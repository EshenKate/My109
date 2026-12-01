import { supabase } from '../lib/supabase';

// Makes common Supabase errors easier to understand.
function explain(error) {
  const msg = error?.message || 'Unknown error';
  if (/does not exist|could not find the table|schema cache/i.test(msg)) {
    return new Error(
      'The database tables are missing. Run supabase/migrations/001_init.sql in the Supabase SQL Editor.'
    );
  }
  if (/row-level security/i.test(msg)) {
    return new Error('Permission denied by the database security rules (RLS).');
  }
  return new Error(msg);
}

// List items, newest first. Optional filters: status ('open' | 'claimed' | 'returned'),
// search (matches title or description), limit.
export async function listItems({ status = 'all', search = '', limit } = {}) {
  let query = supabase.from('items').select('*').order('created_at', { ascending: false });

  if (status && status !== 'all') query = query.eq('status', status);

  // Strip characters that have special meaning in PostgREST's or() filter.
  const term = search.trim().replace(/[,()*%]/g, ' ');
  if (term) query = query.or(`title.ilike.%${term}%,description.ilike.%${term}%`);

  if (limit) query = query.limit(limit);

  const { data, error } = await query;
  if (error) throw explain(error);
  return data;
}

// Create a new item reported by the logged-in user.
export async function addItem({ title, description }) {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('You must be logged in to report an item.');

  const { data, error } = await supabase
    .from('items')
    .insert({ title: title.trim(), description: description.trim(), reporter_id: user.id })
    .select()
    .single();

  if (error) throw explain(error);
  return data;
}

// Update the title/description of an item. RLS only allows the reporter to do this.
export async function updateItem(id, { title, description }) {
  const { data, error } = await supabase
    .from('items')
    .update({ title: title.trim(), description: description.trim() })
    .eq('id', id)
    .select();

  if (error) throw explain(error);
  // RLS silently filters rows you don't own, so no row back means no permission.
  if (!data || data.length === 0) throw new Error('You can only edit items you reported.');
  return data[0];
}

// Delete an item (and its claims, via ON DELETE CASCADE). Only the reporter is allowed.
export async function deleteItem(id) {
  const { data, error } = await supabase.from('items').delete().eq('id', id).select();

  if (error) throw explain(error);
  if (!data || data.length === 0) throw new Error('You can only delete items you reported.');
}

// Submit a claim for an item as the logged-in user.
export async function addClaim(itemId, message) {
  const { data: { user } } = await supabase.auth.getUser();
  if (!user) throw new Error('You must be logged in to claim an item.');

  const { data, error } = await supabase
    .from('claims')
    .insert({ item_id: itemId, claimant_id: user.id, message: message.trim() })
    .select()
    .single();

  if (error) throw explain(error);
  return data;
}

// IDs of items the logged-in user has already claimed (RLS only returns their own claims).
export async function listMyClaimedItemIds() {
  const { data, error } = await supabase.from('claims').select('item_id');
  if (error) throw explain(error);
  return new Set(data.map((c) => c.item_id));
}

// Count items, optionally filtered by status.
export async function countItems(status) {
  let query = supabase.from('items').select('id', { count: 'exact', head: true });
  if (status) query = query.eq('status', status);
  const { count, error } = await query;
  if (error) throw explain(error);
  return count ?? 0;
}

export { explain as explainDbError };
