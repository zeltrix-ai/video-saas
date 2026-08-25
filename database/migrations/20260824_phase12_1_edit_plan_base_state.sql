ALTER TABLE edit_plans
  ADD COLUMN IF NOT EXISTS base_state JSON NOT NULL AFTER exact_context;
