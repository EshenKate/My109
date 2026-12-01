DROP POLICY IF EXISTS "Public items viewable" ON items;
DROP POLICY IF EXISTS "Users insert own items" ON items;
DROP POLICY IF EXISTS "Users view own claims" ON claims;
DROP POLICY IF EXISTS "Users insert own claims" ON claims;

DROP TABLE IF EXISTS claims CASCADE;
DROP TABLE IF EXISTS items CASCADE;

DROP FUNCTION IF EXISTS get_dashboard_stats();

-- Main table for Lost & Found items
CREATE TABLE IF NOT EXISTS items (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  status TEXT DEFAULT 'open' CHECK (status IN ('open', 'claimed', 'returned')),
  reporter_id UUID REFERENCES auth.users(id) NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Table for claims
CREATE TABLE IF NOT EXISTS claims (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  item_id UUID REFERENCES items(id) ON DELETE CASCADE NOT NULL,
  claimant_id UUID REFERENCES auth.users(id) NOT NULL,
  message TEXT NOT NULL,
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'approved', 'rejected')),
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE items ENABLE ROW LEVEL SECURITY;
ALTER TABLE claims ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Public items viewable" ON items FOR SELECT USING (true);
CREATE POLICY "Users insert own items" ON items FOR INSERT WITH CHECK (auth.uid() = reporter_id);
CREATE POLICY "Users view own claims" ON claims FOR SELECT USING (auth.uid() = claimant_id);
CREATE POLICY "Users insert own claims" ON claims FOR INSERT WITH CHECK (auth.uid() = claimant_id);

-- RPC Function
CREATE OR REPLACE FUNCTION get_dashboard_stats()
RETURNS JSON AS $$
DECLARE
  total_items INT;
  pending_claims INT;
BEGIN
  SELECT count(*) INTO total_items FROM items;
  SELECT count(*) INTO pending_claims FROM claims WHERE status = 'pending';
  RETURN json_build_object('total_items', total_items, 'pending_claims', pending_claims);
END;
$$ LANGUAGE plpgsql;