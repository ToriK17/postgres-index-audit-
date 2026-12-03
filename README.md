# PostgreSQL Index Audit 🔍

> Zero scans is a signal, not proof.

A methodology and collection of SQL utilities for auditing PostgreSQL indexes, identifying legitimate removal candidates, and dropping them without creating exciting new problems for yourself.

## 🧠 Why This Exists

Indexes are easy to add, considerably less fun to investigate, and surprisingly difficult to justify removing.

At some point, you'll find yourself staring at an index with zero scans, several gigabytes of storage, and absolutely no documentation explaining why it exists.

Naturally, the temptation is to delete it.

Unfortunately, PostgreSQL doesn't have a `DROP INDEX IF NOBODY WILL REGRET THIS` command.

So I developed a methodology for answering a deceptively simple question:

**Can we actually drop this index?**

Not whether it looks unused. Not whether a monitoring tool thinks it's unnecessary. Whether there's enough evidence to reasonably conclude that removing it won't break something, degrade performance, or ruin somebody's Thursday.

## 🎯 What This Project Is

An evidence-based framework for PostgreSQL index auditing, designed to help:

- Identify unused, redundant, and potentially unnecessary indexes
- Validate whether index usage statistics are actually trustworthy
- Investigate constraints, dependencies, and application-level requirements
- Account for read replicas and partitioned tables
- Document removal decisions with reproducible evidence
- Plan safe removals, rollbacks, and post-deployment monitoring

This is a methodology supported by tooling, not an automated index executioner.

The database gets a vote. So does the application.

## 🚩 Things That Are Not Proof an Index Is Unnecessary

- It has zero scans.
- A monitoring tool says it's unused.
- There's another index with a suspiciously similar name.
- Nobody remembers creating it.
- You searched the codebase for five minutes and found nothing.
- It's really big and you'd like the disk space back.
- It hasn't caused a problem *yet*.

These are reasons to investigate, not reasons to deploy a migration.

## 🔬 The Audit Workflow

The methodology is organized into seven phases:

| Phase | Purpose |
|---|---|
| 01 — Inventory | Establish what actually exists in the database. |
| 02 — Usage & Statistics | Validate scan counts, observation windows, table activity, and replica usage. |
| 03 — Constraints & Dependencies | Determine whether an index is doing something other than accelerating reads. |
| 04 — Application & Query Analysis | Understand how the application actually accesses the data. |
| 05 — Partition Analysis | Investigate child indexes and coverage across partitions. |
| 06 — Decision & Documentation | Record the evidence, dependencies, and removal verdict. |
| 07 — Execution & Monitoring | Remove safely, monitor for regressions, and have a rollback ready. |

See [AUDIT_WORKFLOW.md](./AUDIT_WORKFLOW.md) for the full methodology.

## 📂 Repository Structure

```text
postgres-index-audit/
├── README.md
├── AUDIT_WORKFLOW.md
├── sql/
│   ├── inventory.sql
│   ├── index_usage.sql
│   ├── constraint_checks.sql
│   ├── query_patterns.sql
│   └── partition_usage.sql
├── templates/
│   ├── index_audit.csv
│   ├── removal_checklist.md
│   └── rollback_plan.md
└── examples/
    ├── sample_schema.sql
    └── rails_migration.rb
```

## 🛠️ The Toolkit

### SQL Utilities

- `inventory.sql` — Find out what you actually have, rather than what you think you have.
- `index_usage.sql` — Collect scan counts and identify candidates for further investigation.
- `constraint_checks.sql` — Identify indexes that enforce integrity or support important relational operations.
- `query_patterns.sql` — Investigate observed query behavior and potential performance concerns.
- `partition_usage.sql` — Because apparently one table wasn't complicated enough.

### Templates

- `index_audit.csv` — Track findings, evidence, dependencies, and decisions.
- `removal_checklist.md` — A final sanity check before making anything disappear.
- `rollback_plan.md` — Because confidence is not a recovery strategy.

### Examples

- `sample_schema.sql` — A deliberately imperfect schema for experimenting with the audit process without involving anyone's production database.
- `rails_migration.rb` — Examples of concurrent index removal and creation where supported.

## ⚖️ Making the Decision

Every audited index should ultimately receive one of four verdicts:

- 🟢 **Drop** — Sufficient evidence supports removal.
- 🔵 **Keep** — The index serves a demonstrated purpose.
- 🟡 **Needs Review** — The evidence is incomplete or inconclusive.
- 🔴 **Blocked** — A constraint, dependency, or operational risk prevents removal under the current plan.

*Needs Review* is a perfectly valid outcome.

You are not obligated to manufacture certainty just because you started an investigation.

## 🚧 Project Status

This repository is a work in progress.

The underlying methodology grew out of practical index auditing experience. This project is intended to turn those lessons into a generalized, reusable reference using synthetic schemas, generic queries, and independently written examples.

- [x] Establish the audit methodology
- [x] Define the repository structure
- [ ] Document the complete audit workflow
- [ ] Implement reusable SQL utilities
- [ ] Build an example schema with intentional index problems
- [ ] Complete audit and rollback templates
- [ ] Validate examples across supported PostgreSQL versions
- [ ] Document limitations and edge cases

The goal is to make this useful to someone other than the person who originally wrote the methodology. A surprisingly ambitious undertaking.

## 🔒 A Note on Safety

The audit utilities are intended to collect evidence, not make destructive decisions on your behalf.

Review the observation window, application behavior, constraints, replicas, partitions, and operational impact before removing any index.

Always preserve the original index definition and understand the cost of recreating it.

An index can take seconds to drop and considerably longer to apologize for.

## 📜 Disclaimer

This is a reference methodology, not a universal guarantee of safe index removal.

Every database has its own workload, history, dependencies, and collection of questionable decisions made before you got there.

Use your judgment. Verify your findings. Test your assumptions.

**Zero scans is a signal, not proof.**
