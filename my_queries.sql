-- Pricing Lab: my final queries (Theo Faulkner)
-- One block per exercise. Query + my own comments. This file feeds the portfolio README.

-- =====================================================
-- 2.3 Margin % by category (23 Nov 2026)
-- Expected whole-business margin: 1,080,907.89 / 6,747,575.46 = 16.02%
-- Check: 6 revenues add to 6,747,575.46; 6 margins add to 1,080,907.89
-- =====================================================
SELECT products.category,
       ROUND(SUM(order_lines.qty * (order_lines.net_unit_price - order_lines.unit_cost)), 2) AS margin,
       ROUND(SUM(order_lines.qty * order_lines.net_unit_price), 2) AS revenue,
       ROUND(SUM(order_lines.qty * (order_lines.net_unit_price - order_lines.unit_cost)) / SUM(order_lines.qty * order_lines.net_unit_price) * 100, 1) AS margin_pct
FROM order_lines
JOIN products ON order_lines.product_id = products.product_id
GROUP BY category
ORDER BY margin_pct DESC;
-- Result: Bakery 21.6, Ambient 21.2, Fresh Produce 20.1, Frozen 15.4, Chilled & Dairy 11.3, Meat & Fish 7.1
-- in a real wholesale business with real costs, margin will always be lower than revenue.
-- meat and fish is concerning to me. it represents the second largest revenue source, however its margin percentage is by far the lowest.
-- Hypothesis (test in Level 5): low price (discounts, promotions) or high cost (supplier rises). Tables: cost_changes, price_changes, order_lines.discount_pct / promo_id.

-- =====================================================
-- Audit A1: AI query for "Margin % by category" (23 Nov 2026)
-- AI used ROUND(AVG((net_unit_price - unit_cost) / net_unit_price) * 100, 1)
-- Result: Bakery 23.2, Ambient 22.3, Fresh Produce 20.0, Frozen 16.3, Chilled & Dairy 12.0, Meat & Fish 7.8
-- Numbers inflated vs 2.3 (Fresh Produce lower); order the same here by luck.
-- Fix: my 2.3 query (sum first, then divide).
-- I caught it because I noticed that the quantity of sold goods was not factored into the AI equation at all. This meant that somewhere along the way, the units being sold was not being considered, resulting in an incorrect query from the LLM

-- =====================================================
-- 2.4 Top 10 products by gross margin £ vs top 10 by revenue (24–25 Nov 2026)
-- Prediction: lists partly the same (revenue drives margin £); Meat & Fish more in the revenue top 10.
-- Check: the full 72-row margin list (no LIMIT) sums to £1,080,907.89, same as 2.1, so the JOIN does not double count.

-- Top 10 by margin £
SELECT p.product_name,
       p.product_id,
       ROUND(SUM(ol.qty * (ol.net_unit_price - ol.unit_cost)), 2) AS margin_gbp
FROM products AS p
JOIN order_lines AS ol ON ol.product_id = p.product_id
GROUP BY p.product_id
ORDER BY margin_gbp DESC
LIMIT 10;
-- Result: Sea Salt 53,807; Avocados 52,481; Bloomer Loaf 44,267; Chickpeas 38,176; Balsamic 37,501;
--         French Fries 36,882; Lemons 33,371; Shallots 33,172; Coffee Beans 29,509; Duck Breast 28,906

-- Top 10 by revenue £
SELECT p.product_name,
       p.product_id,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue_gbp
FROM products AS p
JOIN order_lines AS ol ON ol.product_id = p.product_id
GROUP BY p.product_id
ORDER BY revenue_gbp DESC
LIMIT 10;
-- Result: Avocados 206,221; Duck Breast 196,520; Beef Mince 190,298; Sea Salt 186,162; Creme Fraiche 183,371;
--         Lemons 180,991; Vegetable Stock 177,819; French Fries 176,251; Bloomer Loaf 153,150; Sea Bass Fillet 147,352

-- My notes:
-- I grouped by product_id, not product_name: two products could share a name, an id is unique.
-- How many products are in both top 10s? I counted 6.
-- Which Meat & Fish products are in the revenue top 10? Duck Breast, Beef Mince, Sea Bass Fillet. My prediction was correct (only Duck Breast is in the margin top 10).
-- Sea Bass Fillet is a concern; it is a massive revenue driver, but it is leaking profit (margin -£4,347 for the year).
-- To test in Level 5: is Sea Bass a supplier cost rise, a discount, or a promotion problem?

-- =====================================================
-- 2B.1 Which customers placed more than 100 orders? (25 Nov 2026)
-- Prediction: first 75% (repeat B2B customers). Then I checked the average: 6,067 orders / 80 customers = about 76 per customer, so I changed it to about 50%.
-- In orders, one row = one order, so COUNT(*) per customer = number of orders.
SELECT customer_id, COUNT(*) AS order_count
FROM orders
GROUP BY customer_id
HAVING order_count > 100
ORDER BY order_count DESC;
-- Result: 12 customers (15%). Range for all 80: 25 to 143 orders.
-- Customers 22 and 33 have exactly 100, so "more than 100" (>) leaves them out.
-- 8 customers have 132-143 orders, then a drop to 113: possible key accounts (check in Level 3).
-- My notes:
-- My first guess was too high because I had not looked at the data myself. It was the data, even without a query, that allowed me to take a better guess.
-- First thought: the business relies on a handful of key accounts. Then I checked: the top 12 place 1,529 of 6,067 orders = 25.2%. The next 12 (98 to 86 orders) place 1,102 = 18.2%.
-- So 15% of customers place about 25% of orders. That is fairly balanced, not an 80/20 business.
-- Caveat: this is share of ORDERS, not revenue. A big customer could place many small orders. Check revenue share in Level 3 (needs a JOIN to order_lines).

