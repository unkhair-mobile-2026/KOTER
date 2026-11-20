# Supabase: migration Stage 4

See `docs/SUPABASE_SETUP.md`.

`migrations/202611200001_initial_schema.sql` builds the initial relational schema
and restrictive RLS. Mutating orders/payments/tickets is *not* exposed to clients.
