-- ============================================================
-- 062_order_source_and_sync.sql
--
-- Two-way order sync between TESOCO Website (Firestore) and
-- WaCRM `orders` table:
--   - Tracks `order_source` ('website' | 'whatsapp_api')
--   - Stores order number & customer/delivery snapshots so
--     Website orders render cleanly alongside WhatsApp catalog
--     orders on /orders
--   - Tracks Firestore sync state (`external_order_id`,
--     `website_synced_at`, `website_sync_error`)
--
-- Idempotent — safe to run multiple times in Supabase SQL Editor.
-- ============================================================

ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS order_source TEXT NOT NULL DEFAULT 'whatsapp_api',
  ADD COLUMN IF NOT EXISTS order_number TEXT,
  ADD COLUMN IF NOT EXISTS external_order_id TEXT,
  ADD COLUMN IF NOT EXISTS customer_name TEXT,
  ADD COLUMN IF NOT EXISTS customer_phone TEXT,
  ADD COLUMN IF NOT EXISTS delivery_address TEXT,
  ADD COLUMN IF NOT EXISTS delivery_slot TEXT,
  ADD COLUMN IF NOT EXISTS payment_method TEXT,
  ADD COLUMN IF NOT EXISTS payment_status TEXT,
  ADD COLUMN IF NOT EXISTS website_synced_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS website_sync_error TEXT;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'orders_order_source_check'
      AND conrelid = 'public.orders'::regclass
  ) THEN
    ALTER TABLE orders
      ADD CONSTRAINT orders_order_source_check
      CHECK (order_source IN ('website', 'whatsapp_api'));
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_orders_account_source
  ON orders(account_id, order_source);

CREATE INDEX IF NOT EXISTS idx_orders_account_external_id
  ON orders(account_id, external_order_id)
  WHERE external_order_id IS NOT NULL;
