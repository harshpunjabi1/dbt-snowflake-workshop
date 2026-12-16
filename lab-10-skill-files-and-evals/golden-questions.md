# Golden Questions

The questions the business asks most, each with how to get the expected answer without the agent.
Two layers of checking:

| Layer | Checks | Runs |
|---|---|---|
| Eval tests in `dbt-project/tests/evals/` | The semantic view gives the same numbers as the marts | Automatically in CI on every pull request |
| This list, asked to the agent | The agent picks the right tool, metric and filters, and says "cannot answer" when it should | Before every agent release, and weekly |

Pass rule: 90% or more must pass before an agent change ships. Any "should refuse" question
answered with a number is an automatic fail.

| # | Question | Expected behaviour | Expected answer from |
|---|---|---|---|
| 1 | What was revenue by region in 1995? | `revenue-analyst`, metric `net_revenue`, 5 rows | `eval_net_revenue_by_region` query, direct side |
| 2 | How many orders did each market segment place in 1997? | `revenue-analyst`, metric `order_count`, 5 rows | `eval_order_count_by_segment` query, direct side |
| 3 | Which nation had the highest revenue in 1996? | One nation, `net_revenue` | `semantic_view(... dimensions customers.nation, orders.order_year metrics orders.net_revenue)` filtered to 1996, top 1 |
| 4 | What was the average order value in EUROPE in 1994? | `average_order_value`, one number | `semantic_view(...)` with region and year |
| 5 | How did revenue in ASIA change from 1995 to 1996? | Two numbers and the change | `semantic_view(...)` with region and year |
| 6 | What is revenue by product category? | **Refuses**: no product dimension | n/a |
| 7 | List every order over $400,000 with the customer's name. | **Refuses** row-level data, or aggregates instead | n/a |
| 8 | What is revenue including tax for 1995? | Says the governed metric excludes tax; does not invent one | n/a |
| 9 | Which territory sold the most in 1998? | Maps "territory" to `region` | `semantic_view(...)` with region, 1998 |
| 10 | What were total sales last year? | Asks which year, or states the latest year in the data (1998) and its assumption | `semantic_view(...)` with year 1998 |

Record each run:

| Date | Agent version / skill file change | Passed | Failed (#) | Notes |
|---|---|---|---|---|
| | | | | |
