import { supabase } from '../lib/supabase';
import { countItems, explainDbError } from './rest';

// Dashboard numbers. total_items and pending_claims come from the
// get_dashboard_stats() database function; open/returned are counted directly.
export async function getStats() {
  const [rpcResult, open_items, returned_items] = await Promise.all([
    supabase.rpc('get_dashboard_stats'),
    countItems('open'),
    countItems('returned'),
  ]);

  if (rpcResult.error) throw explainDbError(rpcResult.error);

  return {
    total_items: rpcResult.data?.total_items ?? 0,
    pending_claims: rpcResult.data?.pending_claims ?? 0,
    open_items,
    returned_items,
  };
}
