# Pricing Lab — SQL analysis of a foodservice wholesaler

I am learning SQL from zero (I started on 18 November 2026). This project is where I practise on a realistic business problem and show my working.

The data is **fictional**: 12 months (Nov 2025 – Oct 2026) of orders for a London foodservice wholesaler. It has 80 customers, 72 products, 12 suppliers, about 6,000 orders and 34,000 order lines, plus supplier cost changes, price changes, promotions and missed sales. I wrote every query myself, in MySQL, with Claude as a tutor: mostly hints, and the full answer only when I was stuck.

**Total revenue:** £6.75m · **Gross margin:** 16.0%

---

## My Findings/Observations

| No. | Finding | Figure |
|---|---|---|
| 1 | Revenue lost because we could not supply the products | **£530,573 (7.9% of revenue)** |
| 2 | One supplier, Summit Imports, causes most of those losses | **42% of lost revenue, but only 17% of sales attribution**. Also a lead time of 14 days, double the next slowest |
| 3 | Supply gets worse in the busiest season | December loses **11.3%** of its revenue, against 7.9% for the year |
| 4 | Chilled & Dairy product margins are getting squeezed: supplier costs rose, prices did not follow | Margin fell from **15.0% (April) to 5.7% (Sep–Oct)**. 22 cost increases, only 12 price changes |
| 5 | Prices are slow to catch up with costs (slow cost pass-through) | **58 days** on average from a cost increase to the next price change. Only 47 of 77 cost increases were ever passed on |
| 6 | Promotions sell more but earn less | Sea Salt on promotion: volume **+44%**, revenue **+17%**, margin per line **−43%** |
| 7 | Some customers are over-discounted | Velvet Dining Room: **22%** discount against a 12.4% average for hotels, and only **1.5%** margin |

## What I would recommend (to the Head of Procurement/Buying)

1. **Summit Imports** causes 42% of lost revenue on only 17% of sales, with a 14-day lead time → move volume to existing suppliers with shorter lead times and spare capacity → cut a large part of supply-side lost revenue and improve lead times.
2. **Chilled & Dairy** had 22 cost increases but only 12 price changes, and its margin fell from 15.0% to 5.7% → negotiate longer-term deals with these suppliers to steady costs, and raise prices in line with costs as the back-up → protect margin %.
3. **Quality rejects** cost £141k of lost revenue, and 44% of it traces to Summit Imports → add a clause to supplier contracts that passes these losses back, starting with Summit → push suppliers to improve quality and recover part of the £141k.

---

## My Methodology

- **Start with a question.** Each query starts with the business question, written as a comment.
- **A gut check before the query.** I guess the answer as a number, then compare. I was often wrong (I guessed promotions would raise margin; they cut it by 43%), and that is the point; it's useful to know that crunching the numbers is always necessary.
- **Checking my results.** Right number of rows, totals that match a known figure, and one value worked out by hand. A result can look right and still be wrong.
- **Notes on every query.** [`my_queries.sql`](https://github.com/theo-digital/pricing-lab/blob/main/my_queries.sql) has each final query with my comments: what I expected, what I found, what went wrong and how I fixed it.

## SQL skills used

`SELECT` · `WHERE` (with `AND` / `OR`) · `GROUP BY` / `HAVING` · `ORDER BY` · `SUM` / `AVG` / `COUNT` / `MIN` · multi-table `JOIN`s · subqueries (linked, unlinked, and in `FROM`) · `DATE_FORMAT` · `DATEDIFF` · `IS NULL`

## Mistakes I made and fixed

- **A JOIN can multiply your totals.** Joining two tables that both repeat a product gave every sale several times. Now I check: does each row match exactly one row?
- **The right shape can hide wrong numbers.** One query had the right 12 rows and the right order, but showed revenue in a "%" column. Now I always check one value by hand, even if it takes a minute or two longer.
- **Filter rows with `WHERE`, groups with `HAVING`.** And `WHERE` goes after all the JOINs.
- **STOP STARTING FROM SCRATCH! Go back to the last working query.** When I retyped a query from memory, I lost parts of it. Changing one thing at a time works better.

---

## Progress

**25 of 49 learning items done (51%)** · about 30 hours over 28 sessions (Nov–Dec 2026)

- ✅ Basics, grouping, joins, subqueries, supplier and missed-sales analysis, pricing analysis
- ⏳ Next: Power BI dashboard of these findings, outer joins, window functions, data-cleaning drills
- Then: my own end-to-end project on real data

## Files

- Live page: https://theo-digital.github.io/pricing-lab/

- [`my_queries.sql`](https://github.com/theo-digital/pricing-lab/blob/main/my_queries.sql) — every final query, with my notes
- `README.md` — this page