-- =====================================================
-- 2B.2 Which products appear on fewer than 350 order lines? (26 Nov 2026)
-- In order_lines, one row = one order line, so COUNT(*) per product = lines per product.
SELECT p.product_id, p.product_name, COUNT(*) AS line_count
FROM products AS p
JOIN order_lines AS ol ON ol.product_id = p.product_id
GROUP BY p.product_id
HAVING line_count < 350
ORDER BY line_count;
-- Result: 2 products. Chorizo 1kg 313 lines; Dijon Mustard 1kg 334 lines.
-- (Tidied after the session: GROUP BY id not name; renamed order_count to line_count.)
-- Gut check: 34,461 order lines / 72 products = about 479 lines per product.
-- My notes:
-- Average 479 lines per product. Only 2 of 72 are below 350, so product demand is fairly even.
-- Chorizo and Dijon are the slowest sellers: check their margin before calling them a problem.

-- =====================================================
-- 2B.3 WHERE vs HAVING (27 Nov 2026)
-- Prediction: it would not break. Wrong.
SELECT customer_id, COUNT(*) AS order_count
FROM orders
WHERE COUNT(*) > 100
GROUP BY customer_id
ORDER BY order_count DESC;
-- Result: ERROR 1111 (HY000): Invalid use of group function
-- My notes:
-- There is a sort of BIDMAS element to SQL: it runs FROM → WHERE → GROUP BY → HAVING → SELECT → ORDER BY, not the order I write it.
-- I use HAVING to filter on group functions, such as COUNT, SUM or AVG.
-- I use WHERE to qualify rows before they go into groups, so before any groups are formed.
-- The query failed because I used WHERE on a group function (COUNT), and GROUP BY had not yet formed the groups for COUNT to count.
-- Fix: my 2B.1 query (HAVING after GROUP BY).

-- =====================================================
-- Audit A2: AI query for "Customers with more than 100 orders" (27–28 Nov 2026)
-- AI query: joined order_lines, then COUNT(*) > 100.
SELECT o.customer_id, COUNT(*) AS num_orders
FROM orders o
JOIN order_lines ol ON o.order_id = ol.order_id
GROUP BY o.customer_id
HAVING COUNT(*) > 100
ORDER BY num_orders DESC;
-- Result: all 80 customers pass (should be 12). The smallest num_orders looks like lines, because it is lines.
-- Why: a JOIN makes one row per match. Order 1 has 4 order lines, so it becomes 4 rows. COUNT(*) then counts order LINES, not orders.
-- Prediction before running: wrong result, more customers pass. Correct.

-- Fix 1: no JOIN to order_lines (my 2B.1 query). Joining customers is safe: each order has one customer, so no extra rows.
SELECT o.customer_id, COUNT(*) AS num_orders
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
GROUP BY o.customer_id
HAVING COUNT(*) > 100
ORDER BY num_orders DESC;
-- Result: 12 rows.

-- Fix 2: keep the JOIN, count each order only once with DISTINCT.
SELECT o.customer_id, COUNT(DISTINCT o.order_id) AS num_orders
FROM orders o
JOIN order_lines ol ON o.order_id = ol.order_id
GROUP BY o.customer_id
HAVING COUNT(DISTINCT o.order_id) > 100
ORDER BY num_orders DESC;
-- Result: 12 rows, same customers as 2B.1.

-- How I caught it:
-- I caught the bug by looking at the data. I looked at order_lines and realised that it was not suitable to solve the query the AI ran;
-- if it was to use the COUNT(*) function to find the customers above 100 orders, it would be better off using the orders and customers tables.
-- My first question was: is the JOIN needed at all?

-- =====================================================
-- 3.1 Revenue and margin % by customer segment (28–29 Nov 2026)
-- Path: order_lines → orders (order_id) → customers (customer_id). I wrote the path as comments first.
-- Hypotheses for the lowest margin: Pub & Bar (meat-heavy mix) or Contract Catering (professional buyers, volume discounts).
SELECT c.segment,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue,
       ROUND(SUM(ol.qty * (ol.net_unit_price - ol.unit_cost)), 2) AS margin,
       ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_lines AS ol ON ol.order_id = o.order_id
GROUP BY c.segment
ORDER BY margin_pct ASC;
-- Result: Contract Catering 12.34% (rev £1.94m); Hotel 12.49% (£0.82m); Fine Dining 17.15% (£2.09m);
--         Casual Dining 19.88% (£1.38m); Pub & Bar 20.40% (£0.34m); Cafe 21.25% (£0.17m)
-- Checks: revenue sums to £6,747,575.46 and margin to £1,080,907.89, same as 2.1.
-- Debugging: one attempt gave 1802.89% because I summed line-by-line ratios (the Audit A1 bug). Fixed to SUM / SUM.
-- My notes:
-- Contract Catering was lowest: my price hypothesis was right. Pub & Bar was 2nd highest: my mix guess was wrong.
-- It matters as a large section of my business is relatively low in profit efficiency. A large chunk of my business is vulnerable to changes in the business environment.
-- It matters more than Cafes, as Cafes do not contribute (relatively) meaningful revenue or margin to the business.
-- Hotel is the surprise (12.5%). Margin % is price vs cost, not volume. Test: agreed_discount by segment (price) and category mix by segment.

