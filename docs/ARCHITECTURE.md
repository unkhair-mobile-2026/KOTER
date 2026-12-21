# KOTER Architecture

## Application
Flutter + Dart, feature-based structure with clean boundaries.

## State and navigation
- Riverpod: application state and dependency injection.
- GoRouter: declarative route management.
- Material 3: UI foundation with KOTER dark theme.

## Roles
Customer, Organizer, Admin. The role selector in this starter is a development
preview only. Production role assignment and authorization must be enforced by
Supabase Auth metadata and PostgreSQL Row Level Security policies.

## Backend
Supabase is the selected backend:
- Auth for identity
- PostgreSQL for relational data
- Storage for event posters
- Realtime for event updates
- Edge Functions for privileged operations and payment webhooks

## Transaction safety
Ticket stock reservation, order finalization, payment verification, and ticket
issuance must execute server-side in database transactions / Edge Functions.
Never trust client-side payment status or client-generated ticket validity.
