-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 02 · First queries
-- MAGIC
-- MAGIC **What you will learn:** how to choose columns and compute new ones with `SELECT`, remove duplicates
-- MAGIC with `DISTINCT`, sort with `ORDER BY`, take the top rows with `LIMIT` and `OFFSET`, keep the rows you
-- MAGIC want with `WHERE`, `AND`, `OR`, `NOT`, `BETWEEN`, `IN`, `LIKE` and `ILIKE`, and the order in which
-- MAGIC Databricks runs the parts of a query.
-- MAGIC
-- MAGIC ![Module 02 overview: Choose columns; Sort and limit; Filter rows; How a query runs](../images/02_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. SELECT and FROM
-- MAGIC
-- MAGIC **Concept.** A query starts with `SELECT`, the columns you want, and `FROM`, the table they come
-- MAGIC from. List the columns you need, separated by commas; `*` means all of them.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT column_1, column_2
-- MAGIC FROM table_name;
-- MAGIC ```
-- MAGIC
-- MAGIC ![SELECT keeps the columns you list: products has five columns, the result has product_name and unit_price](../images/02_select_columns.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the name and the price of every product in `products`.

-- COMMAND ----------

SELECT product_name, unit_price
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Two columns, all 20 rows. The other three columns of `products` are still in the table; the query
-- MAGIC just doesn't show them.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** An **alias** renames a column in the result: `column AS new_name`. If the new name has a
-- MAGIC space or another special character, wrap it in backticks: `` `unit price` ``.
-- MAGIC
-- MAGIC **Task:** Show the name and price of every product again, with the columns named `product` and
-- MAGIC `unit price`.

-- COMMAND ----------

SELECT product_name AS product,
       unit_price AS `unit price`
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** A **literal** is a fixed value written in the query: `'text'` in single quotes, a
-- MAGIC number such as `0.9`, or a date such as `DATE'2026-06-30'`. An **expression** combines columns,
-- MAGIC literals and operators (`+ - * /`) into a new value, worked out once for every row.
-- MAGIC
-- MAGIC ![An expression is worked out for every row: unit_price * 0.9 gives the sale price of each product](../images/02_expression.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show each product's name, its price, and its price with 10% off, as `sale_price`.

-- COMMAND ----------

SELECT product_name,
       unit_price,
       unit_price * 0.9 AS sale_price
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** A query doesn't need a table to work out literals. Show the text `'Hello'` as `greeting`,
-- MAGIC `2 + 3` as `five`, and the date 30 June 2026 as `last_day`.

-- COMMAND ----------

SELECT 'Hello' AS greeting,
       2 + 3 AS five,
       DATE'2026-06-30' AS last_day;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** Forgetting the comma between two columns. `SELECT product_name unit_price`
-- MAGIC doesn't fail: SQL reads `unit_price` as an alias, so you get one column, named `unit_price`, that
-- MAGIC holds the product names. If a column has the wrong values, check the commas.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. DISTINCT
-- MAGIC
-- MAGIC **Concept.** `SELECT DISTINCT` removes duplicate rows from the result: each combination of values
-- MAGIC appears once.
-- MAGIC
-- MAGIC ![DISTINCT category: 20 products, 8 different category values, including the messy kitchen and garden and a NULL](../images/02_distinct.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show each product category once.

-- COMMAND ----------

SELECT DISTINCT category
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Eight values, not five. To SQL, `'Kitchen'`, `'kitchen '` and `'garden'` are different text, and
-- MAGIC `NULL` (no category) is a value of its own here. Module 04 cleans them up.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. ORDER BY
-- MAGIC
-- MAGIC **Concept.** Without `ORDER BY`, the rows come back in no promised order. `ORDER BY` sorts them:
-- MAGIC `ASC` (the default) from small to large, `DESC` from large to small. List several columns to break
-- MAGIC ties: the second column sorts rows that have the same value in the first.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT ...
-- MAGIC FROM table_name
-- MAGIC ORDER BY column_1 [ASC | DESC] [NULLS FIRST | NULLS LAST], column_2 ...;
-- MAGIC ```
-- MAGIC
-- MAGIC ![ORDER BY unit_price DESC: the most expensive product first](../images/02_order_by.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show every product, from the most expensive to the cheapest.

-- COMMAND ----------

SELECT *
FROM products
ORDER BY unit_price DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** You sort by `category`. Where will the product with no category go, and will
-- MAGIC `'garden'` come next to `'Garden'`?
-- MAGIC
-- MAGIC **Task:** Show every product sorted by category, and within a category from the most expensive to
-- MAGIC the cheapest.

-- COMMAND ----------

SELECT *
FROM products
ORDER BY category, unit_price DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The Smart Plug, with no category, comes first: with `ASC`, `NULL` sorts before every value. And
-- MAGIC `'garden'` and `'kitchen '` come last, after `'Kitchen'`: text sorts capital letters before lower
-- MAGIC case ones.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Sort the same way, but put the product with no category at the end.

-- COMMAND ----------

SELECT *
FROM products
ORDER BY category NULLS LAST, unit_price DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. LIMIT and OFFSET
-- MAGIC
-- MAGIC **Concept.** `LIMIT n` keeps the first `n` rows of the result. `OFFSET m` skips the first `m` rows
-- MAGIC before that. Together they read one page at a time. Use them with `ORDER BY`, so "first" means
-- MAGIC something.
-- MAGIC
-- MAGIC ![LIMIT 5 OFFSET 5 on products sorted by product_id: skip products 1 to 5, return products 6 to 10](../images/02_limit_offset.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the 3 most expensive products.

-- COMMAND ----------

SELECT *
FROM products
ORDER BY unit_price DESC
LIMIT 3;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show page 2 of the products, 5 per page, in `product_id` order: products 6 to 10.

-- COMMAND ----------

SELECT *
FROM products
ORDER BY product_id
LIMIT 5 OFFSET 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** `LIMIT` without `ORDER BY`. You get some rows, but which ones isn't defined, and
-- MAGIC can change from one run to the next.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. WHERE
-- MAGIC
-- MAGIC **Concept.** `WHERE` keeps only the rows where a condition is true. Compare with `=`, `<>` (not
-- MAGIC equal, also written `!=`), `<`, `>`, `<=` and `>=`.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT ...
-- MAGIC FROM table_name
-- MAGIC WHERE condition;
-- MAGIC ```
-- MAGIC
-- MAGIC ![WHERE unit_price < 20: seven of the 20 products are kept](../images/02_where.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the products that cost less than 20.

-- COMMAND ----------

SELECT *
FROM products
WHERE unit_price < 20;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** Combine conditions with `AND` (both must be true) and `OR` (at least one must be true).
-- MAGIC `NOT` turns true into false.
-- MAGIC
-- MAGIC **Task:** Show the products in the `'Kitchen'` category that cost less than 50.

-- COMMAND ----------

SELECT *
FROM products
WHERE category = 'Kitchen'
  AND unit_price < 50;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the products that are not active (`is_active` is false).

-- COMMAND ----------

SELECT *
FROM products
WHERE NOT is_active;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** `AND` is worked out before `OR`, just as `*` comes before `+` in arithmetic. Use
-- MAGIC parentheses to say what you mean.
-- MAGIC
-- MAGIC ![Without parentheses: Home products, plus Garden products under 20, 6 rows. With parentheses: Home or Garden products under 20, 2 rows](../images/02_and_or.png)
-- MAGIC
-- MAGIC **Predict:** You want Home or Garden products that cost less than 20. How many rows does the query
-- MAGIC below return without parentheses?
-- MAGIC
-- MAGIC **Task:** Show the products in `'Home'` or `'Garden'` that cost less than 20, written without
-- MAGIC parentheses.

-- COMMAND ----------

SELECT *
FROM products
WHERE category = 'Home' OR category = 'Garden' AND unit_price < 20;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Six rows, and four of them cost more than 20. SQL read it as "Home, or (Garden and under 20)".
-- MAGIC
-- MAGIC **Task:** Write it again with parentheses around the two categories.

-- COMMAND ----------

SELECT *
FROM products
WHERE (category = 'Home' OR category = 'Garden')
  AND unit_price < 20;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Two rows: the Garden Gloves and the Seed Starter Kit. No Home product costs less than 20.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. BETWEEN, IN, LIKE and ILIKE
-- MAGIC
-- MAGIC **Concept.** Shorter ways to write common conditions:
-- MAGIC
-- MAGIC - `x BETWEEN a AND b` is `x >= a AND x <= b`: both ends are included.
-- MAGIC - `x IN (a, b, c)` is `x = a OR x = b OR x = c`.
-- MAGIC - `x LIKE 'pattern'` matches text: `%` stands for any number of characters, `_` for exactly one.
-- MAGIC - `x ILIKE 'pattern'` is `LIKE` that ignores upper and lower case.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the orders placed in June 2026, from 1 June to 30 June.

-- COMMAND ----------

SELECT *
FROM orders
WHERE order_date BETWEEN '2026-06-01' AND '2026-06-30';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the customers in the UK. The country is written three ways: `'UK'`,
-- MAGIC `'United Kingdom'` and `'uk'`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE country IN ('UK', 'United Kingdom', 'uk');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the products whose name contains the word `Garden`.

-- COMMAND ----------

SELECT *
FROM products
WHERE product_name LIKE '%Garden%';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Two products, in two different categories. `'%Garden%'` means "anything, then Garden, then
-- MAGIC anything".
-- MAGIC
-- MAGIC ![LIKE 'Kitchen%' matches 3 products; ILIKE 'kitchen%' also matches 'kitchen ' and returns 4](../images/02_like_ilike.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the products whose category starts with `Kitchen`, matching the case exactly.

-- COMMAND ----------

SELECT *
FROM products
WHERE category LIKE 'Kitchen%';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Do the same, ignoring upper and lower case.

-- COMMAND ----------

SELECT *
FROM products
WHERE category ILIKE 'kitchen%';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows: `ILIKE` also finds the Glass Storage Jars, whose category is `'kitchen '`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. The order Databricks runs a query in
-- MAGIC
-- MAGIC **Concept.** You write `SELECT` first, but Databricks works it out in another order: it reads the
-- MAGIC table (`FROM`), keeps rows (`WHERE`), groups them (`GROUP BY`, `HAVING`, in module 05), works out the
-- MAGIC columns (`SELECT`), sorts (`ORDER BY`) and finally cuts (`LIMIT`).
-- MAGIC
-- MAGIC ![Written order: SELECT, FROM, WHERE, GROUP BY, HAVING, ORDER BY, LIMIT. Run order: FROM, WHERE, GROUP BY, HAVING, SELECT, ORDER BY, LIMIT](../images/02_logical_order.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show each product's name and its price with 10% off as `sale_price`, sorted by
-- MAGIC `sale_price` from the cheapest.

-- COMMAND ----------

SELECT product_name,
       unit_price * 0.9 AS sale_price
FROM products
ORDER BY sale_price;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `ORDER BY` runs after `SELECT`, so it can use the alias `sale_price`.
-- MAGIC
-- MAGIC **Common mistake.** Using a `SELECT` alias in `WHERE`. `WHERE` runs before `SELECT`, so
-- MAGIC `WHERE sale_price < 20` fails with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [UNRESOLVED_COLUMN.WITH_SUGGESTION] A column, variable, or function parameter with name `sale_price`
-- MAGIC cannot be resolved. Did you mean one of the following? [`unit_price`, `category`, `is_active`,
-- MAGIC `product_id`, `product_name`].
-- MAGIC ```
-- MAGIC
-- MAGIC Repeat the expression instead: `WHERE unit_price * 0.9 < 20`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `SELECT` lists the columns, `FROM` names the table; `*` means every column.
-- MAGIC - `AS` gives a column a new name; backticks wrap names with spaces. Text goes in single quotes.
-- MAGIC - An expression is worked out for every row.
-- MAGIC - `DISTINCT` removes duplicate rows.
-- MAGIC - `ORDER BY` sorts, `ASC` by default; `NULLS FIRST` and `NULLS LAST` place the `NULL`s.
-- MAGIC - `LIMIT` and `OFFSET` keep a page of rows; use them with `ORDER BY`.
-- MAGIC - `WHERE` keeps rows; `AND` comes before `OR`, so use parentheses.
-- MAGIC - `BETWEEN` includes both ends, `IN` checks a list, `LIKE` and `ILIKE` match patterns.
-- MAGIC - Databricks runs `FROM`, `WHERE`, `SELECT`, `ORDER BY`, `LIMIT` in that order.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the orders placed through the `'app'` channel, newest first.

-- COMMAND ----------

SELECT *
FROM orders
WHERE channel = 'app'
ORDER BY order_date DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show the 5 cheapest active products.

-- COMMAND ----------

SELECT *
FROM products
WHERE is_active
ORDER BY unit_price
LIMIT 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show the customers who live in Dublin or Cork, with only their first name, last name and
-- MAGIC city, sorted by last name.

-- COMMAND ----------

SELECT first_name, last_name, city
FROM customers
WHERE city IN ('Dublin', 'Cork')
ORDER BY last_name;