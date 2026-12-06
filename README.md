# Patients Management System

## Overview

A full-stack Patients Management System demonstrating role-aware authentication, RBAC, a protected patients workspace, CRUD operations, optimistic updates, responsive UI states, and a clean NestJS backend with PostgreSQL.

## Tech Stack

- Frontend: Next.js, React, TypeScript, Tailwind CSS
- Backend: NestJS, TypeScript
- Database: PostgreSQL
- ORM: Prisma
- Auth: JWT, bcrypt
- Data fetching: TanStack Query
- Forms: React Hook Form, Zod
- Testing: Jest, Supertest, Vitest
- Infrastructure: Docker Compose

## Features

- Email/password login
- JWT persistence and expiry handling
- Admin/user role-aware UI
- Backend RBAC guards
- Patients list with search, sort, and pagination
- Patient details dialog
- Admin create/edit/delete
- User view-only access
- Optimistic updates with rollback
- Loading, empty, and error states
- Responsive desktop/mobile layouts
- Mock latency and failure simulation
- Light/dark theme toggle

## Demo Accounts

```txt
Admin:
admin@example.com / password123

User:
user@example.com / password123
```

## Project Structure

```txt
patients-management/
  apps/
    api/
      prisma/
      src/
    web/
      src/
  docker-compose.yml
  README.md
```

## Prerequisites

- Node.js 22 recommended
- npm
- Docker
- Docker Compose

## Local Development

Start PostgreSQL:

```bash
docker compose up -d postgres
```

Backend:

```bash
cd apps/api
npm install
cp .env.example .env
npm run db:migrate
npm run db:seed
npm run start:dev
```

Frontend:

```bash
cd apps/web
npm install
cp .env.example .env.local
npm run dev
```

URLs:

```txt
Frontend: http://localhost:3000
Backend:  http://localhost:4000/api
Health:   http://localhost:4000/api/health
```

## Running With Docker

The app includes Dockerfiles for the API and web app plus a root Compose file for PostgreSQL, API, and web.

For a fresh local Docker database, run migrations and seed data first:

```bash
docker compose up -d postgres

cd apps/api
npm install
cp .env.example .env
npm run db:migrate
npm run db:seed

cd ../..
docker compose up --build
```

Then open:

```txt
http://localhost:3000
```

### Production Docker Notes

`docker-compose.prod.yml` is intended for deployment with an external PostgreSQL database, for example Supabase.

Because of that, the production compose file does not include a local `postgres` service. The API expects `DATABASE_URL` to point to the external database.

Required production variables:

- `DATABASE_URL`
- `JWT_SECRET`
- `JWT_EXPIRES_IN`
- `FRONTEND_URL`
- `NEXT_PUBLIC_API_URL`

The production containers are named `patients-management-api` and `patients-management-web` and publish no ports; a reverse proxy in front of them routes `/api/*` to the API (port 4000) and everything else to the web app (port 3000).

For production-like deployments, run migrations and seed data explicitly:

```bash
cd apps/api
DATABASE_URL="your-production-database-url" npm run db:migrate
DATABASE_URL="your-production-database-url" npm run db:seed
```

In a real production system, demo seed users would be replaced with a proper user provisioning flow.

Do not commit real secrets.

### VPS Deployment

GitHub Actions runs the API and web tests on pull requests and pushes to `main`.
After the tests pass on `main`, the workflow uses a dedicated SSH key to invoke
`deploy/deploy-vps.sh` on the VPS. The script deploys the current `main` commit
and checks the API health endpoint and login page.

The checkout is at `/root/projects/patients-management`. Keep `.env.production`
there with restrictive permissions. The VPS Compose override connects the API and web
containers to the existing `proxy-net` Docker network. Nginx Proxy Manager handles
public HTTPS and routes `/api/` to `patients-management-api:4000` and everything
else to `patients-management-web:3000`. The app uses the existing Supabase database.
Both containers belong to the `patients-management` Sablier group. Nginx waits
for both health checks before forwarding the first request. Each request renews
the two-minute idle timer, after which Sablier stops both containers.

On the VPS, Nginx Proxy Manager also joins the external `sablier-wake` network.
The Docker API proxy allowlist in `/root/projects/sablier/docker-api.cfg` permits
`start`, `stop`, and `wait` for `patients-management-api` and
`patients-management-web`. Install `deploy/nginx.conf` as
`/data/nginx/custom/patients-management/site.conf` inside Nginx Proxy Manager,
then run `nginx -t` and reload Nginx.

The VPS runs
`deploy/renew-vps-cert.sh` daily to renew the HTTPS certificate after the
hostname points to the VPS.

