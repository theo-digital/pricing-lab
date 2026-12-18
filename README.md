# Pricing Lab - SQL analysis of a foodservice wholesaler

**Theo Faulkner** · Greenford, London · [LinkedIn](https://www.linkedin.com/in/theo-faulkner-7ab54a1a3/) · [GitHub](https://github.com/theo-digital) · theo.111@hotmail.co.uk · [CV (PDF)](assets/Theo_Faulkner_CV.pdf)

I enjoy finding arbitrage and opportunity in the numbers and turning data into decisions. I spent nearly two years as a Research Associate at PEI Group (private-markets data), and I have built and priced my own products as a founder. I'm looking for a Pricing Analyst role (or similar) where I can use SQL on real pricing problems.

**For Context:** A wholesaler buys food from suppliers (such as Summit Imports) and sells it to hotels, restaurants and other caterers (such as Velvet Dining Room, a hotel). I used SQL, a language for asking questions of a database, on one year of its sales data. My aim was to find where it loses money and what it should change. The business is simulated, but these problems are common in real wholesale and retail.

The data covers 12 months (Nov 2025 - Oct 2026): 80 customers, 72 products, 12 suppliers, about 6,000 orders and 34,000 order lines, plus supplier cost changes, price changes, promotions and missed sales. I'm self-taught in SQL since November 2026, using Claude to explain new concepts and to check my work. I wrote every query myself; they are all in [`my_queries.sql`](https://github.com/theo-digital/pricing-lab/blob/main/my_queries.sql), with my notes.

**Total revenue:** £6.75m · **Gross margin:** 16.0%

---

## What I found

| No. | Finding | Figure |
|---|---|---|
| 1 | Revenue lost because the wholesaler could not supply the products | **£530,573 (7.9% of revenue)** |
| 2 | One supplier, Summit Imports, causes most of those losses | **42% of lost revenue, but only 17% of revenue**. Its lead time is 14 days, double the next slowest |
| 3 | Supply gets worse in the busiest season | December loses **11.3%** of its revenue, against 7.9% for the year |
| 4 | Chilled & Dairy margins are getting squeezed: supplier costs rose, prices did not follow | Margin fell from **15.0% (April) to 5.7% (Sep-Oct)**. 22 cost increases, only 12 price changes |
| 5 | Prices are slow to catch up with costs (slow cost pass-through) | **58 days** on average from a cost increase to the next price change. Only 47 of 77 cost increases were ever passed on |
| 6 | A promotion sold more but earned less | Sea Salt on promotion: volume **+44%**, revenue **+17%**, margin per line **−43%** |
| 7 | Some customers are over-discounted | Velvet Dining Room: **22%** discount against a 12.4% average for hotels, and only **1.5%** margin |

![Each supplier's share of lost revenue against its share of revenue: Summit Imports causes 42.2% of lost revenue but makes only 16.7% of revenue, with a 14-day lead time](assets/supplier-lost-revenue.png)

![Chilled & Dairy gross margin by month: about 15% until April, then down to 5.7% by September-October after two waves of supplier cost rises](assets/chilled-dairy-margin.png)

## My recommendations (to the Head of Procurement/Buying)

| Problem | What to do | Estimated effect (per year) |
|---|---|---|
| **Summit Imports** causes 42% of lost revenue on only 17% of revenue, with a 14-day lead time | Move volume to existing suppliers with shorter lead times and spare capacity | About **£81k** less lost revenue if half of Summit's volume moves |
| **Chilled & Dairy** had 22 cost increases but only 12 price changes; margin fell from 15.0% to 5.7% | Negotiate longer-term deals with these suppliers to steady costs. Back-up: raise prices in line with costs | About **£106k** of margin if the category gets back to its April margin |
| **Quality rejects** cost £141k of lost revenue, and 44% of it traces to Summit Imports | Add a contract clause that passes these losses back to the supplier, starting with Summit | Up to **£62k** from Summit alone, plus pressure on suppliers to improve quality |

**How I estimated these (rough figures):**
1. Summit loses 19.9% of its revenue to missed sales; the other 11 suppliers lose 5.5% on average. If half of Summit's £1.13m moved to suppliers at 5.5%: £563k × (19.9% − 5.5%) ≈ £81k.
2. Chilled & Dairy revenue is about £1.14m a year. Getting back from 5.7% to 15.0% margin: £1.14m × 9.3 points ≈ £106k.
3. Summit's quality rejects cost £62k. That is the most a clause could recover from Summit.

---

## My Methodology

- **Start with a question.** Each query starts with the business question, written as a comment.
- **A gut check before the query.** I write down the answer I expect as a number, then compare it with the result. The promotion result is a good example: I expected promotions to raise margin, but they cut margin per line by 43%. Gaps like this are why I test every assumption against the data.
- **Checking my results.** Right number of rows, totals that match a known figure, one value worked out by hand, and a check that no JOIN duplicates rows and inflates the totals. A result can look right and still be wrong.
- **Notes on every query.** [`my_queries.sql`](https://github.com/theo-digital/pricing-lab/blob/main/my_queries.sql) has each final query with my comments: what I expected, what I found and how I checked it.

## SQL skills used

`SELECT` · `WHERE` (with `AND` / `OR`) · `GROUP BY` / `HAVING` · `ORDER BY` · `SUM` / `AVG` / `COUNT` / `MIN` · multi-table `JOIN`s · `LEFT JOIN` · subqueries (linked, unlinked, and in `FROM`) · `DATE_FORMAT` · `DATEDIFF` · `IS NULL`

## Key queries

Every final query, with my notes, is in [`my_queries.sql`](https://github.com/theo-digital/pricing-lab/blob/main/my_queries.sql). Here are three of them.

**Which supplier causes the most lost revenue, and what is its lead time?** (finding 2)

```sql
SELECT s.supplier_name,
       SUM(ms.est_lost_revenue) AS est_lost_revenue,
       s.lead_time_days
FROM suppliers AS s
JOIN products AS p ON p.supplier_id = s.supplier_id
JOIN missed_sales AS ms ON ms.product_id = p.product_id
GROUP BY s.supplier_id
ORDER BY est_lost_revenue DESC;
-- Summit Imports 223,809.53 (14 days); Coastline Seafood 117,118.78 (2); ... 12 rows, adds to 530,573.14
```

**Did Chilled & Dairy's margin fall during the year?** (finding 4, the second chart above)

```sql
SELECT ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct,
       DATE_FORMAT(o.order_date, '%Y-%m') AS month
FROM order_lines AS ol
JOIN products AS p ON p.product_id = ol.product_id
JOIN orders AS o ON o.order_id = ol.order_id
WHERE p.category = 'Chilled & Dairy'
GROUP BY month
ORDER BY month;
-- Apr 15.03 -> May 10.64 -> ... Sep 5.63, Oct 5.72
```

**How many days pass from a cost increase to the next price change?** (finding 5)

```sql
SELECT ROUND(AVG(days_passed), 1) AS avg_days_to_reprice
FROM (SELECT MIN(DATEDIFF(pc.effective_date, cc.effective_date)) AS days_passed,
             p.product_name, cc.effective_date
      FROM price_changes AS pc
      JOIN cost_changes AS cc ON cc.product_id = pc.product_id
      JOIN products AS p ON p.product_id = cc.product_id
      WHERE cc.pct_change > 0 AND DATEDIFF(pc.effective_date, cc.effective_date) > 0
      GROUP BY cc.change_id, p.product_name, cc.effective_date
     ) AS first_response;
-- 58.1 days. The inner query keeps only the FIRST price change after each cost increase (47 rows).
```
