# Security model

## Tenant isolation
- Every tenant-owned record includes organization_id.
- RLS is enabled on all tables in the exposed public schema.
- Membership checks are performed inside PostgreSQL policies.
- The application must never treat a client-supplied organization_id as proof of membership.
- Cross-tenant relationships must use composite foreign keys or server-side validation.

## Authentication
- Use Supabase SSR cookie sessions.
- Validate claims on the server with getClaims().
- Never authorize with user_metadata; it is user-editable.
- Keep service-role/secret keys server-only.

## Billing
- Create payment orders server-side.
- Verify provider webhook signatures.
- Make webhook processing idempotent.
- Do not trust a client redirect as proof of payment.

## AI
- The model receives only narrow tools.
- Tools validate user identity, workspace membership, schemas and limits.
- Never expose database credentials or unrestricted SQL execution to the model.

## Before production
- Add rate limiting and bot protection to signup and public widget endpoints.
- Configure auth redirect allowlists and email templates.
- Test RLS with at least two separate users and two organizations.
- Review Supabase security and performance advisors.
- Add error monitoring, backups, audit review and incident response procedures.