-- 3.1 follow-up: is it price? Average agreed discount by segment (29 Nov 2026)
-- Prediction: Contract Catering has the biggest discount (bigger bulk buyers). Correct.
SELECT segment, ROUND(AVG(agreed_discount) * 100, 1) AS avg_discount_pct
FROM customers
GROUP BY segment
ORDER BY avg_discount_pct DESC;
-- agreed_discount is stored as a fraction (0.151 = 15.1%), so multiply by 100 before ROUND.
-- Result: Contract Catering 15.1, Hotel 12.4, Fine Dining 8.7, Pub & Bar 5.9, Casual Dining 5.7, Cafe 3.0
-- Almost a mirror image of 3.1: higher discount = lower margin %. Hotel's low margin is a price story.
-- My notes:
-- Discounts are hurting the margins of the business. However, that does not necessarily mean that discounting is the wrong play.
-- If discounting means stickier demand and longer contracts, the business could end up more profitable in the long run.
-- To test: do high-discount customers order more often or stay longer (account_opened)?

-- =====================================================
-- 3.2 step 1: 5 lowest-margin customers (30 Nov 2026)
-- Gut check: most will come from Contract Catering and Hotel (the two lowest segments in 3.1).
-- Method: copied the working 3.1 query and changed SELECT, GROUP BY and added LIMIT.
SELECT c.customer_id, c.customer_name, c.segment,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue,
       ROUND(SUM(ol.qty * (ol.net_unit_price - ol.unit_cost)), 2) AS margin,
       ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_lines AS ol ON ol.order_id = o.order_id
GROUP BY c.customer_id
ORDER BY margin_pct ASC
LIMIT 5;
-- Result: 23 Velvet Dining Room (Hotel) 1.48%; 61 Iron Social (CC) 7.90%; 41 Juniper Canteen (Pub & Bar) 9.16%;
--         25 Fig Tavern (CC) 10.93%; 58 Golden Brasserie (Hotel) 11.18%
-- Debugging: retyped from memory, lost the SUMs and added an extra ")" on line 2 (error 1064 near ') AS revenue').
-- GROUP BY customer_name failed (1055); GROUP BY customer_id worked: the id is the key, so name and segment follow from it.
-- My notes:
-- My theory was near correct; 4/5 came from the Hotel and Contract Catering segments.
-- The Pub & Bar customer is likely an edge case: the segment average is over 20%, double what they give.
-- Revenue and margin contribution are low compared with their segment averages.
-- Step 2 (next): compare each one's agreed_discount with the segment average before deciding if a customer is worth keeping.

-- =====================================================
-- 3.2 step 2: are the 5 lowest-margin customers over-discounted? (1 Dec 2026)
-- Gut check: 5/5 above their segment average discount. Correct.
-- Method: went back to the step 1 query and added one column. Did not retype.
SELECT c.customer_id, c.customer_name, c.agreed_discount * 100 AS agreed_discount_pct, c.segment,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue,
       ROUND(SUM(ol.qty * (ol.net_unit_price - ol.unit_cost)), 2) AS margin,
       ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_lines AS ol ON ol.order_id = o.order_id
GROUP BY c.customer_id
ORDER BY margin_pct ASC
LIMIT 5;
-- Result: Velvet Dining Room 22.0%; Iron Social 17.0%; Juniper Canteen 16.0%; Fig Tavern 16.7%; Golden Brasserie 12.8%
-- Debugging: SUM(c.agreed_discount * 100) gave 12,606 for Velvet = 22% added once per order line (573 lines). The JOIN trap again: the discount is one value per customer, so no SUM.
-- Discount gap (customer - segment avg) vs margin shortfall (segment margin % - customer margin %):
--   Velvet Dining Room (Hotel)   gap 9.6   shortfall 11.01   extra 1.41
--   Juniper Canteen (Pub & Bar)  gap 10.1  shortfall 11.24   extra 1.14
--   Fig Tavern (CC)              gap 1.6   shortfall 1.41    extra -0.19
--   Golden Brasserie (Hotel)     gap 0.4   shortfall 1.31    extra 0.91
--   Iron Social (CC)             gap 1.9   shortfall 4.44    extra 2.54
-- My notes:
-- All 5 get a bigger discount than their segment average.
-- Velvet Dining Room and Juniper Canteen are no longer mysteries: the discount explains them (a discount cuts margin % by a little more than its own points).
-- Iron Social's margin is 4.44 points below its segment. Its extra discount explains only 1.9 points of that.
-- The other 2.54 points come from something else, probably down to product mix and/or contract terms. To test: category mix for customer 61.
-- First conclusion was wrong: I compared the shortfall with 0, not with the discount gap.

