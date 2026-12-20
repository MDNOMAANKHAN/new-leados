# New LeadOS

AI-powered, multi-tenant lead management SaaS for small businesses.

## Product modules
- Authentication and organization workspaces
- CRM: leads, contacts, pipelines and activities
- AI-assisted conversations and embeddable website widget
- Team roles and permissions
- Subscription billing and payment events
- SEO/AEO/GEO website audits
- Analytics, notifications and audit logs
- Platform super-admin

## Architecture
- Next.js App Router + TypeScript
- Supabase Auth + PostgreSQL + Row Level Security
- Vercel AI SDK with a provider adapter
- Razorpay integration (server-side orders and signed webhooks)
- Tailwind CSS + shadcn/ui
- GSAP for restrained marketing-site motion

## Development principles
1. Multi-tenant data isolation is enforced by PostgreSQL RLS, not only frontend routing.
2. Every business-owned row carries an organization_id and is checked against membership.
3. Secrets never enter NEXT_PUBLIC_ variables or Git.
4. Payment state is confirmed only by verified server-side webhooks.
5. AI tools use narrowly scoped server-side operations; the model never gets direct database credentials.
6. Database changes are versioned migrations and are tested before production deployment.

## Status
Sprint 1: repository and foundation setup in progress.
