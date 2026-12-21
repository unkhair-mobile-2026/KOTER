# KOTER – Security & QA Checklist

## Data and roles

- [ ] Test unauthorized access to `public.orders`, `public.tickets`, and `public.profiles` as another customer.
- [ ] Test a customer cannot update `profiles.role` directly.
- [ ] Test an organizer cannot edit another organizer's event.
- [ ] Test an unverified organizer cannot create event or upload poster.
- [ ] Test customers cannot call `admin_review_event`, `admin_review_organizer`, or `admin_stats`.
- [ ] Test deactivated account fails privileged RPC actions.
- [ ] Check that no `service_role` key appears in APK, IPA or source control.

## Checkout

- [ ] Test concurrent purchases of the last seat: exactly one reservation succeeds.
- [ ] Test two concurrent simulation settlement requests for the same order: one issuance only.
- [ ] Test expired orders cannot settle and quota is recovered after next reservation request.
- [ ] Test cancellation and payment race: no negative reservation or duplicate tickets.
- [ ] Test each ticket QR payload is unique, does not reveal personally identifying information, and cannot be guessed.
- [ ] Test check-in for the same token twice: second request fails.
- [ ] Test check-in for another organizer's event fails.

## Admin and storage

- [ ] Review audit log completeness for admin operations.
- [ ] Ensure Admin role can only be assigned from trusted backend/service access.
- [ ] Verify storage bucket MIME/size restrictions and upload path ownership.
- [ ] Confirm written permission/licensing of uploaded concert photos before publication.

## Release blockers

- [ ] Run `flutter analyze` and `flutter test` successfully after installing SDK.
- [ ] Build Android release and iOS archive on macOS.
- [ ] Test physical Android and iOS camera scanning.
- [ ] Add payment gateway server-side capture + signed webhooks and settlement idempotency.
- [ ] Remove/revoke demo payment RPC and disable simulation before real-money use.
- [ ] Implement secure, provider-verified real refund processing.
- [ ] Add automated Postgres integration tests with separate Supabase project.
- [ ] Penetration-test row policies and RPC authorizations.
- [ ] Add observability, app privacy policy, and backup/restore procedures.