-- 3.2 step 2b: first subquery (in progress). Step 1 tested on its own:
SELECT ROUND(AVG(agreed_discount) * 100, 1)
FROM customers
WHERE segment = 'Hotel';
-- Result: 12.4 (matches 29 Nov). Next: put it in brackets as a column, linked with c2.segment = c.segment.
-- Step 2b attempt (1 Dec, 14:58): put the subquery inside the one-number query. It ran (12.4 and 15.1), but it hard-codes the segment.
-- Next: put it in the 2a customer query, and replace the fixed segment name with the outer row's segment.

-- =====================================================
-- 3.2 step 2b + 2c: segment average and gap in the same query (2 Dec 2026)
-- Question: can one query show each customer's discount next to their segment's average discount, and the gap?
-- Expect: 5 rows. Hotel rows 12.4, CC rows 15.1, Pub & Bar 5.9. Gap 9.6, 1.9, 10.1, 1.6, 0.4.
SELECT c.customer_id, c.customer_name, c.agreed_discount * 100 AS agreed_discount_pct, c.segment,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue,
       ROUND(SUM(ol.qty * (ol.net_unit_price - ol.unit_cost)), 2) AS margin,
       ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct,
       (SELECT ROUND(AVG(c2.agreed_discount) * 100, 1)
        FROM customers AS c2
        WHERE c2.segment = c.segment) AS seg_avg_discount_pct,
       c.agreed_discount * 100 - (SELECT ROUND(AVG(c2.agreed_discount) * 100, 1)
                                  FROM customers AS c2
                                  WHERE c2.segment = c.segment) AS discount_gap
FROM customers AS c
JOIN orders AS o ON o.customer_id = c.customer_id
JOIN order_lines AS ol ON ol.order_id = o.order_id
GROUP BY c.customer_id
ORDER BY margin_pct ASC
LIMIT 5;
-- Result: seg avg 12.4 / 15.1 / 5.9 / 15.1 / 12.4; gap 9.6, 1.9, 10.1, 1.6, 0.4. Same as my calculations by hand on 1 Dec.
-- How the subquery works: c2.segment = c.segment links the inner copy (c2) to each outer row (c), so it runs once per row.
-- Debugging: c2 only exists inside its brackets (error 1054 outside them), so the gap column repeats the whole subquery.
--            No SUM on the discount (one value per customer). No spaces in AS names. A ';' inside brackets ends the query early.
-- My notes:
-- Now SQL does the lookup and the subtraction. Remove LIMIT 5 to check all 80 customers the same way, and it re-runs on new data.

-- =====================================================
-- 3.3 step 1: revenue by supplier (3 Dec 2026)
-- Business question: how much of our revenue depends on each supplier?
-- Expect: 12 rows (12 suppliers); revenue adds to 6,747,575.46 (checked with SUM on order_lines); share adds to 100%.
-- Gut check: biggest supplier about 15% (12 equal suppliers would be 8.3% each).
-- Path: order_lines -> products (product_id) -> suppliers (supplier_id). No orders table: no customer or date needed.
SELECT s.supplier_name,
       ROUND(SUM(ol.qty * ol.net_unit_price), 2) AS revenue
FROM order_lines AS ol
JOIN products AS p ON p.product_id = ol.product_id
JOIN suppliers AS s ON s.supplier_id = p.supplier_id
GROUP BY s.supplier_id
ORDER BY revenue DESC;
-- Result: Summit Imports 1,126,083.19 (top); Coastline Seafood 891,199.57; Atlas Frozen Foods 793,233.12; ... Greenfield Growers 175,681.31 (bottom). 12 rows.
-- Debugging: first tried to link suppliers to products on category. Wrong: 3 suppliers share Fresh Produce, so sales would count 3 times. Join on the id.
-- I thought the "attribution" had to go in the SELECT formula. It doesn't: GROUP BY does it (SUM runs once per supplier).
-- Next: step 2, share % = revenue / grand total (subquery that runs once, no link).

-- =====================================================
-- 3.3 step 2: revenue share by supplier (4 Dec 2026)
-- Business question: what % of our revenue depends on each supplier?
-- Expect: 12 rows, shares add to about 100, top near my 15% gut check.
-- The room (subquery) has no WHERE, so it uses all rows and gives the same grand total on every row. It has its own short name (ol2).
SELECT s.supplier_name,
       ROUND(SUM(ol.qty * ol.net_unit_price) * 100
             / (SELECT SUM(ol2.qty * ol2.net_unit_price) FROM order_lines AS ol2), 2) AS attributed_revenue_pct
