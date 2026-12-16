# dbt + Snowflake Best Practices: Standards Checklists

The standards this workshop teaches, written as checklists a team can score its own project against.
One file per session. Every item says what good looks like and how to check it, so it can be
verified in a pull request review, in CI, or with a query against Snowflake.

| Checklist | Covers | Level reached when every item passes |
|---|---|---|
| [Session 1: Build it right](session-1-build-it-right.md) | Snowflake setup, project structure, modeling, materializations, SQL style, linting, testing, CI/CD, documentation | **Level 1: Standard** |
| [Session 2: Run it cheap](session-2-run-it-cheap.md) | Query performance, warehouses, guardrails, cost attribution, build efficiency, storage, weekly review | **Level 2: Cost-controlled** |
| [Session 3: Make it AI-ready](session-3-make-it-ai-ready.md) | Semantic layer, agent access, agent limits, skill files, evaluations, AI cost, coding agents | **Level 3: AI-ready** |

Each level assumes the one before it. A project at Level 3 without Level 2 has governed answers
and an uncontrolled bill; without Level 1, it has neither.

## How to score

Mark each item **Pass**, **Partial** or **Fail**. Fix the Fails in each section's first rows first:
they are ordered by impact.
