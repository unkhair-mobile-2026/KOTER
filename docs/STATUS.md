# Functional coverage

| Area | Status | Details |
| --- | --- | --- |
| Customer login/register | Implemented, requires Supabase | Email/password, user bootstrap |
| Role-based dashboard | Implemented, requires Supabase | Role fetched from backend |
| Event discovery | Implemented | DB published events and text filter |
| Poster upload | Implemented | Mobile photo gallery, restricted storage bucket |
| Create/edit/submit event | Implemented | Server-side RPC and admin approval |
| Ticket category/stock | Implemented | Row locking and atomic reservation |
| Checkout | Demo only | No real payments |
| QR issue & check-in | Implemented in SQL/Flutter | Per-ticket 256-bit token, atomic usage |
| Order cancel & refund request | Implemented | Manual refund review, not actual payout |
| Admin tools | Partially implemented | Account control, approvals, categories, reports, fee setting |
| Push notifications | Not implemented | Inbox DB read only |
| Event banners/marketing dashboard | Not implemented | Initial photos only |
| Production QA | Not performed | Flutter SDK unavailable in build authoring environment |
