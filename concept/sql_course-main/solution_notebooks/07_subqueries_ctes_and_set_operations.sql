-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 07 · Subqueries, CTEs and set operations
-- MAGIC
-- MAGIC **What you will learn:** how to put one query inside another: as a single value, as a list to test
-- MAGIC against, and as a table; how to write a long query as named steps
-- MAGIC with `WITH`; and how to combine the results of two queries with `UNION`, `INTERSECT` and `EXCEPT`.
-- MAGIC
-- MAGIC ![Module 07 overview: A query in a query; The NOT IN trap; A query as a table; Combine results](../images/07_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Scalar subquery
-- MAGIC
-- MAGIC **Concept.** A **subquery** is a query in parentheses inside another query. When it returns exactly
-- MAGIC one value (one row, one column) it is a **scalar subquery**, and you can use it anywhere you could
-- MAGIC write that value.
-- MAGIC
-- MAGIC ![The subquery returns one value, the average price 33.558; WHERE unit_price > 33.558 keeps 8 of the 20 products](../images/07_scalar_subquery.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the average price of all products.

-- COMMAND ----------

SELECT avg(unit_price) AS avg_price
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the products that cost more than the average price of all products, working out the
-- MAGIC average with a subquery.

-- COMMAND ----------

SELECT *
FROM products
WHERE unit_price > (SELECT avg(unit_price) FROM products)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Eight products. The subquery runs first and returns 33.558, so the condition becomes
-- MAGIC `unit_price > 33.558`. If prices change, the query still compares with the current average: nothing is
-- MAGIC typed in by hand.
-- MAGIC
-- MAGIC **Task:** For products **1, 2, 3 and 8**, show the price, the average price of all products rounded
-- MAGIC to 2 decimals as `avg_price`, and how far the price is above the average, rounded to 2 decimals, as
-- MAGIC `above_avg`.

-- COMMAND ----------

SELECT product_id,
       unit_price,
       round((SELECT avg(unit_price) FROM products), 2) AS avg_price,
       round(unit_price - (SELECT avg(unit_price) FROM products), 2) AS above_avg
FROM products
WHERE product_id IN (1, 2, 3, 8)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The Wall Clock (8) costs 3.61 less than the average, so its `above_avg` is negative.
-- MAGIC
-- MAGIC **Common mistake.** A subquery used as a value that returns more than one row.
-- MAGIC `WHERE unit_price > (SELECT unit_price FROM products WHERE category = 'Books')` fails, because there
-- MAGIC are four Books prices and SQL can't compare with four values at once:
-- MAGIC
-- MAGIC ```text
-- MAGIC [SCALAR_SUBQUERY_TOO_MANY_ROWS] More than one row returned by a subquery used as an expression.
-- MAGIC SQLSTATE: 21000
-- MAGIC ```
-- MAGIC
-- MAGIC Return one value (`max(...)`, `avg(...)`), or test against the list with `IN`, shown next.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. IN, NOT IN, EXISTS and NOT EXISTS
-- MAGIC
-- MAGIC **Concept.** `column IN (subquery)` keeps a row when its value is in the list the subquery returns.
-- MAGIC `EXISTS (subquery)` keeps a row when the subquery returns at least one row. `NOT IN` and `NOT EXISTS`
-- MAGIC keep the other rows.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT *
-- MAGIC FROM table_a
-- MAGIC WHERE column IN (SELECT column FROM table_b);
-- MAGIC
-- MAGIC SELECT *
-- MAGIC FROM table_a AS a
-- MAGIC WHERE EXISTS (SELECT 1 FROM table_b AS b WHERE b.column = a.column);
-- MAGIC ```
-- MAGIC
-- MAGIC ![Customers 3, 4, 6, 15 and 28 checked against the customer numbers in orders: 3, 4 and 6 are in the list and kept; 15 and 28 are not](../images/07_in_exists.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show customers **3, 4, 6, 15 and 28** if they have placed at least one order, using `IN`
-- MAGIC with a subquery on `orders`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id IN (SELECT customer_id FROM orders)
  AND customer_id IN (3, 4, 6, 15, 28)
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Three customers. Nora (15) and Arjun (28) have no orders. Dara (4) has two orders, but she appears
-- MAGIC once: `IN` only asks whether her number is in the list.
-- MAGIC
-- MAGIC **Task:** Get the same customers with `EXISTS` and a subquery that looks for an order of that
-- MAGIC customer.

-- COMMAND ----------

SELECT *
FROM customers AS c
WHERE EXISTS (SELECT 1
              FROM orders AS o
              WHERE o.customer_id = c.customer_id)
  AND c.customer_id IN (3, 4, 6, 15, 28)
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `EXISTS` only checks whether a row comes back, so what the subquery selects doesn't matter; `SELECT 1`
-- MAGIC is the usual way to write it. Its `WHERE` uses `c.customer_id`, the customer of the outer row:
-- MAGIC section 3 looks at this kind of subquery.
-- MAGIC
-- MAGIC **Task:** Show the products that have never been sold, using `NOT IN` with a subquery on
-- MAGIC `order_items`.

-- COMMAND ----------

SELECT *
FROM products
WHERE product_id NOT IN (SELECT product_id FROM order_items)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The Smart Plug and the Cookbook: the same two products the anti join found in module 06.
-- MAGIC
-- MAGIC **Predict:** Module 06 found four customers who have never placed an order. How many rows does the
-- MAGIC next query return?
-- MAGIC
-- MAGIC **Task:** Show the customers who have never placed an order, using `NOT IN` with a subquery on
-- MAGIC `orders`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id NOT IN (SELECT customer_id FROM orders)
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC No rows. The list from `orders` contains `NULL`, from the five guest orders.
-- MAGIC `15 NOT IN (3, 4, ..., NULL)` means `15 <> 3 AND 15 <> 4 AND ... AND 15 <> NULL`, and `15 <> NULL`
-- MAGIC is unknown (module 03), so the whole condition is never true, for any customer.
-- MAGIC
-- MAGIC ![NOT IN against a list that contains NULL returns no rows; NOT EXISTS returns the four customers with no orders](../images/07_not_in_null.png)
-- MAGIC
-- MAGIC **Task:** Show the customers who have never placed an order, using `NOT EXISTS`.

-- COMMAND ----------

SELECT *
FROM customers AS c
WHERE NOT EXISTS (SELECT 1
                  FROM orders AS o
                  WHERE o.customer_id = c.customer_id)
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The four customers. `NOT EXISTS` asks "is there an order for this customer?", and a guest order with
-- MAGIC a `NULL` customer never matches anyone, so it doesn't get in the way.
-- MAGIC
-- MAGIC **Common mistake.** `NOT IN` with a subquery on a column that can be `NULL`. Use `NOT EXISTS`, or
-- MAGIC remove the `NULL`s inside the subquery: `NOT IN (SELECT customer_id FROM orders WHERE customer_id IS
-- MAGIC NOT NULL)`.
-- MAGIC
-- MAGIC **Interview angle.** "Why does my `NOT IN` return nothing?" The answer is a `NULL` in the subquery's
-- MAGIC list. Interviewers like it because the query looks right and runs without an error.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. Subquery in FROM
-- MAGIC
-- MAGIC **Concept.** A query in parentheses after `FROM` is used as a table, called a **derived table**. Use
-- MAGIC it when you need to work on a result: here, count the orders of each customer, then count how many
-- MAGIC customers placed each number of orders.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT columns
-- MAGIC FROM (SELECT ... FROM table_name ...) AS name;
-- MAGIC ```
-- MAGIC
-- MAGIC ![The inner query counts the orders of customers 3, 4 and 6 (1, 2 and 1); the outer query groups those counts: two customers placed 1 order, one placed 2](../images/07_derived_table.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4 and 6**, count the orders of each customer as `orders`.

-- COMMAND ----------

SELECT customer_id,
       count(*) AS orders
FROM orders
WHERE customer_id IN (3, 4, 6)
GROUP BY customer_id
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Use that query as a table: for customers **3, 4 and 6**, show how many customers placed each
-- MAGIC number of orders, as `customers`.

-- COMMAND ----------

SELECT orders,
       count(*) AS customers
FROM (SELECT customer_id,
             count(*) AS orders
      FROM orders
      WHERE customer_id IN (3, 4, 6)
      GROUP BY customer_id) AS customer_orders
GROUP BY orders
ORDER BY orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Two customers placed 1 order (Chen and Farah), one placed 2 (Dara). One `GROUP BY` can't do this: the
-- MAGIC second grouping needs the result of the first.
-- MAGIC
-- MAGIC **Task:** Now the whole table, leaving out the guest orders: how many customers placed each number of
-- MAGIC orders.

-- COMMAND ----------

SELECT orders,
       count(*) AS customers
FROM (SELECT customer_id,
             count(*) AS orders
      FROM orders
      WHERE customer_id IS NOT NULL
      GROUP BY customer_id) AS customer_orders
GROUP BY orders
ORDER BY orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Eight customers placed a single order; one customer placed 19.
-- MAGIC
-- MAGIC **Databricks note.** The name after the parentheses (`AS customer_orders`) is optional in Databricks,
-- MAGIC but some other databases require it, and it makes the query easier to read.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. CTEs with WITH
-- MAGIC
-- MAGIC **Concept.** `WITH name AS (query)` gives a query a name at the top; the main query below reads it
-- MAGIC like a table. This is a **CTE** (common table expression). It does the same job as a derived table but
-- MAGIC reads top to bottom: first the step, then the query that uses it.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC WITH name AS (
-- MAGIC   SELECT ... FROM table_name
-- MAGIC )
-- MAGIC SELECT ...
-- MAGIC FROM name;
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Write the last query of section 3 again with a CTE named `customer_orders`: how many
-- MAGIC customers placed each number of orders, leaving out the guest orders.

-- COMMAND ----------

WITH customer_orders AS (
  SELECT customer_id,
         count(*) AS orders
  FROM orders
  WHERE customer_id IS NOT NULL
  GROUP BY customer_id
)
SELECT orders,
       count(*) AS customers
FROM customer_orders
GROUP BY orders
ORDER BY orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The same 16 rows. The inner query now sits at the top under its name, and the main query is short.
-- MAGIC
-- MAGIC **Databricks note.** A CTE exists only for the one statement it belongs to. To reuse a result in
-- MAGIC later queries, save it as a view or a table.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. UNION, UNION ALL, INTERSECT and EXCEPT
-- MAGIC
-- MAGIC **Concept.** A **set operation** combines the results of two queries that have the same number of
-- MAGIC columns, with matching types. `UNION ALL` stacks the rows; `UNION` stacks them and removes duplicates;
-- MAGIC `INTERSECT` keeps the rows that are in both; `EXCEPT` keeps the rows of the first query that aren't
-- MAGIC in the second. The column names come from the first query.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT column FROM table_a
-- MAGIC UNION ALL
-- MAGIC SELECT column FROM table_b;
-- MAGIC ```
-- MAGIC
-- MAGIC ![For customers 3, 4 and 6: the 2025 list is 4 and 6, the 2026 list is 3 and 4. UNION ALL gives 4, 6, 3, 4; UNION 3, 4, 6; INTERSECT 4; EXCEPT 6](../images/07_set_operations.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4 and 6**, show the customer numbers on their orders from 2025.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
  AND customer_id IN (3, 4, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4 and 6**, show the customer numbers on their orders from 2026.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
  AND customer_id IN (3, 4, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Stack the two lists, the 2025 one first, with `UNION ALL`.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
  AND customer_id IN (3, 4, 6)
UNION ALL
SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
  AND customer_id IN (3, 4, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows: every row of both lists, so Dara (4) appears twice.
-- MAGIC
-- MAGIC **Task:** Combine the two lists with `UNION`.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
  AND customer_id IN (3, 4, 6)
UNION
SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
  AND customer_id IN (3, 4, 6)
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Three rows: the duplicate 4 is gone. Removing duplicates costs extra work, so use `UNION ALL` when
-- MAGIC you know there are none, or when you want to keep them.
-- MAGIC
-- MAGIC **Task:** Show the customers who ordered in both years, with `INTERSECT`.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
  AND customer_id IN (3, 4, 6)
INTERSECT
SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
  AND customer_id IN (3, 4, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the customers who ordered in 2025 but not in 2026, with `EXCEPT`.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
  AND customer_id IN (3, 4, 6)
EXCEPT
SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
  AND customer_id IN (3, 4, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Farah (6) ordered on 2025-12-31 and not since.
-- MAGIC
-- MAGIC **Task:** Now the whole table: show every customer who ordered in 2025 but not in 2026, with
-- MAGIC `EXCEPT`.

-- COMMAND ----------

SELECT customer_id
FROM orders
WHERE year(order_date) = 2025
EXCEPT
SELECT customer_id
FROM orders
WHERE year(order_date) = 2026
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Ten customers, including 41 and 42, whose accounts no longer exist. An `ORDER BY` at the end sorts
-- MAGIC the combined result.
-- MAGIC
-- MAGIC **Databricks note.** `MINUS` is another name for `EXCEPT` in Databricks. `UNION`, `INTERSECT` and
-- MAGIC `EXCEPT` remove duplicates; add `ALL` to keep them.
-- MAGIC
-- MAGIC **Common mistake.** Two queries with a different number of columns.
-- MAGIC `SELECT customer_id, order_id FROM orders UNION SELECT customer_id FROM customers` fails with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [NUM_COLUMNS_MISMATCH] UNION can only be performed on inputs with the same number of columns, but the
-- MAGIC first input has 2 columns and the second input has 1 columns. SQLSTATE: 42826
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - A scalar subquery returns one value and can stand wherever a value can.
-- MAGIC - `IN (subquery)` tests against a list; `EXISTS (subquery)` tests whether any row comes back.
-- MAGIC - `NOT IN` returns nothing when its list contains a `NULL`; `NOT EXISTS` doesn't have this trap.
-- MAGIC - A subquery in `FROM` is used as a table, for work that needs a result first.
-- MAGIC - `WITH` gives a query a name at the top; the main query reads it like a table.
-- MAGIC - `UNION ALL` stacks results, `UNION` also removes duplicates, `INTERSECT` keeps what is in both,
-- MAGIC   `EXCEPT` what is only in the first.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the orders that have no payment at all, using `NOT EXISTS`.

-- COMMAND ----------

SELECT *
FROM orders AS o
WHERE NOT EXISTS (SELECT 1
                  FROM payments AS p
                  WHERE p.order_id = o.order_id)
ORDER BY o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show the product numbers that were sold in 2025 but not in 2026, using `EXCEPT`.

-- COMMAND ----------

SELECT i.product_id
FROM order_items AS i
INNER JOIN orders AS o
  ON i.order_id = o.order_id
WHERE year(o.order_date) = 2025
EXCEPT
SELECT i.product_id
FROM order_items AS i
INNER JOIN orders AS o
  ON i.order_id = o.order_id
WHERE year(o.order_date) = 2026
ORDER BY product_id;