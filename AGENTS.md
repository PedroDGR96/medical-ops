# AGENTS.md — medical-ops

Run everything through the compose stack mounted at the repo root. The app image
is built on first `run`; subsequent runs hit the cache and are fast.

medical-ops is the clinic/doctor's-office vertical of the ops-suite family
(forked from garage-ops, which forked from foodtruck-ops-v2). Core = tenancy,
RLS, auth, audit; vertical = `app/verticals/clinic` once scaffolded.

## Run the test suite

```bash
docker compose --profile test run --rm \
  -e DATABASE_URL=postgresql://app:app@db:5432/medical_ops_test?sslmode=require \
  -e RAILS_ENV=test \
  test bundle exec rspec
```

- The DB lives in the `db` service (`postgres:17`, TLS on); healthy within ~3s.
- Host ports for this repo: **db 5434, redis 6381, web 4001** (no collisions
  with foodtruck/garage).
- If a fresh DB is used, prepare it with the migrator role:
  `docker compose run --rm --no-deps -e DATABASE_URL=postgresql://migrator:migrator@db:5432/medical_ops_test?sslmode=require test bin/db-prepare`
  then `psql "$DATABASE_URL" -c "GRANT CONNECT ON DATABASE medical_ops_test TO app;"`.

## Run the full CI gate (lint + security + tests + coverage)

```bash
bin/ci
```

Equivalent to, in order: `rubocop`, `brakeman --no-pager`,
`bundler-audit check --update`, `rspec`. Uses `medical_ops_test_t13`.

## Critical project constraint — tenancy & RLS

Tenant isolation is **Postgres RLS**, not AR scopes alone. Every tenant table has:

```sql
CREATE POLICY tenant_isolation ON <t>
  USING (business_id = current_setting('app.business_id')::uuid)
  WITH CHECK (business_id = current_setting('app.business_id')::uuid);
```

- The GUC `app.business_id` is set only inside `Tenancy.with_business(business) { ... }`
  (`lib/tenancy.rb`). It does `SET LOCAL app.business_id = <id>` and RESETs on exit.
- `BusinessScoped` adds a default scope `where(business_id: Current.business_id!)`
  which raises loudly if unset.
- Never run AR queries or raw SQL on tenant tables outside `with_business`.
  `users` is the one exception: auth root, no RLS, app-layer scoped only.
- New tenant tables must use `Tenancy::TenantRls.install!` (or the tenant_model
  generator) and carry spec/rls coverage; force-flags specs auto-enforce RLS.
- Production entry points are covered: per-request tenant block
  (`config/initializers/auth_audit.rb`) + Sidekiq `Tenancy` middleware.
  Background/console callers must wrap in `Tenancy.with_business(...)`.

## Test data

- Use FactoryBot factories in `spec/factories/*`; create records inside your own
  `Tenancy.with_business` block.
- `use_transactional_fixtures = true` (rails_helper) — each example rolls back.

## Style

- Ruby 3.4, Rails 8.1, RuboCop (default + rails cops).
- Do not silence the SimpleCov per-file gate by editing `.simplecov` or
  `spec_helper.rb`; cover the file instead.