FROM suppliers AS s
JOIN products AS p ON p.supplier_id = s.supplier_id
JOIN order_lines AS ol ON ol.product_id = p.product_id
GROUP BY s.supplier_id
ORDER BY attributed_revenue_pct DESC;
-- Result: Summit Imports 16.69; Coastline Seafood 13.21; Atlas Frozen Foods 11.76; Ridgeway Farms 10.10; Northvale Dairy 9.98;
--         Continental Pantry 7.43; Thistle & Co 6.92; Orchard Lane Produce 5.87; Kestrel Meats 5.74; Harrow Mills 5.23;
--         Bellmont Bakery 4.49; Greenfield Growers 2.60. Sum 100.02 (rounding).
-- Gut check 15% for the top supplier: close (16.69%).
-- Debugging: stray ';' in "AS; ol" left the rest in MySQL's memory (-> prompt). ROUND first went around the total inside the
--            subquery (no change to the result), then got brackets wrong. Fixed myself: ROUND( whole share , 2 ).
-- Linked vs not linked: 3.2's room had WHERE c2.segment = c.segment (a different answer per row). This room has no WHERE (one answer for all rows).
-- My notes:
-- The top 3 suppliers (25% of suppliers) carry 41.66% of revenue. An even split would be 25%, so this is moderately concentrated.
-- Summit Imports alone is 16.69%, about 2x an even share (8.3%).
-- A share is only half of the risk (a reliability test is the other half). Next: compare the top 3 suppliers' revenue with their lead time
-- and missed sales, to see if the business has supplier risk where it matters most (Level 4).

-- =====================================================
-- 4.1 Total estimated lost revenue from missed sales (5 Dec 2026)
-- Business question: how much revenue did we lose because we could not supply the products?
-- Explored first: DESCRIBE missed_sales; SELECT * ... LIMIT 5. One row = one product line on an order that was not (fully) supplied. 2,678 rows.
-- Gut check: about 5% of actual revenue.
SELECT SUM(est_lost_revenue) AS total_lost_revenue
FROM missed_sales;
-- Result: 530,573.14 = 7.86% of actual revenue (6,747,575.46). About 1.6x my guess. No WHERE: the question asks for ALL missed sales.

-- 4.1 follow-up: split by reason
SELECT SUM(est_lost_revenue) AS total_lost_revenue, reason
FROM missed_sales
GROUP BY reason
ORDER BY total_lost_revenue DESC;
-- Result: Supplier short 269,143.50; Quality reject 141,480.12; Late delivery 119,949.52. Check: adds to 530,573.14.
-- Debugging: ORDER BY est_lost_revenue failed (1055): after GROUP BY there are many raw values per group. Sort by the total's AS name.
-- My notes:
-- Losing 7.86% of revenue to missed sales is a problem for the business.
-- 3.3 follow-up: next, which suppliers cause the lost revenue, and do the top 3 suppliers have long lead times? (4.2)

-- =====================================================
-- 4.2 Which supplier causes the most lost revenue, and what is its lead time? (6 Dec 2026)
-- Path: missed_sales -> products (product_id) -> suppliers (supplier_id).
-- Expect: 12 rows, adds to 530,573.14 (4.1). Gut check: the top loser is in my 3.3 top 3 (yes: same top 3).
SELECT s.supplier_name,
       SUM(ms.est_lost_revenue) AS est_lost_revenue,
       s.lead_time_days
FROM suppliers AS s
JOIN products AS p ON p.supplier_id = s.supplier_id
JOIN missed_sales AS ms ON ms.product_id = p.product_id
GROUP BY s.supplier_id
ORDER BY est_lost_revenue DESC;
-- Result: Summit Imports 223,809.53 (14 days); Coastline Seafood 117,118.78 (2); Atlas Frozen Foods 52,497.03 (5); ...
--         Greenfield Growers 5,651.19 (1). 12 rows, adds to 530,573.14.
-- Debugging: first attempt summed order_lines (actual revenue) = answered 3.3 again. The question was LOST revenue (missed_sales).
--            Then: no SUM (1055) and ORDER BY the raw column; fixed with SUM(...) AS and ORDER BY the AS name.
-- My notes:
-- Summit Imports causes 42.18% of all lost revenue but carries only 16.69% of actual revenue (about 2.5x).
-- Its lead time (14 days) is double the next highest (Continental Pantry, 7 days).
-- Recommendation: reduce order volume with Summit and move it to suppliers with shorter lead times and fewer missed sales
-- who can take the extra load, ideally an existing supplier, as there is already a relationship.
-- To check before acting: Summit's lost revenue by reason; which suppliers sell the same products/category; Coastline (2-day lead time but 2nd).