## API Contract

```txt
POST   /api/auth/login
GET    /api/patients
GET    /api/patients/:id
POST   /api/patients
PUT    /api/patients/:id
DELETE /api/patients/:id
```

Access rules:

- `GET` routes: admin and user
- Mutation routes: admin only

Patients list query example:

```txt
/api/patients?page=1&limit=10&search=smith&sortBy=lastName&sortOrder=asc
```

## Testing

Backend:

```bash
cd apps/api
npm run lint
npm run build
npm run test
npm run test:e2e
```

Frontend:

```bash
cd apps/web
npm run lint
npm run build
npm run test
```

## Manual QA Checklist

- Startup: PostgreSQL starts, backend starts, frontend starts, and `/api/health` returns `200`.
- Auth: unauthenticated root redirects to `/login`, admin login works, user login works, invalid login shows a friendly error, logout works, and expired tokens are cleared.
- User role: list/search/sort/pagination/details work; create/edit/delete actions are not visible.
- Admin role: list/search/sort/pagination/details work; create/edit/delete work; duplicate email returns a friendly conflict message; validation catches invalid form values.
- Error states: mock failure mode shows retryable list errors and mutation rollback keeps UI data consistent.
- Responsive: mobile cards, desktop table, dialogs, toolbar, and header fit at 375px, 768px, and 1280px widths.
- Keyboard: tab order is logical, visible focus rings are present, dialogs close with Escape, forms submit with Enter, and delete requires an explicit button press.

## Design And UX Notes

- The UI uses explicit semantic tokens for background, card, primary, success, warning, error, muted, border, and focus ring colors.
- The app shell, login page, patient table, mobile cards, dialogs, and toasts use consistent spacing, borders, radius, and shadows.
- Dialogs include `role="dialog"`, `aria-modal`, labels/descriptions, Escape close, backdrop click close, initial focus, and body scroll locking.
- Toasts expose status/alert roles and a dismiss button with an accessible label.
- Admin users see create/edit/delete actions; standard users get a view-only workspace.

## Architecture Notes

- The backend keeps auth, users, patients, Prisma, and common guards/filters/interceptors separated by module.
- RBAC is enforced in the API with JWT auth and a roles guard, not only in the frontend.
- TanStack Query manages server state, cache invalidation, optimistic updates, and rollback.
- URL query state is the source of truth for patients pagination, search, and sorting.
- The frontend and backend remain independently runnable; no monorepo framework is required.

## Security Notes

- Passwords are hashed with bcrypt.
- JWTs are validated by the backend and checked for expiry in the frontend session layer.
- Protected backend routes require bearer tokens.
- Admin-only mutations are guarded server-side.
- Helmet and CORS are configured in the NestJS bootstrap.
- Local `.env.example` files contain placeholders only.
- For this take-home assignment, JWT is stored in `localStorage` to keep the frontend implementation simple and easy to review. In a production system, I would consider an httpOnly cookie-based session or a refresh-token flow depending on security requirements.

## Performance And Reliability Notes

- Patients are paginated on the backend; no frontend virtualization is needed for this scope.
- React Query defaults use `staleTime: 30_000`, `retry: 1`, and `refetchOnWindowFocus: false`.
- Mutations invalidate relevant patient queries instead of globally refetching all data.
- Mock latency and failure controls can demonstrate loading, error, retry, and rollback behavior.

## Interview Talking Points

- Auth and RBAC are enforced on the backend and reflected in the frontend for usability.
- Optimistic mutations update cached patient lists immediately and rollback on failure.
- Query string state makes patient list filters shareable and resilient to reloads.
- The UI intentionally focuses on CRUD clarity, accessible dialogs, and responsive patient records rather than adding extra domain features.
- Docker support is included, while migrations remain explicit so database setup is visible and debuggable during review.

## Trade-offs

Given the 3-4 hour timebox, I prioritized:

- End-to-end auth and RBAC
- Clean backend architecture
- Reliable patients CRUD
- Responsive and accessible frontend states
- Optimistic mutation UX
- Clear local setup and verification commands

This project was built as a take-home style exercise, so the implementation favors clarity, reviewability, and explicit trade-offs over production infrastructure complexity.

I intentionally kept the following limited:

- No refresh-token flow
- No audit logging
- No complex patient domain relations
- No full E2E browser suite
- No production-grade secret management
- No automatic Docker migration entrypoint

## Future Improvements

- Refresh tokens or secure cookie-based auth
- Audit trail for patient mutations
- Advanced accessibility focus trap
- More complete frontend component tests
- E2E tests with Playwright
- Production deployment pipeline
- Rate limiting and structured logging
