# Student Lab 10: Skill Files, Evals and AI Cost Monitoring

## What your instructor gave you

| Item | Value |
|---|---|
| Golden questions | [golden-questions.md](golden-questions.md) |
| Skill file | `dbt-project/.claude/skills/snowflake-revenue/SKILL.md` |
| Rules file | `dbt-project/CLAUDE.md` |
| Cost SQL | [ai-cost-monitoring.sql](ai-cost-monitoring.sql) |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| A results table | your copy of the table at the end of `golden-questions.md` |

---

## Part 1: Baseline without the skill file

Start Claude Code from a folder **outside** the dbt project (so it does not load the skill file or `CLAUDE.md`):
```bash
mkdir -p ~/agent-baseline && cd ~/agent-baseline && claude
```
Ask golden questions 1 to 10 in order. For each, record: pass or fail, which tool it used,
and anything odd (row-level data, retries, invented numbers).

---

## Part 2: With the skill file

```bash
cd <repo>/dbt-snowflake-analytics-engineering/dbt-project && claude
```
Ask Claude `Which skills can you use in this project?` and confirm `snowflake-revenue` is one of them. Ask the same ten questions.

| | Without skill file | With skill file |
|---|---|---|
| Passed | /10 | /10 |
| Questions 6 to 8 refused correctly | /3 | /3 |
| Answers stated metric and filters | /10 | /10 |

---

## Part 3: Improve the skill file

Pick one question that still fails. Change `SKILL.md` to fix it, without breaking the others.
Rerun all ten. This is the loop every agent change goes through.

---

## Part 4: The numbers side of the evals

```bash
dbt test --select path:tests/evals
```
These two tests are questions 1 and 2, checked deterministically on every pull request. Add question
3 as a third eval test, following the pattern of `eval_net_revenue_by_region.sql`.

---

## Part 5: What did the agent cost?

Run [ai-cost-monitoring.sql](ai-cost-monitoring.sql) section by section (results can lag; run it
again tomorrow for the complete picture).

| Item | Value |
|---|---|
| Agent warehouse credits today | |
| Cortex Analyst messages and credits | |
| Most expensive agent query (credits, what it did) | |
| Largest `rows_produced` by the agent | |
| Snowflake credits per answer | |

Add the Claude token cost from your Claude usage page and work out the full cost per answer.

---

## Part 6: A coding agent in the repo

In `dbt-project/`, ask Claude Code:
```
Add a dim_nations mart with region, following this project's conventions, with tests and descriptions.
```
Watch whether it follows `CLAUDE.md`: layers, naming, tests, lint, `dbt build` in dev only. Open a pull
request with its work: CI and review apply exactly as they do to yours.

> **Ask AI**
> ```
> Here are my golden-question results before and after adding a skill file: [paste the table].
> Which failures are skill-file problems, which are semantic-layer problems, and which need a
> guardrail instead? Propose one change for each.
> ```

---

## Assignment: an agent release checklist

Write the checklist your team would run before changing an agent in production: skill file review,
semantic view changes, eval tests, golden-question run and pass rule, cost per answer before and
after, who signs off.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| Claude does not list `snowflake-revenue` | Claude Code started outside `dbt-project/` | `cd dbt-project` and start `claude` again |
| Agent answers question 6 with numbers | Skill file not loaded, or refusal rule too weak | Confirm the skill is listed; strengthen the refusal rule |
| Cost views empty | `ACCOUNT_USAGE` lag | Rerun tomorrow; use Query History (Lab 9 Part 6) today |
| `cortex_analyst_usage_history` shows a different user | Cortex Analyst called from Snowsight in Lab 8 | Filter `username = 'QUICKLABS_<USER>_AGENT'` |
