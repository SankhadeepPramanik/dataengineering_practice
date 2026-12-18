-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 09 · Create and change tables
-- MAGIC
-- MAGIC **What you will learn:** how to create schemas and tables, from column definitions or from a query;
-- MAGIC how to add, change and remove rows; how to change a table's columns; how to recover a dropped
-- MAGIC table; constraints; managed and external tables; views; and how to write your own SQL function.
-- MAGIC
-- MAGIC ![Module 09 overview: Create; Change rows; Change the table; Rules for the data; Saved logic](../images/09_overview.png)
-- MAGIC
-- MAGIC This module creates new tables, views and a function next to the course tables. It never changes the
-- MAGIC six course tables, so the other modules keep their results. Every cell can be run again.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. CREATE SCHEMA and CREATE TABLE
-- MAGIC
-- MAGIC **Concept.** `CREATE SCHEMA` makes a new schema; `IF NOT EXISTS` makes it do nothing when the schema
-- MAGIC is already there. `CREATE TABLE` lists each column with its data type. `NOT NULL` refuses rows with no
-- MAGIC value in that column, and `COMMENT` describes a column or the table for the next person. A new table
-- MAGIC is a Delta table unless you say otherwise.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC CREATE TABLE table_name (
-- MAGIC   column_1 TYPE NOT NULL COMMENT 'description',
-- MAGIC   column_2 TYPE
-- MAGIC )
-- MAGIC COMMENT 'what the table holds';
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create the schema `workspace.sql_course` if it doesn't exist. Module 00 created it, so
-- MAGIC nothing changes.

-- COMMAND ----------

CREATE SCHEMA IF NOT EXISTS workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create (or replace) a table `product_reviews` for the reviews customers write, with the
-- MAGIC columns `review_id` (a whole number that must be filled in, described as "Review number"),
-- MAGIC `product_id` (a whole number that must be filled in), `customer_id` (a whole number), `rating` (a whole
-- MAGIC number), `review_text` (text) and `review_date` (a date), described as "Product reviews written by
-- MAGIC customers".

-- COMMAND ----------

CREATE OR REPLACE TABLE product_reviews (
  review_id   INT     NOT NULL COMMENT 'Review number',
  product_id  INT     NOT NULL,
  customer_id INT,
  rating      INT,
  review_text STRING,
  review_date DATE
)
COMMENT 'Product reviews written by customers';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `OR REPLACE` replaces the table if it already exists, so you can run this cell again; section 2
-- MAGIC explains it.
-- MAGIC
-- MAGIC **Task:** Show the columns of `product_reviews` with their data types.

-- COMMAND ----------