-- =====================================================
-- 4.3 Lost revenue as % of each supplier's own revenue (7-8 Dec 2026)
-- Business question: for each supplier, what % of its own revenue do we lose? Is the worst in £ also the worst in %?
-- Gut check: Summit worst in % (yes); Coastline moves down (no: still 2nd).
-- Two different tables (missed_sales and order_lines): joining both in one query would multiply rows (fan-out).
-- So actual revenue comes from a LINKED subquery (room) per supplier. It is repeated in the % column (an AS name can't be reused).
SELECT s.supplier_name,
       SUM(ms.est_lost_revenue) AS est_lost_revenue,
       s.lead_time_days,
       (SELECT SUM(ol.qty * ol.net_unit_price)
        FROM order_lines AS ol
        JOIN products AS p2 ON p2.product_id = ol.product_id
        WHERE p2.supplier_id = p.supplier_id) AS actual_revenue,
       ROUND(100 * SUM(ms.est_lost_revenue) /
             (SELECT SUM(ol.qty * ol.net_unit_price)
              FROM order_lines AS ol
              JOIN products AS p2 ON p2.product_id = ol.product_id
              WHERE p2.supplier_id = p.supplier_id), 2) AS loss_rate_pct
FROM suppliers AS s
JOIN products AS p ON p.supplier_id = s.supplier_id
JOIN missed_sales AS ms ON ms.product_id = p.product_id
GROUP BY s.supplier_id
ORDER BY loss_rate_pct DESC;
-- Result: Summit Imports 19.88; Coastline Seafood 13.14; Atlas Frozen Foods 6.62; Bellmont Bakery 6.04; Kestrel Meats 5.85; ...
--         Orchard Lane Produce 1.64. actual_revenue matches 3.3 (Summit 1,126,083.19).
-- Debugging: first link was p2.supplier_id = p2.supplier_id (always true = grand total). It must point OUTSIDE the room.
--            When adding ROUND I retyped the column and lost the lost-revenue part: the shape check passed but the values were wrong.
--            Fixed by going back to the save point and making one change. Shape check AND value check.
-- My notes:
-- Summit is the worst in £ and %.
-- Surprise: Bellmont Bakery has a 1-day lead time but quite a lot of missed sales (4th in %, 8th in £). Next: investigate the reason for its missed sales.

-- =====================================================
-- 4.4 Do missed sales go up in December? (8 Dec 2026)
-- Business question: is our supply worse in the busy season?
-- missed_sales -> orders (order_id): each missed row belongs to one order = one date, so no fan-out.
-- Gut check: December highest, about 1.3x the monthly average (like revenue in 2.2).
SELECT SUM(ms.est_lost_revenue) AS lost_revenue,
       100 * SUM(ms.qty_missed) / SUM(ms.qty_requested) AS qty_missed_pct,
       DATE_FORMAT(o.order_date, '%Y-%m') AS month
FROM missed_sales AS ms
JOIN orders AS o ON o.order_id = ms.order_id
GROUP BY month
ORDER BY lost_revenue DESC;
-- Result: 2025-12 82,072.96 (highest); 2026-04 55,066.01; 2026-07 47,532.03; ... 2026-01 30,115.75 (lowest). 12 rows, adds to 530,573.14.
-- Monthly average = 530,573.14 / 12 = 44,214.43. December = 1.86x the average (more than my 1.3x guess).
-- Debugging: naming the month AS order_date clashed with the real column (GROUP BY looks at real columns first). Renamed AS month.
-- qty_missed_pct is 86-92% because qty_requested here covers only lines that HAD a miss: it shows how bad a miss is, not the overall miss rate.
-- My notes:
-- December lost 82,072.96 of 725,501.24 revenue = 11.31%, against 7.86% for the full year.
-- December is less efficient at delivery fulfilment than the annual average: supply gets worse in the peak, not only bigger.

-- =====================================================
-- 5.1 Which category had the most supplier cost increases? Average pct_change? (9 Dec 2026)
-- Explored cost_changes: one row = one cost change for one product (old_cost, new_cost, pct_change as a fraction). No category: JOIN products.
-- Gut check: Meat & Fish will NOT have the most.
-- First run (all changes, increases AND decreases): Chilled & Dairy 24 changes (avg 9.23%), Fresh Produce 18, Ambient 17, Meat & Fish 14, Frozen 12, Bakery 9. Sum 94 = all rows.
-- My own fix list: count only increases (pct_change > 0); x100 and ROUND the average.
SELECT p.category,
       COUNT(*) AS cost_increase_count,
       ROUND(100 * AVG(cc.pct_change), 2) AS avg_cost_increase
FROM products AS p
JOIN cost_changes AS cc ON p.product_id = cc.product_id
WHERE cc.pct_change > 0
GROUP BY p.category
ORDER BY cost_increase_count DESC
LIMIT 1;
-- Result: Chilled & Dairy, 22 cost increases, average +10.41% each. Gut check (not Meat & Fish) was right.
-- All 6 (no LIMIT, 10 Dec): Chilled & Dairy 22 (avg +10.41%); Fresh Produce 16 (+6.65%); Meat & Fish 11 (+6.50%); Ambient 11 (+8.18%);
--   Frozen 9 (+8.20%); Bakery 8 (+7.56%). 77 increases of 94 changes.
-- My notes: Chilled & Dairy is far ahead: nearly 1.4x the next category's count (16) and the biggest average increase (+10.41%).
-- WHERE pct_change > 0 filters single rows BEFORE GROUP BY. HAVING would filter whole groups after it. Chilled & Dairy margin was only 11.3% in 2.3: is this the margin squeeze? (5.2)

-- =====================================================
-- 5.2 step 1: Chilled & Dairy margin % by month (10 Dec 2026)
-- Business question: did Chilled & Dairy's margin % fall during the year? When did it start?
-- Gut check: September (lower demand for chilled products). Challenge: demand moves margin £, not margin %.
-- Expect: 12 rows, in month order, averaging around 11.3% (2.3).
SELECT ROUND(SUM(ol.qty * 100 * (ol.net_unit_price - ol.unit_cost)) / SUM(ol.qty * ol.net_unit_price), 2) AS margin_pct,
       DATE_FORMAT(o.order_date, '%Y-%m') AS month
FROM order_lines AS ol
JOIN products AS p ON p.product_id = ol.product_id
JOIN orders AS o ON o.order_id = ol.order_id
WHERE p.category = 'Chilled & Dairy'
GROUP BY month
ORDER BY month;
-- Result: Nov-25 14.64; Dec 13.22; Jan 12.73; Feb 13.98; Mar 15.16; Apr 15.03; May 10.64; Jun 12.01; Jul 10.88;
--         Aug 7.84; Sep 5.63; Oct 5.72.
-- Whole business by month (same query, no WHERE): 17.22 ... Apr 17.22, May 15.59, Aug 13.85, Sep 14.04, Oct 14.30.
-- Debugging: HAVING p.category failed (a month group has no single category): the category filter is about single rows = WHERE.
--            WHERE before the JOINs failed (1064): WHERE comes after all JOINs. Then I dropped the WHERE and got the whole
--            business (about 16%): the value check (expected about 11.3%) caught it.
-- My notes:
-- Yes, the margin fell. The drop starts in May (15.03 -> 10.64) and gets worse from August; by Sep-Oct it is about 5.7%, a third of the March level.
-- Next (step 2): look in cost_changes for Chilled & Dairy products around May, then check if price_changes kept up.

-- =====================================================
-- 5.2 step 2: the cause. Chilled & Dairy cost changes and price changes by date (11 Dec 2026)
-- Business question: did supplier cost increases cause the squeeze, and did our prices keep up?
-- Expect: 24 cost-change rows (all Chilled & Dairy changes in 5.1).
SELECT p.product_name, cc.effective_date, ROUND(100 * cc.pct_change, 2) AS pct_change
FROM products AS p
JOIN cost_changes AS cc ON cc.product_id = p.product_id
WHERE p.category = 'Chilled & Dairy'
ORDER BY cc.effective_date ASC;
-- Result: 24 rows. Two waves: 21 Apr - 14 May (6 increases, +10% to +14%) and 13 Jul - 9 Sep (11 increases, up to +16.82%).
-- Each wave comes just before a margin drop (May, then Aug-Oct).
-- Note: DESC = newest first, ASC = oldest first. effective_date is a real date: no DATE_FORMAT needed to sort it.

-- price_changes has no pct column: I worked it out from old and new list price.
SELECT p.product_name, pc.effective_date,
       ROUND(100 * (pc.new_list_price - pc.old_list_price) / pc.old_list_price, 2) AS pct_change
FROM products AS p
JOIN price_changes AS pc ON pc.product_id = p.product_id
WHERE p.category = 'Chilled & Dairy'
ORDER BY pc.effective_date ASC;
-- Result: 12 price changes vs 22 cost increases. Burrata (+11.67% May, +15.57% Sep), Mascarpone, Whole Milk, Mozzarella, Butter:
-- cost up, no price change at all. Greek Yoghurt: cost +10.46% on 29 Apr, price +9.83% on 2 Jun (about 5 weeks late).
-- My notes:
-- There were far more cost increases than price increases (22 vs 12). Price struggles to keep up with cost.
-- The answer depends on the elasticity of their supply and demand. Two options: reduce cost volatility by negotiating longer-term
-- deals with suppliers, or raise prices to protect the margin. The choice depends on (a) negotiating power and supplier relationships
-- and (b) how loyal customers stay after price rises. If they need an answer now: raise prices in line with costs and see what happens.

-- =====================================================
-- 5.3 Pass-through lag: days from a cost increase to the next price change (12-13 Dec 2026)
-- Business question: when a supplier raises a cost, how many days pass before we raise our price?
-- New tool: DATEDIFF(later_date, earlier_date) = days between two dates.
-- I spotted it myself: product_id repeats in BOTH tables, so this join is many-to-many ("joins aren't safe here").
-- Step 1: look at the raw pairs first (no GROUP BY).
SELECT DATEDIFF(pc.effective_date, cc.effective_date) AS days_passed,
       p.product_name, cc.effective_date, pc.effective_date
FROM price_changes AS pc
JOIN cost_changes AS cc ON cc.product_id = pc.product_id
JOIN products AS p ON p.product_id = cc.product_id
WHERE cc.pct_change > 0 AND DATEDIFF(pc.effective_date, cc.effective_date) > 0
ORDER BY p.product_name;
-- Result: 56 pairs. Greek Yoghurt 34 days (check passed). But some pairs are not real responses:
-- Greek Yoghurt 29 Apr -> 21 Sep (145 days) answers the August cost rise; Parmesan 293 days. They push the average up.
-- Step 2: keep only the FIRST price change after each cost increase (smallest gap per cost change).
SELECT MIN(DATEDIFF(pc.effective_date, cc.effective_date)) AS days_passed,
       p.product_name, cc.effective_date
FROM price_changes AS pc
JOIN cost_changes AS cc ON cc.product_id = pc.product_id
JOIN products AS p ON p.product_id = cc.product_id
WHERE cc.pct_change > 0 AND DATEDIFF(pc.effective_date, cc.effective_date) > 0
GROUP BY cc.change_id, p.product_name, cc.effective_date
ORDER BY p.product_name;
-- Result: 47 rows (one per cost increase that was followed by a price change). Greek Yoghurt 34 and 39; Parmesan 37 and 79.
-- Debugging: comma before FROM (1064).
-- Step 3 (13 Dec): one average over the 47 rows. New idea: a subquery in FROM (the room gives back a whole table, which needs a name).
-- Target shape: 1 row, 1 number.
SELECT ROUND(AVG(days_passed), 1) AS avg_days_to_reprice
FROM (SELECT MIN(DATEDIFF(pc.effective_date, cc.effective_date)) AS days_passed,
             p.product_name, cc.effective_date
      FROM price_changes AS pc
      JOIN cost_changes AS cc ON cc.product_id = pc.product_id
      JOIN products AS p ON p.product_id = cc.product_id
      WHERE cc.pct_change > 0 AND DATEDIFF(pc.effective_date, cc.effective_date) > 0
      GROUP BY cc.change_id, p.product_name, cc.effective_date
     ) AS first_response;
-- Result: 58.1 days.
-- Debugging: AS AS; used pc outside the room (only exists inside); no name for the room's table (1248); averaged the TABLE name
--            instead of the column; put inner columns in the outer SELECT; comma before FROM.
-- Only 47 of 77 cost increases were ever followed by a price change: about 30 never passed on at all (inner JOIN hides them).
-- My notes:
-- This was tough.
-- 58.1 days is the average time it took for price to respond to cost increases (only cost increases, not decreases or unrelated price changes).
-- Next I would check whether the price delay is a bureaucratic issue (e.g. fixed review dates), or whether there are price research lead times to consider.

-- =====================================================
-- 5.4 Promotions: did the extra volume make up for the lower price? (14 Dec 2026)
-- Explored promotions: one row = one promotion for one product (start_date, end_date, promo_discount).
-- Product 57 (Sea Salt 5kg) had two November promotions: 20% and 10%.
-- New keywords: IS NULL / IS NOT NULL (promo_id is NULL on normal lines; you can't write = NULL).
-- Gut checks: volume +15% (actual +44%); margin per line higher on promotion (actual: lower).
SELECT AVG(qty) AS avg_qty,
       ROUND(AVG(qty * net_unit_price), 2) AS avg_line_revenue,
       ROUND(AVG(qty * (net_unit_price - unit_cost)), 2) AS avg_line_margin
FROM order_lines
WHERE product_id = 57 AND promo_id IS NOT NULL;
-- Promotion lines: qty 5.76; revenue 546.75; margin 81.04
SELECT AVG(qty) AS avg_qty,
       ROUND(AVG(qty * net_unit_price), 2) AS avg_line_revenue,
       ROUND(AVG(qty * (net_unit_price - unit_cost)), 2) AS avg_line_margin
FROM order_lines
WHERE product_id = 57 AND promo_id IS NULL;
-- Normal lines: qty 4.01; revenue 468.30; margin 142.43
-- Promotion vs normal: qty +44%, revenue +17%, margin £ -43% per line.
-- TL;DR: the size of the discount can work against revenue and therefore reduce the margin £.
-- Cautions: one product only; customers may stock up (sales taken from later weeks).
-- My notes:
-- Did the extra volume make up for the lower price? Short answer: no. Margin is what matters to a profit-maximising business.
-- But some businesses need revenue more than margin in the short term (e.g. surviving a black swan event like COVID or a recession).
-- Product 57 may also act like a loss leader (still profitable): its role may be to bring customers in and open up sales of higher-margin products.
-- Advice: a profit-maximising business should stop discounting product 57. A revenue-maximising business can keep discounting,
-- but should consider a smaller discount to keep revenue up without hurting margin too badly.
-- To test: 10% vs 20% promotion for product 57 (both exist); do promotion orders contain more other, higher-margin products (loss-leader idea)?

-- =====================================================
-- 5.5 Recommendation for the Head of Procurement (15-16 Dec 2026)
-- Shape for each bullet: finding (one number) -> action -> effect.
-- Draft 1 (Summit): Summit Imports causes 42% of lost revenue on only 17% of sales, with a 14-day lead time (2x the next slowest)
--   -> move volume to existing suppliers with shorter lead times -> cut a large part of supply-side lost revenue (ceiling about £224k a year)
--   and improve lead times. Risk: Summit carries £1.13m of revenue, so use existing partners with spare capacity.
-- Draft 2 (Chilled & Dairy): 22 cost increases vs 12 price changes; margin fell from 15.0% to 5.7%; prices follow costs after 58.1 days on average.
--   -> negotiate longer-term deals with Chilled & Dairy suppliers (procurement lever); raise prices in line with costs as the back-up
--   -> protect margin %.
-- Bullet 3 (quality, 16 Dec): which suppliers cause quality-reject losses?
SELECT s.supplier_name,
       SUM(ms.est_lost_revenue) AS est_lost_revenue,
       s.lead_time_days
FROM suppliers AS s
JOIN products AS p ON p.supplier_id = s.supplier_id
JOIN missed_sales AS ms ON ms.product_id = p.product_id
WHERE ms.reason = 'Quality reject'
GROUP BY s.supplier_id
ORDER BY est_lost_revenue DESC;
-- Result: Summit Imports 62,253.81 (44%); Coastline Seafood 26,279.91; Atlas Frozen Foods 13,294.68; ... Orchard Lane 947.82. Adds to 141,480.12.
-- Bullet 3: Quality rejects cost £141k of lost revenue, and 44% of it traces to Summit Imports. I recommend a clause in supplier contracts
--   whereby lost revenue attributable to quality rejections is passed on to suppliers. This will push suppliers to improve quality
--   and help recover some of the £141k lost.
-- 5.5 DONE (16 Dec). Level 5 complete.
