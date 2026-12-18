-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 11 · Loading files
-- MAGIC
-- MAGIC **What you will learn:** where files live in Unity Catalog (volumes); how to upload a file; how to
-- MAGIC create a table from a file in the UI; how to query CSV and JSON files directly with `read_files`; how to create a
-- MAGIC table from files; and how to load files with `COPY INTO` so that running the load again adds nothing
-- MAGIC twice.
-- MAGIC
-- MAGIC ![Module 11 overview: Volumes; Load in the UI; Read files with SQL; Load into tables](../images/11_overview.png)
-- MAGIC
-- MAGIC The setup notebook, `00_start_here_and_setup`, already wrote the two course files into the volume
-- MAGIC `raw`, each in its own folder: `products/products_day2.csv` and `events/events.json`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ![Files go into the volume raw, one folder per kind of file, and read_files or COPY INTO load them into tables](../images/11_data_flow.png)
-- MAGIC
-- MAGIC The picture shows where the course's files go: into a folder of the volume `raw`, then into tables.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Volumes
-- MAGIC
-- MAGIC **Concept.** A **volume** is a Unity Catalog object that holds files (CSV, JSON, images, anything)
-- MAGIC instead of rows. It sits in a schema next to the tables, and every file in it has a path:
-- MAGIC `/Volumes/catalog/schema/volume/folder/file`. Keep each kind of file in its own folder: then a query
-- MAGIC or a load can name the folder and read every file in it, today's and tomorrow's.
-- MAGIC
-- MAGIC ![The path /Volumes/workspace/sql_course/raw/products/products_day2.csv: the catalog workspace, the schema sql_course, the volume raw, the folder products, then the file name](../images/11_volume_path.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Create the volume `raw` in `sql_course` if it doesn't exist, described as "Files to load into
-- MAGIC the course tables".

-- COMMAND ----------

CREATE VOLUME IF NOT EXISTS raw
COMMENT 'Files to load into the course tables';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The setup notebook already created `raw`, so this cell changes nothing: `IF NOT EXISTS` makes it safe to
-- MAGIC run again.
-- MAGIC
-- MAGIC **Task:** List the volume `raw`.

-- COMMAND ----------

LIST '/Volumes/workspace/sql_course/raw/';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Two folders, `events/` and `products/`.
-- MAGIC
-- MAGIC **Task:** List the folder `products` in the volume `raw`.

-- COMMAND ----------

LIST '/Volumes/workspace/sql_course/raw/products/';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC One file, with its size in bytes and the time it was written (`modification_time`, in milliseconds
-- MAGIC since 1970).
-- MAGIC
-- MAGIC To add your own files, upload them in the UI: in the sidebar, click **New**, then **Add or upload
-- MAGIC data**, then **Upload files to a volume**; drag the files in, and under **Destination volume** choose
-- MAGIC the volume and folder. You can also open the volume in **Catalog** (Catalog Explorer) and click **Add
-- MAGIC data** › **Upload files to a volume**. Uploads through the UI can be up to 5 GB per file.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. Create a table from the upload UI
-- MAGIC
-- MAGIC **Concept.** Catalog Explorer can turn a file in a volume into a table without any SQL: it reads the
-- MAGIC file, guesses the column types, shows a preview, and lets you change names and types before it creates
-- MAGIC the table.
-- MAGIC
-- MAGIC **Task:** Create a table `products_day2_ui` from `products_day2.csv` in the UI:
-- MAGIC
-- MAGIC 1. In **Catalog**, open `workspace` › `sql_course` › `raw`, then the folder `products`.
-- MAGIC 2. Select `products_day2.csv` and click **Create table**.
-- MAGIC 3. In the dialog, keep **Create new table**, check that the catalog is `workspace` and the schema
-- MAGIC    `sql_course`, and name the table `products_day2_ui`.
-- MAGIC 4. Look at the preview: change the type of `unit_price` to `DECIMAL(10,2)` if it was guessed as
-- MAGIC    `DOUBLE`.
-- MAGIC 5. Click **Create table**. Catalog Explorer opens the new table.
-- MAGIC
-- MAGIC This needs a running SQL warehouse; Free Edition's one starts by itself.
-- MAGIC
-- MAGIC The UI is quick for a one-off file. For a load that runs every day, write it in SQL, as in the next
-- MAGIC sections, so it can be scheduled and re-run.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. read_files
-- MAGIC
-- MAGIC **Concept.** `read_files('path', format => '...')` reads files as if they were a table, without loading
-- MAGIC them anywhere. It works out the columns and their types from the files; `header => true` takes the CSV's
-- MAGIC first line as the column names. Give it a folder and it reads every file in the folder. It adds a
-- MAGIC column `_rescued_data` that collects any value that didn't
-- MAGIC fit its column.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT *
-- MAGIC FROM read_files('/Volumes/catalog/schema/volume/folder/',
-- MAGIC                 format => 'csv',
-- MAGIC                 header => true);
-- MAGIC ```
-- MAGIC
-- MAGIC ![The CSV text 4,Glass Storage Jars (set of 4),kitchen ,18.00,true becomes a row with product_id 4 as int, unit_price 18.0 as double, and an empty _rescued_data](../images/11_read_files.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Read the folder `products` of the volume `raw` with `read_files`, as CSV with a header line.

-- COMMAND ----------

SELECT *
FROM read_files('/Volumes/workspace/sql_course/raw/products/',
                format => 'csv',
                header => true);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 21 products. The prices show as `45.0`, not `45.00`: `read_files` guessed `unit_price` as a `DOUBLE`.
-- MAGIC
-- MAGIC **Task:** Show the types of the columns that `read_files` guessed, with `DESCRIBE QUERY`.

-- COMMAND ----------

DESCRIBE QUERY
SELECT *
FROM read_files('/Volumes/workspace/sql_course/raw/products/',
                format => 'csv',
                header => true);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Read the folder again, and tell `read_files` that `unit_price` is `DECIMAL(10,2)` with
-- MAGIC `schemaHints`. Show products **4 and 16**.

-- COMMAND ----------

SELECT *
FROM read_files('/Volumes/workspace/sql_course/raw/products/',
                format => 'csv',
                header => true,
                schemaHints => 'unit_price DECIMAL(10,2)')
WHERE product_id IN (4, 16)
ORDER BY product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Money as `DECIMAL` again, `18.00`. The empty category of product 16 became `NULL`; the trailing space
-- MAGIC in product 4's `'kitchen '` is still there: files bring their mess with them.
-- MAGIC
-- MAGIC **Task:** Count the events in the folder `events`, read with `read_files` as JSON.

-- COMMAND ----------

SELECT count(*) AS events
FROM read_files('/Volumes/workspace/sql_course/raw/events/',
                format => 'json');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 150 events, one JSON object per line. Module 12 looks inside them.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. CTAS from files
-- MAGIC
-- MAGIC **Concept.** Put `read_files` after `FROM` in a CTAS and the file becomes a Delta table: the data is
-- MAGIC copied in once, and later queries no longer read the file.
-- MAGIC
-- MAGIC **Task:** Create (or replace) a table `products_day2_files` from the folder `products`, with `unit_price`
-- MAGIC as `DECIMAL(10,2)`, without the `_rescued_data` column.

-- COMMAND ----------

CREATE OR REPLACE TABLE products_day2_files AS
SELECT * EXCEPT (_rescued_data)
FROM read_files('/Volumes/workspace/sql_course/raw/products/',
                format => 'csv',
                header => true,
                schemaHints => 'unit_price DECIMAL(10,2)');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `SELECT * EXCEPT (column)` is Databricks shorthand for every column but the ones listed.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. COPY INTO
-- MAGIC
-- MAGIC **Concept.** `COPY INTO table FROM 'folder'` loads the files of a folder into an existing table, and
-- MAGIC remembers which files it has loaded. Run it again and it skips them: only new files are added. A load
-- MAGIC you can run again without duplicating rows is called **idempotent**.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC COPY INTO table_name
-- MAGIC FROM (SELECT CAST(column AS TYPE) AS column, ... FROM '/Volumes/.../folder/')
-- MAGIC FILEFORMAT = CSV
-- MAGIC FORMAT_OPTIONS ('header' = 'true');
-- MAGIC ```
-- MAGIC
-- MAGIC ![The first COPY INTO loads the 21 rows of products_day2.csv; the second finds the file already loaded and adds 0 rows](../images/11_copy_into.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Drop `products_loaded` if it exists, then create it as an empty table with the same columns
-- MAGIC and types as `products`.

-- COMMAND ----------

-- Run this cell as it is.
DROP TABLE IF EXISTS products_loaded;

CREATE TABLE products_loaded (
  product_id   INT,
  product_name STRING,
  category     STRING,
  unit_price   DECIMAL(10,2),
  is_active    BOOLEAN
);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Load the folder `products` of the volume `raw` into `products_loaded` with `COPY INTO`,
-- MAGIC converting each column to the table's type.

-- COMMAND ----------

COPY INTO products_loaded
FROM (SELECT CAST(product_id AS INT) AS product_id,
             product_name,
             category,
             CAST(unit_price AS DECIMAL(10,2)) AS unit_price,
             CAST(is_active AS BOOLEAN) AS is_active
      FROM '/Volumes/workspace/sql_course/raw/products/')
FILEFORMAT = CSV
FORMAT_OPTIONS ('header' = 'true');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 21 rows inserted. Without `FORMAT_OPTIONS ('inferSchema' = 'true')`, every CSV value is read as text,
-- MAGIC and the `CAST`s turn it into the table's types.
-- MAGIC
-- MAGIC **Predict:** You run exactly the same `COPY INTO` again. How many rows does it add?
-- MAGIC
-- MAGIC **Task:** Run the same `COPY INTO` again, then count the rows of `products_loaded`.

-- COMMAND ----------

COPY INTO products_loaded
FROM (SELECT CAST(product_id AS INT) AS product_id,
             product_name,
             category,
             CAST(unit_price AS DECIMAL(10,2)) AS unit_price,
             CAST(is_active AS BOOLEAN) AS is_active
      FROM '/Volumes/workspace/sql_course/raw/products/')
FILEFORMAT = CSV
FORMAT_OPTIONS ('header' = 'true');

SELECT count(*) AS products
FROM products_loaded;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Still 21. The second run found the file already loaded and skipped it. Compare `INSERT INTO` in module
-- MAGIC 09, which added the same row twice.
-- MAGIC
-- MAGIC **Common mistake.** Letting `COPY INTO` guess the types with `'inferSchema' = 'true'` into a table
-- MAGIC whose types differ. The CSV prices are guessed as `DOUBLE`, the table has `DECIMAL(10,2)`, and the load
-- MAGIC fails:
-- MAGIC
-- MAGIC ```text
-- MAGIC [DELTA_FAILED_TO_MERGE_FIELDS] Failed to merge fields 'unit_price' and 'unit_price'.
-- MAGIC ```
-- MAGIC
-- MAGIC Cast each column in a `SELECT`, as above.
-- MAGIC
-- MAGIC **Databricks note.** `COPY INTO` suits folders that receive new files now and then. For a folder that
-- MAGIC receives files all the time, Databricks has Auto Loader, which this course doesn't cover.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - A volume holds files in Unity Catalog, at `/Volumes/catalog/schema/volume/`; keep each kind of
-- MAGIC   file in its own folder.
-- MAGIC - Files are uploaded through **New** › **Add or upload data**, or from the volume in Catalog Explorer.
-- MAGIC - Catalog Explorer can create a table from a file, with a preview to fix names and types.
-- MAGIC - `read_files` queries CSV and JSON files directly, a whole folder at a time; `schemaHints` corrects a
-- MAGIC   guessed type.
-- MAGIC - A CTAS from `read_files` copies a file into a Delta table.
-- MAGIC - `COPY INTO` loads only the files it hasn't loaded before, so it can be run again safely.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** With `read_files`, count the events in the folder `events` per `event_type`, as `events`.

-- COMMAND ----------

SELECT event_type,
       count(*) AS events
FROM read_files('/Volumes/workspace/sql_course/raw/events/',
                format => 'json')
GROUP BY event_type
ORDER BY events DESC;