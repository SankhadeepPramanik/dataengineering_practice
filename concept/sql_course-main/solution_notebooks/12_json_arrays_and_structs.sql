-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 12 · JSON, arrays and structs
-- MAGIC
-- MAGIC **What you will learn:** how to read fields out of JSON text; how to turn JSON into typed columns
-- MAGIC (structs and arrays); how to work with arrays and turn them into rows with `explode`; the `VARIANT`
-- MAGIC type for data without a fixed shape; and how to load a JSON file into a table.
-- MAGIC
-- MAGIC ![Module 12 overview: JSON as text; Structs; Arrays; VARIANT; Load a JSON file](../images/12_overview.png)
-- MAGIC
-- MAGIC This module reads `events.json` from the folder `events` of the volume `raw`, written by the setup
-- MAGIC notebook.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Every line of `events.json` is one website event, written as JSON: an id, the customer, the event type
-- MAGIC and time, a `device` object, and an `items` list. Many systems store such JSON as plain text in a
-- MAGIC column. The next cell builds that situation: a table with one text column, `raw_json`.
-- MAGIC
-- MAGIC **Task:** Create (or replace) a table `events_json` with one row per line of `events.json`, read as
-- MAGIC text, in a column `raw_json`.

-- COMMAND ----------

CREATE OR REPLACE TABLE events_json AS
SELECT value AS raw_json
FROM read_files('/Volumes/workspace/sql_course/raw/events/',
                format => 'text');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show 5 events from `events_json`.

-- COMMAND ----------

