-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 10 · MERGE and table history
-- MAGIC
-- MAGIC **What you will learn:** how to bring a table up to date from a new snapshot with one `MERGE`
-- MAGIC statement: update what changed, add what is new, remove what has gone; how Delta keeps every version
-- MAGIC of a table; how to read an old version; and how to undo a bad change.
-- MAGIC
-- MAGIC ![Module 10 overview: Bring a table up to date; Every version is kept; Read the past; Undo a mistake](../images/10_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The supplier sends the full product list every day. The next cell creates day 2's list as the table
-- MAGIC `products_day2`.
-- MAGIC
-- MAGIC **Task:** Create the table `products_day2` with day 2's product list.

-- COMMAND ----------

-- Run this cell as it is.
CREATE OR REPLACE TABLE products_day2 (
  product_id   INT,
  product_name STRING,
  category     STRING,
  unit_price   DECIMAL(10,2),
  is_active    BOOLEAN
);

INSERT INTO products_day2 VALUES
  (1, 'Chef Knife', 'Kitchen', 45.00, true),
  (2, 'Cast Iron Pan', 'Kitchen', 39.50, true),
  (3, 'Coffee Grinder', 'Kitchen', 59.99, true),
  (4, 'Glass Storage Jars (set of 4)', 'kitchen ', 18.00, true),
  (5, 'Linen Cushion', 'Home', 24.00, true),
  (6, 'Table Lamp', 'Home', 52.00, true),
  (7, 'Wool Throw', 'Home', 65.00, true),
  (8, 'Wall Clock', 'Home', 29.95, true),
  (9, 'Garden Gloves', 'Garden', 13.50, true),
  (10, 'Pruning Shears', 'Garden', 22.00, true),
  (11, 'Seed Starter Kit', 'Garden', 15.75, true),
  (12, 'Watering Can', 'garden', 19.99, false),
  (13, 'Wireless Earbuds', 'Electronics', 79.00, true),
  (14, 'Phone Charger', 'Electronics', 17.00, true),
  (15, 'Bluetooth Speaker', 'Electronics', 55.00, true),
  (16, 'Smart Plug', NULL, 14.99, true),
  (17, 'SQL for Beginners', 'Books', 31.00, true),
  (18, 'Data Pipelines Handbook', 'Books', 42.00, true),
  (19, 'Cookbook: Weeknight Dinners', 'Books', 21.50, true),
  (21, 'Herb Planter', 'Garden', 27.00, true),
  (22, 'USB-C Cable', 'Electronics', 9.50, true);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The table to keep up to date is `products_current`, a copy of `products`. The course table `products`
-- MAGIC itself never changes, so the other modules keep their results.
-- MAGIC
-- MAGIC **Task:** Drop `products_current` if it exists, then create it as a copy of `products`.

-- COMMAND ----------

DROP TABLE IF EXISTS products_current;

CREATE TABLE products_current AS
SELECT *
FROM products;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Dropping first means the table starts a fresh history each time you run this notebook.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. MERGE INTO as an upsert
-- MAGIC
-- MAGIC **Concept.** `MERGE INTO target USING source ON condition` compares each source row with the target.
-- MAGIC `WHEN MATCHED` says what to do when a row is in both, usually `UPDATE`. `WHEN NOT MATCHED` says what
-- MAGIC to do with a source row the target doesn't have, usually `INSERT`. Updating or inserting in one step is
-- MAGIC called an **upsert**.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC MERGE INTO target AS t
-- MAGIC USING source AS s
-- MAGIC   ON t.key = s.key
-- MAGIC WHEN MATCHED THEN
-- MAGIC   UPDATE SET *
-- MAGIC WHEN NOT MATCHED THEN
-- MAGIC   INSERT *;
-- MAGIC ```
-- MAGIC
-- MAGIC ![MERGE of products_day2 into products_current: products 6, 9, 14 and 17 match and get their new prices; products 21 and 22 aren't in the target and are inserted](../images/10_merge.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show products **6, 9, 14, 17, 20, 21 and 22** in `products_current`.

-- COMMAND ----------

SELECT *
FROM products_current
WHERE product_id IN (6, 9, 14, 17, 20, 21, 22)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the same products in `products_day2`.

-- COMMAND ----------

SELECT *
FROM products_day2
WHERE product_id IN (6, 9, 14, 17, 20, 21, 22)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Day 2 has new prices for products 6, 9, 14 and 17, two new products, 21 and 22, and no product 20.
-- MAGIC
-- MAGIC **Task:** Merge `products_day2` into `products_current` on `product_id`: when a product is in both and
-- MAGIC its price differs, take the new price; when a product is only in `products_day2`, insert it.

-- COMMAND ----------

MERGE INTO products_current AS t
USING products_day2 AS s
  ON t.product_id = s.product_id
WHEN MATCHED AND t.unit_price <> s.unit_price THEN
  UPDATE SET t.unit_price = s.unit_price
WHEN NOT MATCHED THEN
  INSERT *;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The result counts the rows: 4 updated, 2 inserted. `AND t.unit_price <> s.unit_price` keeps the
-- MAGIC other 15 matched products as they are; without it, `UPDATE` would rewrite all 19.
-- MAGIC
-- MAGIC **Task:** Show products **6, 9, 14, 17, 20, 21 and 22** in `products_current` again.

-- COMMAND ----------

SELECT *
FROM products_current
WHERE product_id IN (6, 9, 14, 17, 20, 21, 22)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC New prices, two new products. Product 20 is still here: a plain upsert never removes anything.
-- MAGIC
-- MAGIC **Common mistake.** A source with two rows for the same key. `MERGE` can't decide which one to apply,
-- MAGIC so it fails with `[DELTA_MULTIPLE_SOURCE_ROW_MATCHING_TARGET_ROW_IN_MERGE]`. Remove the duplicates from
-- MAGIC the source first, for example with `QUALIFY row_number() ... = 1`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. WHEN NOT MATCHED BY SOURCE
-- MAGIC
-- MAGIC **Concept.** `WHEN NOT MATCHED BY SOURCE` handles target rows that aren't in the source: products the
-- MAGIC supplier no longer lists. You can `DELETE` them, or `UPDATE` them, for example to mark them inactive
-- MAGIC and keep their history.
-- MAGIC
-- MAGIC ![Product 20 is in products_current but not in products_day2, so WHEN NOT MATCHED BY SOURCE deletes it](../images/10_not_matched_by_source.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Merge `products_day2` into `products_current` again on `product_id`, and delete the products
-- MAGIC that are no longer in `products_day2`.

-- COMMAND ----------

MERGE INTO products_current AS t
USING products_day2 AS s
  ON t.product_id = s.product_id
WHEN NOT MATCHED BY SOURCE THEN
  DELETE;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the products in `products_current`, and check that product **20** is gone.

-- COMMAND ----------

SELECT count(*) AS products,
       count_if(product_id = 20) AS product_20
FROM products_current;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 21 products, the same as day 2's list. The three `WHEN` clauses can also go in one `MERGE`; they were
-- MAGIC split here so you can see each one work.
-- MAGIC
-- MAGIC **Databricks note.** Use `WHEN NOT MATCHED BY SOURCE` only when the source is a **full** snapshot. If
-- MAGIC the source holds only the changes, every row it doesn't mention would be deleted.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. DESCRIBE HISTORY
-- MAGIC
-- MAGIC **Concept.** Every change to a Delta table creates a new **version**. `DESCRIBE HISTORY` lists them:
-- MAGIC the version number, when, who, which operation, and its numbers (`operationMetrics`).
-- MAGIC
-- MAGIC ![The history of products_current: version 0 CREATE TABLE AS SELECT, version 1 the upsert MERGE, version 2 an OPTIMIZE Databricks ran by itself, version 3 the delete MERGE](../images/10_history.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the history of `products_current`.

-- COMMAND ----------

DESCRIBE HISTORY products_current;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Newest first: the delete `MERGE`, the upsert `MERGE`, and version 0, the table's creation.
-- MAGIC `operationMetrics` repeats the counts the `MERGE` cells showed.
-- MAGIC
-- MAGIC There is also an `OPTIMIZE` you didn't run (`auto -> true` in `operationParameters`). After the first
-- MAGIC `MERGE` left the table with small files, Databricks compacted them by itself. It changes how the data is
-- MAGIC stored, not the rows, but it takes a version number.
-- MAGIC
-- MAGIC **Common mistake.** Assuming version numbers. Version 0 is always the creation; after that, read the
-- MAGIC number from `DESCRIBE HISTORY` before you use it in a query or a `RESTORE`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. Time travel
-- MAGIC
-- MAGIC **Concept.** `VERSION AS OF n` after a table name reads the table as it was at version `n`; `TIMESTAMP
-- MAGIC AS OF '...'` reads it as it was at a moment in time. This is **time travel**: nothing is copied, Delta
-- MAGIC keeps the old files for a while.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT * FROM table_name VERSION AS OF 0;
-- MAGIC SELECT * FROM table_name TIMESTAMP AS OF '2026-07-01 09:00:00';
-- MAGIC ```
-- MAGIC
-- MAGIC ![products_current at version 0 has product 6 at 49.00 and product 20; the current version has product 6 at 52.00, product 21, and no product 20](../images/10_time_travel.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show products **6, 20 and 21** in `products_current` as it was at version **0**.

-- COMMAND ----------

SELECT *
FROM products_current VERSION AS OF 0
WHERE product_id IN (6, 20, 21)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The table before the merges: product 6 at 49.00, product 20 still there, no product 21.
-- MAGIC
-- MAGIC To use `TIMESTAMP AS OF`, copy a `timestamp` from the history and put it in quotes; you get the version
-- MAGIC that was current at that moment.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. RESTORE
-- MAGIC
-- MAGIC **Concept.** `RESTORE TABLE name TO VERSION AS OF n` puts the table back as it was at version `n`. The
-- MAGIC restore is itself a new version, so the history still shows the mistake and the fix.
-- MAGIC
-- MAGIC ![products_current: at version 3 products 6, 9 and 21 cost 52.00, 13.50 and 27.00; a bad UPDATE without WHERE sets every price to 0 as version 4; RESTORE TO VERSION AS OF 3 brings the prices back as version 5](../images/10_restore.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Simulate a bad change: set the price of every product in `products_current` to **0**, then
-- MAGIC show products **6, 9 and 21**.

-- COMMAND ----------

UPDATE products_current
SET unit_price = 0;

SELECT *
FROM products_current
WHERE product_id IN (6, 9, 21)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Every price is 0: the `UPDATE` had no `WHERE`.
-- MAGIC
-- MAGIC **Task:** Restore `products_current` to version **3**, the delete `MERGE` in the history of section 3,
-- MAGIC then show products **6, 9 and 21**.

-- COMMAND ----------

RESTORE TABLE products_current TO VERSION AS OF 3;

SELECT *
FROM products_current
WHERE product_id IN (6, 9, 21)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The prices from after the merges are back. If your history has different numbers, use the version of
-- MAGIC the delete `MERGE`.
-- MAGIC
-- MAGIC **Task:** Show the version number and operation of each version of `products_current`, oldest first.

-- COMMAND ----------

SELECT version,
       operation
FROM (DESCRIBE HISTORY products_current)
ORDER BY version;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The bad `UPDATE` and the `RESTORE` are the two newest versions. Nothing is erased from the history: the
-- MAGIC mistake and the fix are both there.
-- MAGIC
-- MAGIC **Databricks note.** Old versions don't stay forever. `VACUUM` removes data files that no version newer
-- MAGIC than the retention period (7 days by default) still needs, and after that you can't time travel or
-- MAGIC restore to the versions those files belonged to.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. DESCRIBE DETAIL
-- MAGIC
-- MAGIC **Concept.** `DESCRIBE DETAIL` shows one row about the table itself: its format, where its files are,
-- MAGIC how many files and bytes, when it was created and last changed.
-- MAGIC
-- MAGIC **Task:** Show the details of `products_current`.

-- COMMAND ----------

DESCRIBE DETAIL products_current;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `format` is `delta`; `numFiles` and `sizeInBytes` are the files the current version uses. The history
-- MAGIC answers "what happened", the detail answers "what is there now".

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `MERGE INTO ... USING ... ON` updates matched rows and inserts new ones in one statement.
-- MAGIC - A condition after `WHEN MATCHED AND ...` limits which matched rows change.
-- MAGIC - `WHEN NOT MATCHED BY SOURCE` deletes or updates target rows missing from a full snapshot.
-- MAGIC - Every change to a Delta table is a version; `DESCRIBE HISTORY` lists them.
-- MAGIC - `VERSION AS OF` and `TIMESTAMP AS OF` read an older version.
-- MAGIC - `RESTORE TABLE ... TO VERSION AS OF` undoes a bad change, as a new version.
-- MAGIC - `DESCRIBE DETAIL` describes the table's current files.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the products that are in version **0** of `products_current` but not in the current
-- MAGIC version, using `EXCEPT` on `product_id`.

-- COMMAND ----------

SELECT product_id
FROM products_current VERSION AS OF 0
EXCEPT
SELECT product_id
FROM products_current;