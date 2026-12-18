-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 08 · Window functions
-- MAGIC
-- MAGIC **What you will learn:** how to compute a value from a group of rows while keeping every row; how
-- MAGIC to number and rank rows, with and without ties; how to look at the previous and next row; how to
-- MAGIC build running totals and moving averages with a window frame; and how to keep the top rows per group
-- MAGIC with `QUALIFY`.
-- MAGIC
-- MAGIC ![Module 08 overview: Keep every row; Rank; Look around a row; Running totals; Top rows per group](../images/08_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Window basics
-- MAGIC
-- MAGIC **Concept.** `GROUP BY` collapses each group into one row. A **window function** computes a value
-- MAGIC over a group of rows, its **window**, but keeps every row and writes the value next to it. `OVER (...)`
-- MAGIC makes a function a window function: `PARTITION BY` splits the rows into groups, and `ORDER BY` sorts
-- MAGIC the rows inside each group.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT columns,
-- MAGIC        function(...) OVER (PARTITION BY column ORDER BY column) AS name
-- MAGIC FROM table_name;
-- MAGIC ```
-- MAGIC
-- MAGIC ![GROUP BY customer_id turns the six orders of customers 2 and 4 into two rows; count(*) OVER (PARTITION BY customer_id) keeps all six rows and writes 4 or 2 next to each](../images/08_group_vs_window.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the orders of customers **2 and 4**.

-- COMMAND ----------

SELECT *
FROM orders
WHERE customer_id IN (2, 4)
ORDER BY customer_id, order_date;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the orders of customers **2 and 4**, one row per customer, as `orders`.

-- COMMAND ----------

SELECT customer_id,
       count(*) AS orders
FROM orders
WHERE customer_id IN (2, 4)
GROUP BY customer_id
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Now keep every order and write the customer's number of orders next to it. How many rows?
-- MAGIC
-- MAGIC **Task:** For the orders of customers **2 and 4**, show the order number, customer and date, the
-- MAGIC customer's number of orders as `customer_orders` (a window split by customer, with `PARTITION BY`),
-- MAGIC and the number of rows in the whole result as `all_rows` (an empty `OVER ()`).

-- COMMAND ----------

SELECT order_id,
       customer_id,
       order_date,
       count(*) OVER (PARTITION BY customer_id) AS customer_orders,
       count(*) OVER () AS all_rows
FROM orders
WHERE customer_id IN (2, 4)
ORDER BY customer_id, order_date;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Six rows, one per order. Ben's (2) four rows all say 4, Dara's (4) two rows say 2. `OVER ()` with
-- MAGIC nothing inside makes the whole result one window: 6.
-- MAGIC
-- MAGIC ![row_number() OVER (PARTITION BY customer_id ORDER BY order_date) numbers Ben's orders 1 to 4 and starts again at 1 for Dara](../images/08_partition_order.png)
-- MAGIC
-- MAGIC **Task:** For the orders of customers **2 and 4**, number each customer's orders from the first to the
-- MAGIC latest as `order_number`, with `row_number`.

-- COMMAND ----------

SELECT order_id,
       customer_id,
       order_date,
       row_number() OVER (PARTITION BY customer_id ORDER BY order_date) AS order_number
FROM orders
WHERE customer_id IN (2, 4)
ORDER BY customer_id, order_date;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The numbering starts again at 1 for each customer. The `ORDER BY` inside `OVER` decides the order of
-- MAGIC the numbering; the `ORDER BY` at the end only sorts the output.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. Ranking: ROW_NUMBER, RANK, DENSE_RANK and NTILE
-- MAGIC
-- MAGIC **Concept.** The three ranking functions differ only on ties. `row_number` gives every row its own
-- MAGIC number; `rank` gives tied rows the same rank and then skips (1, 2, 3, 3, 5); `dense_rank` gives tied
-- MAGIC rows the same rank without gaps (1, 2, 3, 3, 4).
-- MAGIC
-- MAGIC ![The 7 customers with the most orders: customers 23 and 35 both have 15 orders. row_number gives 3 and 4, rank 3 and 3 then 5, dense_rank 3 and 3 then 4](../images/08_ranking_ties.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Rank the customers by their number of orders, most first, leaving out the guest orders:
-- MAGIC with `row_number` as `row_num` (ties broken by the lower customer number), with `rank` as `rnk` and
-- MAGIC with `dense_rank` as `dense_rnk`. Show the first 7 rows.

-- COMMAND ----------

WITH customer_orders AS (
  SELECT customer_id,
         count(*) AS orders
  FROM orders
  WHERE customer_id IS NOT NULL
  GROUP BY customer_id
)
SELECT customer_id,
       orders,
       row_number() OVER (ORDER BY orders DESC, customer_id) AS row_num,
       rank() OVER (ORDER BY orders DESC) AS rnk,
       dense_rank() OVER (ORDER BY orders DESC) AS dense_rnk
FROM customer_orders
ORDER BY orders DESC, customer_id
LIMIT 7;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Customers 23 and 35 both placed 15 orders. `rank` gives both 3, and the next customer gets 5;
-- MAGIC `dense_rank` gives the next customer 4. Customers 5 and 37 tie again at 12.
-- MAGIC
-- MAGIC **Common mistake.** `row_number` on ties without a tiebreaker. With only `ORDER BY orders DESC`,
-- MAGIC which of customers 23 and 35 gets 3 can change from one run to the next. Add a column that makes the
-- MAGIC order unique, here `customer_id`.
-- MAGIC
-- MAGIC **Task:** Split the products into 4 price groups with `ntile`, most expensive first, as `price_group`.

-- COMMAND ----------

SELECT product_id,
       product_name,
       unit_price,
       ntile(4) OVER (ORDER BY unit_price DESC) AS price_group
FROM products
ORDER BY unit_price DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 20 products in 4 groups: 5 in each. Group 1 holds the five most expensive.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. LAG and LEAD
-- MAGIC
-- MAGIC **Concept.** `lag(column)` returns the value from the previous row of the window, `lead(column)` from
-- MAGIC the next row. The first row has no previous row, so its `lag` is `NULL`; the last row's `lead` is
-- MAGIC `NULL`.
-- MAGIC
-- MAGIC ![For Ben's four orders and Dara's two: lag gives the previous order date, lead the next; days_since is the gap, NULL on each customer's first order](../images/08_lag_lead.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For the orders of customers **2 and 4**, show each order's date, the date of the
-- MAGIC customer's previous order as `previous_order` with `lag`, the date of the next order as `next_order`
-- MAGIC with `lead`, and the days since the previous order as `days_since`.

-- COMMAND ----------

SELECT order_id,
       customer_id,
       order_date,
       lag(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS previous_order,
       lead(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS next_order,
       datediff(order_date,
                lag(order_date) OVER (PARTITION BY customer_id ORDER BY order_date)) AS days_since
FROM orders
WHERE customer_id IN (2, 4)
ORDER BY customer_id, order_date;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Ben waited 225 days between his first and second orders, then about 10 weeks each time.
-- MAGIC `PARTITION BY customer_id` stops `lag` from reaching into another customer's orders: Dara's first
-- MAGIC order gets `NULL`, not Ben's last date.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. FIRST_VALUE and LAST_VALUE
-- MAGIC
-- MAGIC **Concept.** `first_value(column)` returns the value from the first row of the window,
-- MAGIC `last_value(column)` from the last row.
-- MAGIC
-- MAGIC ![first_value(order_date) gives each customer's first order date on every row; last_value(order_date) only repeats each row's own date](../images/08_first_last.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Ben's last order was on 2026-03-20. What will `last_value` show on his first row?
-- MAGIC
-- MAGIC **Task:** For the orders of customers **2 and 4**, show the date of the customer's first order as
-- MAGIC `first_order` with `first_value`, and of the last order as `last_order` with `last_value`.

-- COMMAND ----------

SELECT order_id,
       customer_id,
       order_date,
       first_value(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS first_order,
       last_value(order_date) OVER (PARTITION BY customer_id ORDER BY order_date) AS last_order
FROM orders
WHERE customer_id IN (2, 4)
ORDER BY customer_id, order_date;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `first_order` is right, but `last_order` just repeats each row's own date. With an `ORDER BY` inside
-- MAGIC `OVER`, the function sees only the rows from the first one up to the current row, so the last row it
-- MAGIC sees is the current one. For each customer's last order, use `first_value` with `ORDER BY order_date
-- MAGIC DESC`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. Running totals and moving averages
-- MAGIC
-- MAGIC **Concept.** A **frame** is the part of the window the function sees from the current row.
-- MAGIC `ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW` means "from the first row up to this one": a
-- MAGIC running total. `ROWS BETWEEN 2 PRECEDING AND CURRENT ROW` means "this row and the two before it": a
-- MAGIC 3-row moving average.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC sum(column) OVER (ORDER BY column
-- MAGIC                   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
-- MAGIC ```
-- MAGIC
-- MAGIC ![Monthly payments in 2026: the running total adds every month up to the current one; the 3-month moving average for April averages February, March and April](../images/08_frames.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the total of payments per month in 2026 as `revenue`, with the month written as
-- MAGIC `yyyy-MM` (`date_format`) as `pay_month`.

-- COMMAND ----------

SELECT date_format(paid_at, 'yyyy-MM') AS pay_month,
       sum(amount) AS revenue
FROM payments
WHERE year(paid_at) = 2026
GROUP BY ALL
ORDER BY pay_month;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Use that result as a CTE named `monthly`, and add the running total of revenue since January
-- MAGIC as `running_total`, and the average of this month and the two before it, rounded to 2 decimals, as
-- MAGIC `moving_avg_3`.

-- COMMAND ----------

WITH monthly AS (
  SELECT date_format(paid_at, 'yyyy-MM') AS pay_month,
         sum(amount) AS revenue
  FROM payments
  WHERE year(paid_at) = 2026
  GROUP BY ALL
)
SELECT pay_month,
       revenue,
       sum(revenue) OVER (ORDER BY pay_month
                          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS running_total,
       round(avg(revenue) OVER (ORDER BY pay_month
                                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3
FROM monthly
ORDER BY pay_month;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC April's moving average is (872.45 + 2186.11 + 1244.24) / 3 = 1434.27. January has no months before
-- MAGIC it, so its average is just its own revenue. The moving average smooths out May's spike.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. QUALIFY
-- MAGIC
-- MAGIC **Concept.** `QUALIFY` filters on the result of a window function, the way `HAVING` filters on an
-- MAGIC aggregate. It runs after the window functions, so it can keep the first row of each group: the latest
-- MAGIC order per customer, or the top 3 per category.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT *
-- MAGIC FROM table_name
-- MAGIC QUALIFY row_number() OVER (PARTITION BY key ORDER BY column DESC) = 1;
-- MAGIC ```
-- MAGIC
-- MAGIC ![Customers 2 and 4: row_number by order_date, latest first, gives 1 to Ben's order 1193 and Dara's order 1199; QUALIFY keeps those two](../images/08_qualify_latest.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **2 and 4**, show only each customer's latest order, with `QUALIFY`.

-- COMMAND ----------

SELECT *
FROM orders
WHERE customer_id IN (2, 4)
QUALIFY row_number() OVER (PARTITION BY customer_id ORDER BY order_date DESC) = 1
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - A window function computes over a group of rows but keeps every row; `OVER` makes it one.
-- MAGIC - `PARTITION BY` splits the rows into windows; `ORDER BY` inside `OVER` sorts each window.
-- MAGIC - `row_number` numbers rows; `rank` and `dense_rank` give ties the same rank, with and without gaps;
-- MAGIC   `ntile` splits rows into equal groups.
-- MAGIC - `lag` and `lead` read the previous and next row.
-- MAGIC - `first_value` and `last_value` read the first and last row of the frame.
-- MAGIC - `ROWS BETWEEN ...` sets the frame: running totals, moving averages.
-- MAGIC - `QUALIFY` filters on window results: top N per group, latest row per key.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the 2 most expensive products in each category, with the category cleaned with
-- MAGIC `initcap(trim(category))` as `category`. Leave out the product with no category.

-- COMMAND ----------

SELECT initcap(trim(category)) AS category,
       product_name,
       unit_price
FROM products
WHERE category IS NOT NULL
QUALIFY row_number() OVER (PARTITION BY initcap(trim(category)) ORDER BY unit_price DESC) <= 2
ORDER BY category, unit_price DESC;