DESCRIBE TABLE product_reviews;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The table exists, with no rows yet.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. CTAS, OR REPLACE and IF NOT EXISTS
-- MAGIC
-- MAGIC **Concept.** `CREATE TABLE name AS SELECT ...`, **CTAS** for short, creates a table from the result of
-- MAGIC a query: its columns and types come from the query. `OR REPLACE` replaces a table that already exists;
-- MAGIC `IF NOT EXISTS` leaves it alone.
-- MAGIC
-- MAGIC ![CTAS: the orders of customers 2 and 4 become one row each in customer_summary, with the number of orders and the first and last order dates](../images/09_ctas.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create (or replace) a table `customer_summary` from a query: for each customer, leaving out
-- MAGIC the guest orders, the number of orders as `orders` and the first and last order dates as `first_order`
-- MAGIC and `last_order`.

-- COMMAND ----------

CREATE OR REPLACE TABLE customer_summary AS
SELECT customer_id,
       count(*) AS orders,
       min(order_date) AS first_order,
       max(order_date) AS last_order
FROM orders
WHERE customer_id IS NOT NULL
GROUP BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show customers **2 and 4** from `customer_summary`.

-- COMMAND ----------

SELECT *
FROM customer_summary
WHERE customer_id IN (2, 4)
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create `customer_summary` again from the same query, with `IF NOT EXISTS`, then count its
-- MAGIC rows.

-- COMMAND ----------

CREATE TABLE IF NOT EXISTS customer_summary AS
SELECT customer_id,
       count(*) AS orders,
       min(order_date) AS first_order,
       max(order_date) AS last_order
FROM orders
WHERE customer_id IS NOT NULL
GROUP BY customer_id;

SELECT count(*) AS customers
FROM customer_summary;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Nothing happened: the table was already there. 39 customer numbers: the 36 customers who ordered, plus
-- MAGIC 41, 42 and 43, whose accounts were deleted.
-- MAGIC
-- MAGIC **Common mistake.** `CREATE TABLE` with neither `OR REPLACE` nor `IF NOT EXISTS`, on a table that
-- MAGIC exists:
-- MAGIC
-- MAGIC ```text
-- MAGIC [TABLE_OR_VIEW_ALREADY_EXISTS] Cannot create table or view `sql_course`.`customer_summary` because it
-- MAGIC already exists. Choose a different name, drop the existing object, add the IF NOT EXISTS clause to
-- MAGIC tolerate pre-existing objects, add the OR REPLACE clause to replace the existing materialized view, or
-- MAGIC add the OR REFRESH clause to refresh the existing streaming table. SQLSTATE: 42P07
-- MAGIC ```
-- MAGIC
-- MAGIC **Task:** Create (or replace) a table `kitchen_products` from the products whose category is exactly
-- MAGIC `'Kitchen'`.

-- COMMAND ----------

CREATE OR REPLACE TABLE kitchen_products AS
SELECT *
FROM products
WHERE category = 'Kitchen';

SELECT *
FROM kitchen_products
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Three products. The Glass Storage Jars (4) are missing: their category is stored as `'kitchen '`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. INSERT
-- MAGIC
-- MAGIC **Concept.** `INSERT INTO table VALUES (...)` adds rows you type in. `INSERT INTO table SELECT ...` adds
-- MAGIC the rows a query returns. Both **append**: the rows already there stay. `INSERT OVERWRITE` replaces
-- MAGIC every row of the table with the query's rows.
-- MAGIC
-- MAGIC ![kitchen_products: 3 rows after CTAS, 4 after INSERT ... SELECT, 5 when the same INSERT runs again, 4 after INSERT OVERWRITE](../images/09_insert_modes.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Add three reviews to `product_reviews`:
-- MAGIC review 1 for product 1 by customer 7, rating 5, "Very sharp, holds its edge", on 2026-06-02;
-- MAGIC review 2 for product 3 by customer 14, rating 4, "Grinds evenly, a bit loud", on 2026-06-05;
-- MAGIC review 3 for product 2 by customer 17, rating 3, no text, on 2026-06-10.

-- COMMAND ----------

INSERT INTO product_reviews VALUES
  (1, 1, 7, 5, 'Very sharp, holds its edge', DATE '2026-06-02'),
  (2, 3, 14, 4, 'Grinds evenly, a bit loud', DATE '2026-06-05'),
  (3, 2, 17, 3, NULL, DATE '2026-06-10');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The result tells you how many rows were added. The values go into the columns in the order the table
-- MAGIC defines them.
-- MAGIC
-- MAGIC **Task:** Show the reviews.

-- COMMAND ----------

SELECT *
FROM product_reviews
ORDER BY review_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Add product **4** to `kitchen_products`, with `INSERT ... SELECT` from `products`, then count
-- MAGIC the rows.

-- COMMAND ----------

INSERT INTO kitchen_products
SELECT *
FROM products
WHERE product_id = 4;

SELECT count(*) AS kitchen_rows
FROM kitchen_products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** You run the same `INSERT` again by mistake. How many rows will `kitchen_products` have?
-- MAGIC
-- MAGIC **Task:** Run the same `INSERT ... SELECT` again, then count the rows.

-- COMMAND ----------

INSERT INTO kitchen_products
SELECT *
FROM products
WHERE product_id = 4;

SELECT count(*) AS kitchen_rows
FROM kitchen_products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Five: product 4 is in the table twice. `INSERT INTO` never checks what is already there.
-- MAGIC
-- MAGIC **Task:** Replace every row of `kitchen_products` with the kitchen products, whatever the case or
-- MAGIC spaces of their category, using `INSERT OVERWRITE`, then count the rows.

-- COMMAND ----------

INSERT OVERWRITE kitchen_products
SELECT *
FROM products
WHERE lower(trim(category)) = 'kitchen';

SELECT count(*) AS kitchen_rows
FROM kitchen_products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows, and running it again still gives four. A load that replaces its target can be re-run
-- MAGIC safely; a load that appends can't.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. UPDATE, DELETE and TRUNCATE
-- MAGIC
-- MAGIC **Concept.** `UPDATE ... SET column = value WHERE ...` changes the rows that match. `DELETE FROM ...
-- MAGIC WHERE ...` removes them. `TRUNCATE TABLE` removes every row and keeps the table and its columns.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC UPDATE table_name
-- MAGIC SET column = new_value
-- MAGIC WHERE condition;
-- MAGIC
-- MAGIC DELETE FROM table_name
-- MAGIC WHERE condition;
-- MAGIC ```
-- MAGIC
-- MAGIC ![kitchen_products before and after: product 4's category becomes Kitchen and product 2's price becomes 42.00](../images/09_update_delete.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** In `kitchen_products`, change the category of product **4** to `'Kitchen'`.

-- COMMAND ----------

UPDATE kitchen_products
SET category = 'Kitchen'
WHERE product_id = 4;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** In `kitchen_products`, change the price of product **2** to **42.00**, then show the table.

-- COMMAND ----------

UPDATE kitchen_products
SET unit_price = 42.00
WHERE product_id = 2;

SELECT *
FROM kitchen_products
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Delete review **3**, the one with no text, from `product_reviews`, then show the reviews.

-- COMMAND ----------

DELETE FROM product_reviews
WHERE review_id = 3;

SELECT *
FROM product_reviews
ORDER BY review_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** An `UPDATE` or `DELETE` without `WHERE` changes every row: `DELETE FROM
-- MAGIC product_reviews` empties the table. Run the condition as a `SELECT` first and check the rows it
-- MAGIC returns.
-- MAGIC
-- MAGIC **Task:** Empty `customer_summary` with `TRUNCATE`, then count its rows.

-- COMMAND ----------

TRUNCATE TABLE customer_summary;

SELECT count(*) AS customers
FROM customer_summary;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Fill `customer_summary` again with `INSERT ... SELECT`, from the same query as in section 2,
-- MAGIC then count its rows.

-- COMMAND ----------

INSERT INTO customer_summary
SELECT customer_id,
       count(*) AS orders,
       min(order_date) AS first_order,
       max(order_date) AS last_order
FROM orders
WHERE customer_id IS NOT NULL
GROUP BY customer_id;

SELECT count(*) AS customers
FROM customer_summary;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. ALTER TABLE
-- MAGIC
-- MAGIC **Concept.** `ALTER TABLE` changes a table without recreating it: add a column, rename one, or add
-- MAGIC comments. Rows already in the table get `NULL` in a new column.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Add a column `helpful_votes`, a whole number, to `product_reviews`, then show the reviews.

-- COMMAND ----------

ALTER TABLE product_reviews
ADD COLUMN helpful_votes INT;

SELECT *
FROM product_reviews
ORDER BY review_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Renaming a column of a Delta table needs a table setting first. Without it,
-- MAGIC `ALTER TABLE product_reviews RENAME COLUMN review_text TO comment` fails with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [DELTA_UNSUPPORTED_RENAME_COLUMN.ENABLE_COLUMN_MAPPING] Column rename is not supported for your Delta
-- MAGIC table. Enable Column Mapping on your Delta table with mapping mode 'name' by running:
-- MAGIC ALTER TABLE table_name SET TBLPROPERTIES ('delta.columnMapping.mode' = 'name').
-- MAGIC ```
-- MAGIC
-- MAGIC **Task:** Turn on column mapping for `product_reviews`, as the error says, with `SET TBLPROPERTIES`.

-- COMMAND ----------

ALTER TABLE product_reviews
SET TBLPROPERTIES ('delta.columnMapping.mode' = 'name');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Rename the column `review_text` of `product_reviews` to `comment`.

-- COMMAND ----------

ALTER TABLE product_reviews
RENAME COLUMN review_text TO comment;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Describe the column `rating` as "1 to 5 stars", then show the columns of `product_reviews`.

-- COMMAND ----------

ALTER TABLE product_reviews
ALTER COLUMN rating COMMENT '1 to 5 stars';

DESCRIBE TABLE product_reviews;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `comment` replaces `review_text`, `helpful_votes` is at the end, and `rating` has its description.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. DROP and UNDROP
-- MAGIC
-- MAGIC **Concept.** `DROP TABLE` removes a table. In Unity Catalog a dropped table can be brought back with
-- MAGIC `UNDROP TABLE` for 7 days by default. `SHOW TABLES DROPPED IN schema` lists what can be recovered.
-- MAGIC
-- MAGIC ![customer_summary with 39 rows is dropped, listed by SHOW TABLES DROPPED, and back with all 39 rows after UNDROP TABLE](../images/09_drop_undrop.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Drop `customer_summary`.

-- COMMAND ----------

DROP TABLE customer_summary;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** List the tables dropped from `sql_course` that can still be recovered.

-- COMMAND ----------

SHOW TABLES DROPPED IN sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Bring `customer_summary` back with `UNDROP`, then count its rows.

-- COMMAND ----------

UNDROP TABLE customer_summary;

SELECT count(*) AS customers
FROM customer_summary;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC All 39 rows are back.
-- MAGIC
-- MAGIC **Databricks note.** `UNDROP` brings back the table and its data, but not its primary and foreign
-- MAGIC keys; add those again with `ALTER TABLE`. If several dropped tables share a name, use the `tableId`
-- MAGIC from `SHOW TABLES DROPPED` with `UNDROP TABLE WITH ID`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. Constraints
-- MAGIC
-- MAGIC **Concept.** A **constraint** is a rule for the rows of a table. `NOT NULL` and `CHECK` are
-- MAGIC **enforced**: a write that breaks them fails. `PRIMARY KEY` and `FOREIGN KEY` are **informational** in
-- MAGIC Databricks: they document how tables relate, and tools such as Catalog Explorer show them, but
-- MAGIC Databricks doesn't check them.
-- MAGIC
-- MAGIC ![A CHECK constraint stops a rating of 6; an informational primary key lets a second review 1 in](../images/09_constraints.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Add a `CHECK` constraint named `valid_rating` to `product_reviews`: the rating must be
-- MAGIC between 1 and 5.

-- COMMAND ----------

ALTER TABLE product_reviews
ADD CONSTRAINT valid_rating CHECK (rating BETWEEN 1 AND 5);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC From now on, `INSERT INTO product_reviews VALUES (4, 1, 8, 6, 'Great', DATE '2026-06-12', NULL)` fails,
-- MAGIC and nothing is written:
-- MAGIC
-- MAGIC ```text
-- MAGIC [DELTA_VIOLATE_CONSTRAINT_WITH_VALUES] CHECK constraint valid_rating between(rating, 1, 5) violated by
-- MAGIC row with values:
-- MAGIC  - rating : 6.
-- MAGIC ```
-- MAGIC
-- MAGIC `NOT NULL` works the same way. A review with no `review_id` fails with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [DELTA_NOT_NULL_CONSTRAINT_VIOLATED] NOT NULL constraint violated for column: review_id.
-- MAGIC ```
-- MAGIC
-- MAGIC **Task:** Make `product_id` of `kitchen_products` a column that must be filled in, then make it the
-- MAGIC table's primary key, named `kitchen_products_pk`.

-- COMMAND ----------

ALTER TABLE kitchen_products
ALTER COLUMN product_id SET NOT NULL;

ALTER TABLE kitchen_products
ADD CONSTRAINT kitchen_products_pk PRIMARY KEY (product_id);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC A primary key column must be `NOT NULL`.
-- MAGIC
-- MAGIC **Task:** Make `review_id` the primary key of `product_reviews`, named `product_reviews_pk`, and make
-- MAGIC its `product_id` a foreign key to `kitchen_products`, named `product_reviews_product_fk`.

-- COMMAND ----------

ALTER TABLE product_reviews
ADD CONSTRAINT product_reviews_pk PRIMARY KEY (review_id);

ALTER TABLE product_reviews
ADD CONSTRAINT product_reviews_product_fk FOREIGN KEY (product_id) REFERENCES kitchen_products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** `review_id` is now the primary key. What happens if you add a second review with number 1?
-- MAGIC
-- MAGIC **Task:** Add review **1** again: product 3, customer 25, rating 4, "Second review with number 1", on
-- MAGIC 2026-06-12, no votes. Then show the reviews.

-- COMMAND ----------

INSERT INTO product_reviews VALUES
  (1, 3, 25, 4, 'Second review with number 1', DATE '2026-06-12', NULL);

SELECT *
FROM product_reviews
ORDER BY review_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC It went in: two reviews with number 1. The primary key is a promise you make about the data, not a
-- MAGIC check Databricks runs, so your loads have to keep it true.
-- MAGIC
-- MAGIC **Task:** Delete the review with the text "Second review with number 1".

-- COMMAND ----------

DELETE FROM product_reviews
WHERE comment = 'Second review with number 1';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 8. Managed and external tables
-- MAGIC
-- MAGIC **Concept.** Every table so far is a **managed** table: Unity Catalog decides where the files go, and
-- MAGIC `DROP TABLE` deletes the data too (after the `UNDROP` period). An **external** table points at files in
-- MAGIC a storage location you manage; `DROP TABLE` removes only the table's entry, and the files stay.
-- MAGIC
-- MAGIC **Task:** Show the extended description of `product_reviews`, and find the row `Type`.

-- COMMAND ----------

DESCRIBE TABLE EXTENDED product_reviews;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `Type` is `MANAGED`. `Location` is the folder Unity Catalog chose; you never need to touch it.
-- MAGIC
-- MAGIC **Databricks note.** Free Edition doesn't allow custom storage locations, so this course uses managed
-- MAGIC tables only. On a company workspace, data engineers create external tables over files that other
-- MAGIC systems also read.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 9. Views and temporary views
-- MAGIC
-- MAGIC **Concept.** A **view** is a saved query with a name. It stores no rows: each time you query it, it
-- MAGIC runs its query on the current data. A **temporary view** does the same but exists only until your
-- MAGIC session ends, and only you can see it.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC CREATE OR REPLACE VIEW view_name AS
-- MAGIC SELECT ...;
-- MAGIC ```
-- MAGIC
-- MAGIC ![The view delivered_orders stores only its query; selecting from it runs the query on orders and returns the 197 delivered orders](../images/09_view.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create (or replace) a view `delivered_orders` with the orders whose status is `'delivered'`
-- MAGIC in any case.

-- COMMAND ----------

CREATE OR REPLACE VIEW delivered_orders AS
SELECT *
FROM orders
WHERE lower(status) = 'delivered';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the rows of `delivered_orders`.

-- COMMAND ----------

SELECT count(*) AS delivered
FROM delivered_orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create (or replace) a temporary view `big_payments` with the payments of **300** or more,
-- MAGIC then count its rows.

-- COMMAND ----------

CREATE OR REPLACE TEMPORARY VIEW big_payments AS
SELECT *
FROM payments
WHERE amount >= 300;

SELECT count(*) AS big
FROM big_payments;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** List the views in `sql_course`.

-- COMMAND ----------

SHOW VIEWS IN sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `delivered_orders` is saved in the schema and appears in Catalog Explorer. `big_payments` has
-- MAGIC `isTemporary` set to `true`: it disappears when the notebook's session ends. `_sqldf` is the notebook's
-- MAGIC latest result, kept as a temporary view (module 00).

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 10. A simple SQL function
-- MAGIC
-- MAGIC **Concept.** `CREATE FUNCTION` saves an expression under a name, with typed inputs, so every query
-- MAGIC cleans or computes a value the same way. This one cleans the product categories: `trim` the spaces,
-- MAGIC then `initcap` the case.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC CREATE OR REPLACE FUNCTION function_name(input_name TYPE)
-- MAGIC RETURNS TYPE
-- MAGIC COMMENT 'what it does'
-- MAGIC RETURN expression;
-- MAGIC ```
-- MAGIC
-- MAGIC ![clean_category turns 'kitchen ' into Kitchen and 'garden' into Garden; NULL stays NULL](../images/09_function.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create (or replace) a function `clean_category` that takes a text `category` and returns it
-- MAGIC without spaces at the ends and with a capital first letter, described as "Category without spaces, in
-- MAGIC title case".

-- COMMAND ----------

CREATE OR REPLACE FUNCTION clean_category(category STRING)
RETURNS STRING
COMMENT 'Category without spaces, in title case'
RETURN initcap(trim(category));

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For products **1, 4, 12 and 16**, show the category as stored and cleaned with
-- MAGIC `clean_category`, as `clean`.

-- COMMAND ----------

SELECT product_id,
       category,
       clean_category(category) AS clean
FROM products
WHERE product_id IN (1, 4, 12, 16)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Describe the function `clean_category`.

-- COMMAND ----------

DESCRIBE FUNCTION clean_category;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the products per cleaned category, as `products`.

-- COMMAND ----------

SELECT clean_category(category) AS category,
       count(*) AS products
FROM products
GROUP BY ALL
ORDER BY category;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Five categories plus the `NULL` group, instead of the seven spellings in the raw data.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `CREATE SCHEMA` and `CREATE TABLE` make objects; `NOT NULL` and `COMMENT` belong in the definition.
-- MAGIC - CTAS creates a table from a query; `OR REPLACE` replaces it, `IF NOT EXISTS` leaves it alone.
-- MAGIC - `INSERT INTO` appends, so running it twice adds rows twice; `INSERT OVERWRITE` replaces.
-- MAGIC - `UPDATE` and `DELETE` change the rows matched by `WHERE`; `TRUNCATE` empties the table.
-- MAGIC - `ALTER TABLE` adds columns, renames them (after turning on column mapping) and adds comments.
-- MAGIC - `UNDROP TABLE` brings back a dropped table for 7 days by default.
-- MAGIC - `NOT NULL` and `CHECK` are enforced; primary and foreign keys are informational.
-- MAGIC - Managed tables keep their files where Unity Catalog decides; external tables point at your own.
-- MAGIC - A view saves a query, not rows; a temporary view lasts one session.
-- MAGIC - `CREATE FUNCTION` names an expression so every query uses it the same way.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Create (or replace) a table `gold_customers` with the customers whose loyalty tier is
-- MAGIC `'Gold'`, then count its rows.

-- COMMAND ----------

CREATE OR REPLACE TABLE gold_customers AS
SELECT *
FROM customers
WHERE loyalty_tier = 'Gold';

SELECT count(*) AS gold
FROM gold_customers;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** In `product_reviews`, set `helpful_votes` to 0 for every review that has no votes yet,
-- MAGIC then show the reviews.

-- COMMAND ----------

UPDATE product_reviews
SET helpful_votes = 0
WHERE helpful_votes IS NULL;

SELECT *
FROM product_reviews
ORDER BY review_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Create (or replace) a view `order_totals` with each order's total (quantity × unit price ×
-- MAGIC (1 − discount), added up over its lines, rounded to 2 decimals) as `order_total`, then show the 5
-- MAGIC largest orders.

-- COMMAND ----------

CREATE OR REPLACE VIEW order_totals AS
SELECT order_id,
       round(sum(quantity * unit_price * (1 - discount)), 2) AS order_total
FROM order_items
GROUP BY order_id;

SELECT *
FROM order_totals
ORDER BY order_total DESC
LIMIT 5;