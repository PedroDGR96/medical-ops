# LGPD backlog — patient PII (Lei 13.709/2018)

Working notes for making the clinic vertical LGPD-conformant. Nothing here is
implemented yet; each item is sized and ordered roughly by risk reduction per
effort. Health data is a **special category** (Art. 11) — treat every item
below as higher-stakes than usual app hardening.

## PII inventory (as of M2)

| Field | Table | Sensitivity | Notes |
|---|---|---|---|
| full_name | patients | medium | identifies directly |
| cpf | patients | high | national ID; unique per business |
| phone / email | patients | medium | contact channels |
| birth_date | patients | medium | + drives `age` |
| notes | patients, appointments | high | free text, may contain anything |
| reason | appointments | high | health-adjacent context |
| (future) encounter content | encounters | **highest** | clinical narrative |

Access is tenant-fenced by RLS (`app.business_id`) and role-gated by policies,
but **at rest everything above is plaintext in Postgres** today.

## Backlog

1. **Field-level encryption at rest** — Rails `activerecord` encryption
   (`encrypts`): `deterministic: true` for `patients.cpf` (keeps uniqueness
   lookups working) and non-deterministic for `notes`, appointment `reason`,
   future encounter bodies. Key material in Rails credentials (per-env),
   never in repo. Sizing: ~1 day + migration care (existing rows need
   backfill-rerun; column type stays string/text).
2. **Key rotation story** — document/derive a rotation procedure before the
   first real clinic onboards; encrypted columns are painful to rotate
   without one.
3. **Retention & deletion policy** — CFM resolution sets medical-record
   retention ≥ 20 years; define what "deleting a patient" legally means
   (SoftDelete exists; add tombstone/anonymization path that keeps billing/
   audit integrity while scrubbing identifiers).
4. **Subject rights (Art. 18)** — export (portability) and erasure requests:
   build an accountable flow; note the tension with the tamper-evident
   `audit_logs` (append-only, no UPDATE/DELETE grant) — erasure must be
   realized as anonymization events appended to the trail, not row deletes.
5. **Consent & legal-basis capture** — record basis per processing purpose
   (consent vs. tutela da saúde); store consent timestamp + version with the
   patient, surface in the chart.
6. **Break-glass access review** — receptionist can read charts by design;
   periodic report of who viewed which patient (AuditLog already records
   reads? verify) so clinics can run audits without engineering help.
7. **Backup & infra posture** — confirm disk/backups encrypted (pg_dump
   targets, volume encryption), TLS in transit already required
   (`sslmode=require` everywhere).
8. **DPA / processor chain** — hosting + model providers under agreement;
   note it once a real deployment target exists.

## Non-goals / explicit stances

- No PII leaves the tenant DB boundary; LLM tooling must never receive
  patient fields (future integrations need a redaction gate).
- RLS stays the tenancy fence; encryption is defense-in-depth against
  *storage* compromise, not an authorization mechanism.
