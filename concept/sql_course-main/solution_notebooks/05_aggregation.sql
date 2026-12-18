-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 05 · Aggregation
-- MAGIC
-- MAGIC **What you will learn:** how to summarise many rows into one with `count`, `sum`, `avg`, `min` and
-- MAGIC `max`; one summary per group with `GROUP BY`; how to filter groups with `HAVING`; how to count only
-- MAGIC some rows; medians and percentiles; lists of values per group; and how to turn rows into columns with
-- MAGIC `PIVOT`, and back with `UNPIVOT`.
-- MAGIC
-- MAGIC ![Module 05 overview: Summarise; Per group; Count some rows; More aggregates; Reshape](../images/05_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Counting
-- MAGIC
-- MAGIC **Concept.** An **aggregate function** turns many rows into one value. Three ways to count:
-- MAGIC `count(*)` counts rows, `count(column)` counts the values that aren't `NULL`, and
-- MAGIC `count(DISTINCT column)` counts the different values.
-- MAGIC
-- MAGIC ![orders: count(*) is 240 rows, count(customer_id) 235 (5 guest orders have none), count(DISTINCT customer_id) 39 customers](../images/05_count_variants.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** From `orders`, count the orders as `orders`, the orders that have a customer number as
-- MAGIC `with_customer`, and the different customer numbers as `customers`.

-- COMMAND ----------

SELECT count(*) AS orders,
       count(customer_id) AS with_customer,
       count(DISTINCT customer_id) AS customers
FROM orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 240 orders; 5 are guest orders with no customer number; 39 different customers placed them.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. SUM, AVG, MIN and MAX
-- MAGIC
-- MAGIC **Concept.** `sum` adds up, `avg` is the average, `min` and `max` the smallest and largest. All of
-- MAGIC them skip `NULL`s. `min` and `max` also work on text and dates.
-- MAGIC
-- MAGIC **Task:** From `payments`, show the total of `amount` as `total_paid`, the average payment rounded to
-- MAGIC 2 decimals as `avg_payment`, the smallest and largest payment as `smallest` and `largest`, and the
-- MAGIC time of the first and last payment as `first_payment` and `last_payment`.

-- COMMAND ----------

SELECT sum(amount) AS total_paid,
       round(avg(amount), 2) AS avg_payment,
       min(amount) AS smallest,
       max(amount) AS largest,
       min(paid_at) AS first_payment,
       max(paid_at) AS last_payment
FROM payments;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. GROUP BY
-- MAGIC
-- MAGIC **Concept.** `GROUP BY column` splits the rows into groups, one per value, and the aggregates work
-- MAGIC once per group: one result row per group. Every column in `SELECT` must be either in `GROUP BY` or
-- MAGIC inside an aggregate.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT column, aggregate(...)
-- MAGIC FROM table_name
-- MAGIC GROUP BY column;
-- MAGIC ```
-- MAGIC
-- MAGIC ![GROUP BY customer_id on the orders of customers 3, 4 and 6: four orders become three groups; Dara's two orders count as 2](../images/05_group_by.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the orders of customers **3, 4 and 6**.

-- COMMAND ----------

SELECT *
FROM orders
WHERE customer_id IN (3, 4, 6)
ORDER BY customer_id, order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the orders of each of customers **3, 4 and 6**, as `orders`.

-- COMMAND ----------

SELECT customer_id,
       count(*) AS orders
FROM orders
WHERE customer_id IN (3, 4, 6)
GROUP BY customer_id
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows in, three out: one per customer. Dara (4) has 2 orders.
-- MAGIC
-- MAGIC **Task:** Now the whole table: count the orders per channel, as `orders`.

-- COMMAND ----------

SELECT channel,
       count(*) AS orders
FROM orders
GROUP BY channel;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the orders per channel and status: one row per combination, as `orders`.

-- COMMAND ----------

SELECT channel,
       status,
       count(*) AS orders
FROM orders
GROUP BY channel, status
ORDER BY channel, status;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `'delivered'`, `'Delivered'` and `'DELIVERED'` are three groups. Group by the cleaned value instead.
-- MAGIC
-- MAGIC ![GROUP BY lower(status): seven spellings become five statuses; delivered, Delivered and DELIVERED add up to 197](../images/05_group_by_lower.png)
-- MAGIC
-- MAGIC **Task:** Count the orders per status as stored, as `orders`, from the most orders to the fewest.

-- COMMAND ----------

SELECT status,
       count(*) AS orders
FROM orders
GROUP BY status
ORDER BY orders DESC, status;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count them again with the status in lower case, as `status`, from the most orders to the
-- MAGIC fewest.

-- COMMAND ----------

SELECT lower(status) AS status,
       count(*) AS orders
FROM orders
GROUP BY lower(status)
ORDER BY orders DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** A column in `SELECT` that is neither grouped nor aggregated:
-- MAGIC `SELECT channel, status, count(*) FROM orders GROUP BY channel` fails, because each channel has many
-- MAGIC statuses and SQL can't pick one:
-- MAGIC
-- MAGIC ```text
-- MAGIC [MISSING_AGGREGATION] The non-aggregating expression "status" is based on columns which are not
-- MAGIC participating in the GROUP BY clause. Add the columns or the expression to the GROUP BY, aggregate the
-- MAGIC expression, or use "any_value(status)" if you do not care which of the values within a group is
-- MAGIC returned. SQLSTATE: 42803
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. GROUP BY ALL
-- MAGIC
-- MAGIC **Concept.** `GROUP BY ALL` is Databricks shorthand: it groups by every `SELECT` column that isn't an
-- MAGIC aggregate, so you don't repeat them.
-- MAGIC
-- MAGIC **Task:** Count the orders per channel and lower-case status, as `orders`, grouping with
-- MAGIC `GROUP BY ALL`.

-- COMMAND ----------

SELECT channel,
       lower(status) AS status,
       count(*) AS orders
FROM orders
GROUP BY ALL
ORDER BY channel, status;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. HAVING vs WHERE
-- MAGIC
-- MAGIC **Concept.** `WHERE` filters rows **before** grouping. `HAVING` filters groups **after** grouping, so
-- MAGIC it can use aggregates such as `count(*)`.
-- MAGIC
-- MAGIC ![WHERE keeps the cancelled orders before grouping; GROUP BY counts them per customer; HAVING keeps the customers with at least 2](../images/05_where_having.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the customers who placed at least 10 orders, with their number of orders as `orders`,
-- MAGIC most first.

-- COMMAND ----------

SELECT customer_id,
       count(*) AS orders
FROM orders
GROUP BY customer_id
HAVING count(*) >= 10
ORDER BY orders DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the customers with at least 2 cancelled orders (status `'cancelled'` in any case), with
-- MAGIC the number of cancelled orders as `cancelled`, most first.

-- COMMAND ----------

SELECT customer_id,
       count(*) AS cancelled
FROM orders
WHERE lower(status) = 'cancelled'
GROUP BY customer_id
HAVING count(*) >= 2
ORDER BY cancelled DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC One row has no customer: the guest orders. `GROUP BY` puts all the `NULL`s in one group.
-- MAGIC
-- MAGIC **Common mistake.** Putting an aggregate in `WHERE`. `WHERE` runs before the groups exist, so
-- MAGIC `WHERE count(*) >= 2` fails with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [INVALID_WHERE_CONDITION] The WHERE condition "(count(1) >= 2)" contains invalid expressions: count(1).
-- MAGIC Rewrite the query to avoid window functions, aggregate functions, and generator functions in the WHERE
-- MAGIC clause. SQLSTATE: 42903
-- MAGIC ```
-- MAGIC
-- MAGIC Use `HAVING`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. Counting only some rows
-- MAGIC
-- MAGIC **Concept.** Three ways to count part of each group in the same query: `count_if(condition)`,
-- MAGIC `sum(CASE WHEN condition THEN 1 ELSE 0 END)`, and `count(*) FILTER (WHERE condition)`.
-- MAGIC
-- MAGIC ![Orders per year: all orders, the cancelled ones with count_if, the app orders with SUM(CASE), the web orders with FILTER](../images/05_conditional.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For each year of `order_date`, as `order_year`, show the number of orders as `orders`, the
-- MAGIC cancelled ones (any case) with `count_if` as `cancelled`, the `'app'` orders with `sum(CASE ...)` as
-- MAGIC `app_orders`, and the `'web'` orders with `FILTER` as `web_orders`.

-- COMMAND ----------

SELECT year(order_date) AS order_year,
       count(*) AS orders,
       count_if(lower(status) = 'cancelled') AS cancelled,
       sum(CASE WHEN channel = 'app' THEN 1 ELSE 0 END) AS app_orders,
       count(*) FILTER (WHERE channel = 'web') AS web_orders
FROM orders
GROUP BY year(order_date)
ORDER BY order_year;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC In 2025, 46 app orders and 111 web orders make the 157.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. Approximate and statistical aggregates
-- MAGIC
-- MAGIC **Concept.** `median(x)` is the middle value; `percentile(x, 0.9)` is the value 90% of the rows are
-- MAGIC at or below. On very large tables, `approx_count_distinct` and `percentile_approx` give a close
-- MAGIC answer much faster than the exact functions.
-- MAGIC
-- MAGIC **Task:** From `payments`, show the median payment as `median_payment` and the 90th percentile as
-- MAGIC `p90_payment`.

-- COMMAND ----------

SELECT median(amount) AS median_payment,
       percentile(amount, 0.9) AS p90_payment
FROM payments;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The average payment was 113.49 (section 2) but the median is 89.85: a few large payments pull the
-- MAGIC average up.
-- MAGIC
-- MAGIC **Task:** From `orders`, count the different customers exactly as `exact`, and approximately with
-- MAGIC `approx_count_distinct` as `approximate`.

-- COMMAND ----------

SELECT count(DISTINCT customer_id) AS exact,
       approx_count_distinct(customer_id) AS approximate
FROM orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 38 instead of 39: close, not exact. On a table this small, use the exact `count(DISTINCT ...)`;
-- MAGIC the approximate one pays off on very large tables.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 8. collect_list and collect_set
-- MAGIC
-- MAGIC **Concept.** `collect_list(column)` gathers a group's values into one list, an **array**;
-- MAGIC `collect_set` does the same without duplicates. Module 12 covers arrays.
-- MAGIC
-- MAGIC ![collect_list and collect_set for customers 3, 4 and 6: Dara's channels are [web, web] as a list and [web] as a set](../images/05_collect.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4 and 6**, show their order numbers as a list as `order_ids`, their
-- MAGIC channels as a list as `channels`, and their channels without duplicates as `channel_set`.

-- COMMAND ----------

SELECT customer_id,
       collect_list(order_id) AS order_ids,
       collect_list(channel) AS channels,
       collect_set(channel) AS channel_set
FROM orders
WHERE customer_id IN (3, 4, 6)
GROUP BY customer_id
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 9. PIVOT and UNPIVOT
-- MAGIC
-- MAGIC **Concept.** `PIVOT` turns the values of one column into columns: one row per year, one column per
-- MAGIC channel, for a report. `UNPIVOT` does the reverse, columns back into rows.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT *
-- MAGIC FROM table_or_query
-- MAGIC PIVOT (aggregate FOR column IN (value_1 AS name_1, value_2 AS name_2));
-- MAGIC ```
-- MAGIC
-- MAGIC ![PIVOT: four rows of year, channel and count become two rows with a web and an app column; UNPIVOT turns them back](../images/05_pivot.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the orders per year (as `order_year`) and channel, one row per combination, as
-- MAGIC `orders`.

-- COMMAND ----------

SELECT year(order_date) AS order_year,
       channel,
       count(*) AS orders
FROM orders
GROUP BY ALL
ORDER BY order_year, channel;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the same counts with one row per year and one column per channel, `web` and `app`,
-- MAGIC using `PIVOT` on the year and channel of every order.

-- COMMAND ----------

SELECT *
FROM (SELECT year(order_date) AS order_year, channel FROM orders)
PIVOT (count(*) FOR channel IN ('web' AS web, 'app' AS app))
ORDER BY order_year;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The query in parentheses after `FROM` is used as a table; module 07 explains this.
-- MAGIC
-- MAGIC **Task:** Turn the pivoted result back into one row per year and channel with `UNPIVOT`: the `web`
-- MAGIC and `app` columns become a `channel` column and an `orders` column.

-- COMMAND ----------

SELECT *
FROM (SELECT *
      FROM (SELECT year(order_date) AS order_year, channel FROM orders)
      PIVOT (count(*) FOR channel IN ('web' AS web, 'app' AS app)))
UNPIVOT (orders FOR channel IN (web, app))
ORDER BY order_year, channel;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `count(*)` counts rows, `count(column)` values, `count(DISTINCT column)` different values.
-- MAGIC - `sum`, `avg`, `min` and `max` skip `NULL`s.
-- MAGIC - `GROUP BY` gives one row per group; every other `SELECT` column must be aggregated.
-- MAGIC - `GROUP BY ALL` groups by every column that isn't an aggregate.
-- MAGIC - `WHERE` filters rows before grouping, `HAVING` filters groups after.
-- MAGIC - `count_if`, `sum(CASE ...)` and `FILTER (WHERE ...)` count part of a group.
-- MAGIC - `median` and `percentile` describe the spread; the `approx_` versions are faster on big tables.
-- MAGIC - `collect_list` and `collect_set` gather a group's values into an array.
-- MAGIC - `PIVOT` turns rows into columns; `UNPIVOT` turns them back.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** For each payment method, show the number of payments as `payments` and their total
-- MAGIC amount as `total`, the largest total first.

-- COMMAND ----------

SELECT method,
       count(*) AS payments,
       sum(amount) AS total
FROM payments
GROUP BY method
ORDER BY total DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** For each product category, cleaned with `initcap(trim(category))` as `category`, show the
-- MAGIC number of products as `products` and the average price rounded to 2 decimals as `avg_price`. Keep only
-- MAGIC the categories with at least 3 products.

-- COMMAND ----------

SELECT initcap(trim(category)) AS category,
       count(*) AS products,
       round(avg(unit_price), 2) AS avg_price
FROM products
GROUP BY initcap(trim(category))
HAVING count(*) >= 3
ORDER BY category;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** For each month of 2026 (the first day of the month, with `date_trunc`, as `order_month`),
-- MAGIC show the number of orders as `orders` and the number of cancelled orders (any case) as `cancelled`.

-- COMMAND ----------

SELECT date_trunc('MONTH', order_date) AS order_month,
       count(*) AS orders,
       count_if(lower(status) = 'cancelled') AS cancelled
FROM orders
WHERE year(order_date) = 2026
GROUP BY ALL
ORDER BY order_month;