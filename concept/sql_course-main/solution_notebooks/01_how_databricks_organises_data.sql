-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 01 · How Databricks organises data
-- MAGIC
-- MAGIC **What you will learn:** what a table, a row, a column and a key are; how Databricks names every table
-- MAGIC with three parts, `catalog.schema.table`; how to move around with `USE` and list what exists with
-- MAGIC `SHOW`; and how to write comments in SQL.
-- MAGIC
-- MAGIC ![Module 01 overview: Tables; Three-level names; Look around; Comments](../images/01_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Tables, rows and columns
-- MAGIC
-- MAGIC **Concept.** A **table** stores data in rows and columns. Each **row** is one thing, such as one
-- MAGIC product. Each **column** is one fact about every row, such as its price, and all the values in a
-- MAGIC column have the same **data type** (whole numbers, text, decimals, true or false).
-- MAGIC
-- MAGIC ![The products table: each row is one product, each column one fact about it, and product_id is the key](../images/01_table_anatomy.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show every row and every column of the `products` table. Its full name is
-- MAGIC `workspace.sql_course.products`; section 3 explains the three parts.

-- COMMAND ----------

SELECT *
FROM workspace.sql_course.products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 20 rows and 5 columns. `SELECT *` means "every column". Look at product 4: its category is
-- MAGIC `'kitchen '`, lower case and with a space at the end. The course data is messy on purpose, and later
-- MAGIC modules clean it.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. Keys
-- MAGIC
-- MAGIC **Concept.** A **primary key** (PK) is the column, or columns, that identify one row: `product_id` in
-- MAGIC `products`, `customer_id` in `customers`. A **foreign key** (FK) holds the primary key of a row in
-- MAGIC another table: `orders.customer_id` says which customer placed the order. Keys are how the tables
-- MAGIC connect.
-- MAGIC
-- MAGIC ![The six course tables with their columns: returns points to order_items, order_items and payments point to orders, order_items points to products, orders points to customers, and customers.referred_by points to customers](../images/00_store_tables.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show every row of the `orders` table, full name `workspace.sql_course.orders`. Each order
-- MAGIC stores its customer only as a number, in `customer_id`.

-- COMMAND ----------

SELECT *
FROM workspace.sql_course.orders;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 240 rows, one per order. Customer 35 placed the first two orders.
-- MAGIC
-- MAGIC **Databricks note.** Unity Catalog lets you declare primary and foreign keys on a table, but they are
-- MAGIC **informational**: Databricks does not check them, so a declared key doesn't stop duplicate or
-- MAGIC missing values. The course tables don't declare keys; the keys here are how the data is designed.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. catalog.schema.table
-- MAGIC
-- MAGIC **Concept.** **Unity Catalog** organises data in three levels. A **catalog** holds schemas, a
-- MAGIC **schema** holds tables, and a table's full name is `catalog.schema.table`. On Free Edition your
-- MAGIC catalog is `workspace`, and the course tables are in the schema `sql_course`.
-- MAGIC
-- MAGIC ![workspace.sql_course.customers: the catalog workspace holds the schema sql_course, which holds the six course tables](../images/01_namespace.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** Every table in this course is a **Delta table**. Delta Lake is the default table format
-- MAGIC on Databricks: the data sits in Parquet files, plus a transaction log that records every change to
-- MAGIC the table.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Find out which catalog and schema this notebook is using right now, with the functions
-- MAGIC `current_catalog()` and `current_schema()`.

-- COMMAND ----------

SELECT current_catalog(), current_schema();

-- COMMAND ----------

-- MAGIC %md
-- MAGIC A notebook starts in `workspace.default`.
-- MAGIC
-- MAGIC **Predict:** The current schema is `default`. Will `SELECT * FROM products` work?
-- MAGIC
-- MAGIC **Common mistake.** Using a short table name while the current schema is the wrong one. Databricks
-- MAGIC looks for `products` in `workspace.default`, doesn't find it, and stops with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [TABLE_OR_VIEW_NOT_FOUND] The table or view `products` cannot be found. Verify the spelling and
-- MAGIC correctness of the schema and catalog.
-- MAGIC ```
-- MAGIC
-- MAGIC Use the full name, or set the schema with `USE`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. USE
-- MAGIC
-- MAGIC **Concept.** `USE` sets the current catalog and schema for the rest of the notebook, so short table
-- MAGIC names work.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC USE CATALOG catalog_name;
-- MAGIC USE SCHEMA schema_name;
-- MAGIC USE catalog_name.schema_name;   -- both at once
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `sql_course` in the `workspace` catalog the current schema with one `USE`, then check
-- MAGIC it again with `current_catalog()` and `current_schema()`.

-- COMMAND ----------

USE workspace.sql_course;

SELECT current_catalog(), current_schema();

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Now the short name works. Show every row of `customers`.

-- COMMAND ----------

SELECT *
FROM customers;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 40 customers. Their `signup_date` is text in two formats, some names have extra spaces, and the UK
-- MAGIC is written three ways: more of the deliberate mess.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. SHOW
-- MAGIC
-- MAGIC **Concept.** `SHOW` lists what exists: `SHOW CATALOGS`, `SHOW SCHEMAS IN catalog`,
-- MAGIC `SHOW TABLES IN schema`. Without `IN`, `SHOW TABLES` lists the current schema.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** List every catalog you can see.

-- COMMAND ----------

SHOW CATALOGS;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Your list depends on your workspace: this one has catalogs from other projects. `workspace` is the
-- MAGIC one this course uses, and `samples` and `system` come with Databricks.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** List the schemas in the `workspace` catalog.

-- COMMAND ----------

SHOW SCHEMAS IN workspace;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** List the tables in the current schema.

-- COMMAND ----------

SHOW TABLES;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The six course tables. The row called `_sqldf`, marked `isTemporary`, isn't a table you made: the
-- MAGIC notebook keeps the result of the latest SQL cell under that name.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. Comments in SQL
-- MAGIC
-- MAGIC **Concept.** A **comment** is text Databricks ignores when it runs the query. `--` starts a comment
-- MAGIC that runs to the end of the line; `/* ... */` can cover several lines. Use comments to say why a
-- MAGIC query does what it does.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show every row of `returns`, with a `/* */` comment above the query saying what it shows,
-- MAGIC and a `--` comment at the end of each line.

-- COMMAND ----------

/* Returned order lines:
   one row per line sent back */
SELECT *        -- every column
FROM returns;   -- short name, because the current schema is sql_course

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. Catalog Explorer
-- MAGIC
-- MAGIC **Concept.** **Catalog Explorer** shows the same catalogs, schemas and tables in the workspace UI.
-- MAGIC
-- MAGIC **Task:** Click **Catalog** in the left sidebar. Expand `workspace`, then `sql_course`, and click
-- MAGIC `customers`. Find its columns with their data types, a sample of its rows, and its details, where
-- MAGIC the format says Delta.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - A table stores rows and columns; every value in a column has the same data type.
-- MAGIC - A primary key identifies one row; a foreign key holds the key of a row in another table.
-- MAGIC - Every table has a three-part name, `catalog.schema.table`; the course tables are in
-- MAGIC   `workspace.sql_course`.
-- MAGIC - Tables on Databricks are Delta tables by default.
-- MAGIC - `USE` sets the current catalog and schema, so short table names work.
-- MAGIC - `SHOW CATALOGS`, `SHOW SCHEMAS`, `SHOW TABLES` list what exists.
-- MAGIC - `--` and `/* */` write comments.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the name of the current catalog and the current schema.

-- COMMAND ----------

SELECT current_catalog(), current_schema();

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** List the schemas in the `samples` catalog.

-- COMMAND ----------

SHOW SCHEMAS IN samples;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show every row of `order_items` using its full three-part name, with a comment above the
-- MAGIC query saying what one row of it is.

-- COMMAND ----------

-- One row per product in an order
SELECT *
FROM workspace.sql_course.order_items;