SELECT *
FROM events_json
LIMIT 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Each row holds one whole event as text. The cells below use four events chosen to show every case:
-- MAGIC e0001 has one item, e0002 three, e0028 none (an empty list `[]`), and e0113 has no `device` at all.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. JSON strings and the `:` operator
-- MAGIC
-- MAGIC **Concept.** `column:field` reads a field out of JSON text. A `.` goes into a nested object
-- MAGIC (`raw_json:device.os`) and `[n]` picks a list element, counting from 0 (`raw_json:items[0]`). The
-- MAGIC result is text; add `::INT` (or another type) to convert it. A field that isn't there gives `NULL`.
-- MAGIC
-- MAGIC ![raw_json:device.os reads Android from e0001's JSON; e0113 has no device, so the result is NULL; raw_json:items[0].product_id is 17 for e0001 and NULL for e0028's empty list](../images/12_json_path.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For events **e0001, e0002, e0028 and e0113**, show the `event_id`, the `event_type`, the
-- MAGIC `customer_id` as a whole number, the device's `os`, and the `product_id` of the first item as
-- MAGIC `first_product`, all read from `raw_json`.

-- COMMAND ----------

SELECT raw_json:event_id AS event_id,
       raw_json:event_type AS event_type,
       raw_json:customer_id::INT AS customer_id,
       raw_json:device.os AS os,
       raw_json:items[0].product_id AS first_product
FROM events_json
WHERE raw_json:event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC e0113 has no device, so `os` is `NULL`; e0028's list is empty, so `first_product` is `NULL`. No
-- MAGIC error in either case.
-- MAGIC
-- MAGIC **Databricks note.** The `:` operator is Databricks SQL. Other databases use functions such as
-- MAGIC `json_extract`; Databricks also has `get_json_object(raw_json, '$.device.os')`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. from_json and structs
-- MAGIC
-- MAGIC **Concept.** `from_json(text, schema)` parses the JSON once into typed values. An object becomes a
-- MAGIC **struct**: one column holding named fields, read with a dot (`device.os`). A list becomes an
-- MAGIC **array**. `schema_of_json` suggests a schema from an example.
-- MAGIC
-- MAGIC ![from_json turns e0001's JSON text into a struct with typed fields: event_time as a TIMESTAMP, device as a struct of type and os, items as an array of structs](../images/12_struct.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the schema that `schema_of_json` suggests for event **e0002**.

-- COMMAND ----------

SELECT schema_of_json(raw_json) AS suggested_schema
FROM events_json
WHERE raw_json:event_id = 'e0002';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The suggestion uses `BIGINT` for numbers and keeps `event_time` as text. The schema below uses `INT`
-- MAGIC and reads `event_time` as a `TIMESTAMP`.
-- MAGIC
-- MAGIC **Task:** For events **e0001, e0002, e0028 and e0113**, parse `raw_json` with `from_json` and this
-- MAGIC schema, as `e`:
-- MAGIC `event_id STRING, customer_id INT, event_type STRING, event_time TIMESTAMP, device STRUCT<type: STRING, os: STRING>, items ARRAY<STRUCT<product_id: INT, qty: INT>>`

-- COMMAND ----------

SELECT from_json(raw_json,
                 'event_id STRING, customer_id INT, event_type STRING, event_time TIMESTAMP, device STRUCT<type: STRING, os: STRING>, items ARRAY<STRUCT<product_id: INT, qty: INT>>') AS e
FROM events_json
WHERE raw_json:event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY raw_json:event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC One column, `e`, holding a struct per row: all the fields of the event, typed.
-- MAGIC
-- MAGIC **Task:** Create (or replace) a table `events_parsed` with one column per field of the parsed struct,
-- MAGIC using `e.*`.

-- COMMAND ----------

CREATE OR REPLACE TABLE events_parsed AS
SELECT e.*
FROM (SELECT from_json(raw_json,
                       'event_id STRING, customer_id INT, event_type STRING, event_time TIMESTAMP, device STRUCT<type: STRING, os: STRING>, items ARRAY<STRUCT<product_id: INT, qty: INT>>') AS e
      FROM events_json);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For events **e0001, e0002, e0028 and e0113** in `events_parsed`, show the `event_id`, the
-- MAGIC `event_time`, the whole `device`, and the device's `type` and `os`.

-- COMMAND ----------

SELECT event_id,
       event_time,
       device,
       device.type AS device_type,
       device.os AS os
FROM events_parsed
WHERE event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `device` is a struct; `device.type` and `device.os` are ordinary text columns. e0113's `device` is
-- MAGIC `NULL`, and so are its fields.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. Arrays and explode
-- MAGIC
-- MAGIC **Concept.** An **array** holds a list of values in one column. `size(array)` counts the elements;
-- MAGIC `element_at(array, n)` returns the `n`th, counting from 1; `array_contains(array, value)` tests for a
-- MAGIC value. For an array of structs, `items.product_id` gives the array of that field.
-- MAGIC
-- MAGIC **Task:** For events **e0001, e0002, e0028 and e0113**, show the `items`, their number as
-- MAGIC `item_count`, the first item as `first_item` (with `try_element_at`), and whether product 17 is
-- MAGIC among them as `has_product_17`.

-- COMMAND ----------

SELECT event_id,
       items,
       size(items) AS item_count,
       try_element_at(items, 1) AS first_item,
       array_contains(items.product_id, 17) AS has_product_17
FROM events_parsed
WHERE event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC e0028's list is empty: `size` is 0 and `first_item` is `NULL`.
-- MAGIC
-- MAGIC **Common mistake.** `element_at` on a position the array doesn't have. With ANSI mode on (module 03),
-- MAGIC `element_at(items, 1)` on e0028's empty list fails:
-- MAGIC
-- MAGIC ```text
-- MAGIC [INVALID_ARRAY_INDEX] The index 1 is out of bounds. The array has 0 elements. Use the SQL function
-- MAGIC `get()` to tolerate accessing element at invalid index and return NULL instead. SQLSTATE: 22003
-- MAGIC ```
-- MAGIC
-- MAGIC `try_element_at` returns `NULL` instead.
-- MAGIC
-- MAGIC ![explode turns e0002's list of three items into three rows; e0028's empty list gives no row with explode and one row with NULL with explode_outer](../images/12_explode.png)
-- MAGIC
-- MAGIC **Concept.** `explode(array)` turns each element of the array into its own row; the other columns are
-- MAGIC repeated. A row whose array is empty or `NULL` produces no rows. `explode_outer` keeps it, with
-- MAGIC `NULL`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** e0001 has one item, e0002 three, e0028 none, e0113 one. How many rows does `explode`
-- MAGIC return?
-- MAGIC
-- MAGIC **Task:** For events **e0001, e0002, e0028 and e0113**, show one row per item with `explode`, as
-- MAGIC `item`.

-- COMMAND ----------

SELECT event_id,
       explode(items) AS item
FROM events_parsed
WHERE event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Five rows: 1 + 3 + 0 + 1. e0028 has disappeared.
-- MAGIC
-- MAGIC **Task:** Do the same with `explode_outer`.

-- COMMAND ----------

SELECT event_id,
       explode_outer(items) AS item
FROM events_parsed
WHERE event_id IN ('e0001', 'e0002', 'e0028', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Six rows: e0028 is kept, with `item` set to `NULL`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. VARIANT and parse_json
-- MAGIC
-- MAGIC **Concept.** `VARIANT` is a data type for semi-structured data: it stores JSON in a binary form,
-- MAGIC without a fixed schema, and reads faster than text. `parse_json(text)` makes a `VARIANT`. The `:` paths
-- MAGIC work on it the same way, and return `VARIANT`; cast with `::type` to get a normal value.
-- MAGIC
-- MAGIC ![Three ways to hold the same event: JSON text read with : paths, a struct with a fixed schema, a VARIANT without one](../images/12_three_ways.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For events **e0001 and e0113**, turn `raw_json` into a `VARIANT` with `parse_json`, show its
-- MAGIC type with `typeof`, and read the device's `os` as text and the first item's `qty` as a whole number.

-- COMMAND ----------

SELECT raw_json:event_id AS event_id,
       typeof(parse_json(raw_json)) AS type,
       parse_json(raw_json):device.os::STRING AS os,
       parse_json(raw_json):items[0].qty::INT AS first_qty
FROM events_json
WHERE raw_json:event_id IN ('e0001', 'e0113')
ORDER BY event_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the events per device `os`, read from a `VARIANT`, as `events`.

-- COMMAND ----------

SELECT parse_json(raw_json):device.os::STRING AS os,
       count(*) AS events
FROM events_json
GROUP BY ALL
ORDER BY events DESC;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The two events without a device form the `NULL` group.
-- MAGIC
-- MAGIC **Databricks note.** `VARIANT` needs Databricks Runtime 15.3 or later; serverless compute and SQL
-- MAGIC warehouses have it. Use a struct when the shape is fixed and known, `VARIANT` when it changes or
-- MAGIC varies from row to row.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. Load the events file into a table
-- MAGIC
-- MAGIC **Concept.** `read_files` with `format => 'json'` works out the structs and arrays by itself. A CTAS
-- MAGIC on top of it gives a table with typed columns in one step, without the text stage.
-- MAGIC
-- MAGIC **Task:** Create (or replace) a table `events` from `events.json` with `read_files` as JSON: keep
-- MAGIC `event_id`, `customer_id`, `event_type`, `device` and `items`, and convert `event_time` to a
-- MAGIC timestamp.

-- COMMAND ----------

CREATE OR REPLACE TABLE events AS
SELECT event_id,
       customer_id,
       event_type,
       to_timestamp(event_time) AS event_time,
       device,
       items
FROM read_files('/Volumes/workspace/sql_course/raw/events/',
                format => 'json');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the columns of `events` with their types.

-- COMMAND ----------

DESCRIBE TABLE events;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `device` is a struct and `items` an array of structs, without writing a schema.
-- MAGIC
-- MAGIC **Task:** Count the events per event type and device type, as `events`.

-- COMMAND ----------

SELECT event_type,
       device.type AS device_type,
       count(*) AS events
FROM events
GROUP BY ALL
ORDER BY event_type, device_type;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `column:field.subfield[n]` reads JSON text; the result is text, `NULL` when the field is missing.
-- MAGIC - `from_json(text, schema)` parses JSON into a struct; `schema_of_json` suggests the schema.
-- MAGIC - A struct groups named fields in one column; read them with a dot, or all of them with `.*`.
-- MAGIC - `size`, `try_element_at` and `array_contains` work on arrays; `items.product_id` reads a field
-- MAGIC   from every element.
-- MAGIC - `explode` gives one row per element and drops empty arrays; `explode_outer` keeps them.
-- MAGIC - `parse_json` makes a `VARIANT`, JSON without a fixed schema; cast its paths with `::type`.
-- MAGIC - `read_files` with `format => 'json'` loads JSON straight into structs and arrays.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** From `events`, show the checkout events (type `'checkout'`) that include product **17**.

-- COMMAND ----------

SELECT *
FROM events
WHERE event_type = 'checkout'
  AND array_contains(items.product_id, 17)
ORDER BY event_id;