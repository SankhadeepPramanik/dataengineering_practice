-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 03 · Data types, casting and NULLs
-- MAGIC
-- MAGIC **What you will learn:** the data types you will meet every day, why money is `DECIMAL` and not
-- MAGIC `DOUBLE`, how to convert values with `CAST` and `try_cast`, why bad input stops a query, and how
-- MAGIC `NULL` (a missing value) behaves in conditions, sorting and counting.
-- MAGIC
-- MAGIC ![Module 03 overview: Data types; Converting types; NULL; Handling NULLs](../images/03_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Common data types
-- MAGIC
-- MAGIC **Concept.** Every column has one **data type**, and every value in it has that type. The ones you
-- MAGIC will use most:
-- MAGIC
-- MAGIC | Type | Holds | Example from the course tables |
-- MAGIC | --- | --- | --- |
-- MAGIC | `STRING` | text | `customers.first_name`: `'Asha'` |
-- MAGIC | `INT`, `BIGINT` | whole numbers; `INT` up to about 2.1 billion, `BIGINT` far more | `orders.order_id`: `1001` |
-- MAGIC | `DECIMAL(p,s)` | exact numbers: `p` digits, `s` of them after the point | `payments.amount`: `119.98` |
-- MAGIC | `DOUBLE` | approximate numbers, for measurements and science | (none in the course tables) |
-- MAGIC | `BOOLEAN` | `true` or `false` | `products.is_active` |
-- MAGIC | `DATE` | a day | `orders.order_date`: `2025-01-02` |
-- MAGIC | `TIMESTAMP` | a day and a time | `payments.paid_at`: `2025-01-02 07:28:17` |
-- MAGIC
-- MAGIC ![The common data types, each with a real value from the course tables](../images/03_data_types.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** `DESCRIBE TABLE` lists a table's columns with their data types and comments.
-- MAGIC
-- MAGIC **Task:** Show the columns of `payments` with their data types, with `DESCRIBE TABLE`.

-- COMMAND ----------

DESCRIBE TABLE payments;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `amount` is `decimal(10,2)`: up to 10 digits, 2 of them after the point. `paid_at` is a `timestamp`.
-- MAGIC The rows that start with `#` are about clustering, a storage setting this course doesn't use.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the type Databricks gives each of these values, with the `typeof()` function: `42`,
-- MAGIC `3000000000`, `19.99`, `19.99D`, `true`, `'text'`, the date 30 June 2026 and the timestamp
-- MAGIC 30 June 2026 09:15.

-- COMMAND ----------

SELECT typeof(42),
       typeof(3000000000),
       typeof(19.99),
       typeof(19.99D),
       typeof(true),
       typeof('text'),
       typeof(DATE'2026-06-30'),
       typeof(TIMESTAMP'2026-06-30 09:15:00');

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `3000000000` is too big for an `INT`, so it is a `BIGINT`. `19.99` is a `decimal(4,2)`: four digits,
-- MAGIC two after the point. The `D` at the end of `19.99D` makes it a `DOUBLE`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** A `DOUBLE` stores most decimal fractions only approximately. That's fine for a
-- MAGIC temperature, wrong for money: small errors add up. Store money as `DECIMAL`.
-- MAGIC
-- MAGIC ![0.1 + 0.2 is exactly 0.3 as DECIMAL, and 0.30000000000000004 as DOUBLE](../images/03_decimal_vs_double.png)
-- MAGIC
-- MAGIC **Task:** Add `0.1` and `0.2` as decimals, as `decimal_sum`, and again as doubles, as `double_sum`.

-- COMMAND ----------

SELECT 0.1 + 0.2 AS decimal_sum,
       CAST(0.1 AS DOUBLE) + CAST(0.2 AS DOUBLE) AS double_sum;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. CAST and try_cast
-- MAGIC
-- MAGIC **Concept.** `CAST(value AS type)` converts a value to another type. `try_cast` does the same, but
-- MAGIC returns `NULL` when the value can't be converted, instead of stopping the query.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC CAST(expression AS type)
-- MAGIC try_cast(expression AS type)
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Convert the text `'42'` to an integer and add 1, the number `19.99` to an integer, and the
-- MAGIC text `'2026-06-30'` to a date.

-- COMMAND ----------

SELECT CAST('42' AS INT) + 1,
       CAST(19.99 AS INT),
       CAST('2026-06-30' AS DATE);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `CAST(19.99 AS INT)` is `19`: converting to an integer drops the decimals, it doesn't round.
-- MAGIC
-- MAGIC ![signup_date as text and as a date: only '2025-06-18' converts; the other three become NULL](../images/03_try_cast.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4, 22 and 29**, show the customer number, first name, `signup_date` as
-- MAGIC it is stored (text), and `signup_date` converted to a date with `try_cast`, as `signup`.

-- COMMAND ----------

SELECT customer_id,
       first_name,
       signup_date,
       try_cast(signup_date AS DATE) AS signup
FROM customers
WHERE customer_id IN (3, 4, 22, 29);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Only Dara's `'2025-06-18'` is a date in the standard form. `'26/09/2025'` is a real date in another
-- MAGIC format, `'unknown'` isn't a date at all, and `'2025-02-30'` doesn't exist. Module 04 reads the
-- MAGIC `dd/MM/yyyy` format with `to_date`.
-- MAGIC
-- MAGIC **Common mistake.** Using `CAST` on text that might not convert. `CAST('26/09/2025' AS DATE)` stops
-- MAGIC the query with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [CAST_INVALID_INPUT] The value '26/09/2025' of the type "STRING" cannot be cast to "DATE" because it
-- MAGIC is malformed. Correct the value as per the syntax, or change its target type. Use `try_cast` to
-- MAGIC tolerate malformed input and return NULL instead. SQLSTATE: 22018
-- MAGIC ```

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. ANSI mode and try_divide
-- MAGIC
-- MAGIC **Concept.** Databricks follows the ANSI SQL standard: bad input, like text that isn't a date or a
-- MAGIC division by zero, raises an error instead of quietly giving a wrong answer. On Free Edition this
-- MAGIC **ANSI mode** is on in notebooks and on the SQL warehouse. The `try_` functions are the way to ask
-- MAGIC for `NULL` instead.
-- MAGIC
-- MAGIC **Task:** Divide 10 by 4, and divide 10 by 0 with `try_divide`.

-- COMMAND ----------

SELECT 10 / 4,
       try_divide(10, 0);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `/` always gives a decimal answer, `2.5`. `try_divide(10, 0)` is `NULL`.
-- MAGIC
-- MAGIC **Common mistake.** Dividing by a column that can be zero. `10 / 0` stops the query with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [DIVIDE_BY_ZERO] Division by zero. Use `try_divide` to tolerate divisor being 0 and return NULL
-- MAGIC instead. If necessary set "ansi_mode" to "false" to bypass this error. SQLSTATE: 22012
-- MAGIC ```
-- MAGIC
-- MAGIC Use `try_divide`; don't turn ANSI mode off.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. NULL and three-valued logic
-- MAGIC
-- MAGIC **Concept.** `NULL` means "no value": missing or unknown. A comparison with `NULL` is neither true
-- MAGIC nor false; it is **unknown** (`NULL`). `WHERE` keeps only the rows where the condition is true, so
-- MAGIC it drops the unknown ones too.
-- MAGIC
-- MAGIC ![Comparisons with NULL: loyalty_tier = 'Gold' is NULL when the tier is NULL, loyalty_tier = NULL is NULL, loyalty_tier IS NULL is true](../images/03_null_logic.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show customers **1 to 10**.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id BETWEEN 1 AND 10;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Dara (4) and Hannah (9) have no loyalty tier: `NULL`. None of the ten is `'Gold'`.
-- MAGIC
-- MAGIC **Predict:** You ask for customers 1 to 10 whose loyalty tier is not `'Gold'`. How many rows?
-- MAGIC
-- MAGIC **Task:** Show customers **1 to 10** whose loyalty tier is not `'Gold'`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id BETWEEN 1 AND 10
  AND loyalty_tier <> 'Gold';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Eight, not ten. For Dara and Hannah, `NULL <> 'Gold'` is unknown, so `WHERE` drops them.
-- MAGIC
-- MAGIC ![loyalty_tier <> 'Gold' on customers 1 to 10: the eight with a tier are kept, Dara and Hannah with NULL are dropped](../images/03_null_filter.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show customers **1 to 10** whose loyalty tier is missing, comparing with `= NULL`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id BETWEEN 1 AND 10
  AND loyalty_tier = NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC No rows. `loyalty_tier = NULL` is unknown for every row, even Dara's and Hannah's.
-- MAGIC
-- MAGIC **Task:** Ask again with `IS NULL`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id BETWEEN 1 AND 10
  AND loyalty_tier IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Dara and Hannah. Test for a missing value with `IS NULL` and `IS NOT NULL`, never with `=`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. COALESCE and NULLIF
-- MAGIC
-- MAGIC **Concept.**
-- MAGIC
-- MAGIC - `coalesce(a, b, ...)` returns the first value that isn't `NULL`: a way to fill in a default.
-- MAGIC - `nullif(a, b)` returns `NULL` when `a` equals `b`, otherwise `a`: a way to turn a placeholder such
-- MAGIC   as `'unknown'` into a real `NULL`.
-- MAGIC
-- MAGIC ![coalesce(loyalty_tier, 'unknown'): Dara and Hannah show 'unknown' instead of NULL](../images/03_coalesce.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **1 to 10**, show the first name and the loyalty tier, with `'unknown'` where the
-- MAGIC tier is missing, as `tier`.

-- COMMAND ----------

SELECT first_name,
       coalesce(loyalty_tier, 'unknown') AS tier
FROM customers
WHERE customer_id BETWEEN 1 AND 10;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4, 22 and 29**, show `signup_date`, and `signup_date` with the
-- MAGIC placeholder `'unknown'` turned into `NULL`, as `signup_text`.

-- COMMAND ----------

SELECT customer_id,
       signup_date,
       nullif(signup_date, 'unknown') AS signup_text
FROM customers
WHERE customer_id IN (3, 4, 22, 29);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. NULLs in sorting and counting
-- MAGIC
-- MAGIC **Task:** Show customers **1 to 10**, sorted by loyalty tier.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id BETWEEN 1 AND 10
ORDER BY loyalty_tier;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Dara and Hannah first: with `ASC`, `NULL` sorts before every value. `NULLS LAST` moves them to the
-- MAGIC end.
-- MAGIC
-- MAGIC **Concept.** `count(*)` counts rows. `count(column)` counts the values in a column that aren't
-- MAGIC `NULL`.
-- MAGIC
-- MAGIC ![count(*) counts all 40 customers; count(loyalty_tier) skips the 8 NULLs and gives 32; count(city) gives 37](../images/03_count.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count all customers as `customers`, the customers with a loyalty tier as `with_tier`, and
-- MAGIC the customers with a city as `with_city`.

-- COMMAND ----------

SELECT count(*) AS customers,
       count(loyalty_tier) AS with_tier,
       count(city) AS with_city
FROM customers;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 40 customers, but only 32 loyalty tiers and 37 cities: 8 customers have no tier and 3 no city.
-- MAGIC
-- MAGIC **Common mistake.** Using `count(column)` to count rows. If the column has `NULL`s, the number is too
-- MAGIC small. Use `count(*)` for rows.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - Every column has one data type: `STRING`, `INT`/`BIGINT`, `DECIMAL`, `DOUBLE`, `BOOLEAN`, `DATE`,
-- MAGIC   `TIMESTAMP`.
-- MAGIC - Money is `DECIMAL`; `DOUBLE` is approximate.
-- MAGIC - `CAST` converts and stops the query on bad input; `try_cast` returns `NULL` instead.
-- MAGIC - ANSI mode makes bad input an error; `try_divide` and the other `try_` functions return `NULL`.
-- MAGIC - A comparison with `NULL` is unknown, and `WHERE` drops unknown rows. Use `IS NULL`.
-- MAGIC - `coalesce` fills in a default; `nullif` makes a `NULL`.
-- MAGIC - `NULL` sorts first with `ASC`; `count(column)` skips `NULL`s, `count(*)` doesn't.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show the customers whose city is missing, with their first name and the city shown as
-- MAGIC `'unknown'`, as `city`.

-- COMMAND ----------

SELECT first_name,
       coalesce(city, 'unknown') AS city
FROM customers
WHERE city IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show the customers whose `signup_date` can't be converted to a date with `try_cast`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE try_cast(signup_date AS DATE) IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Count all products as `products` and the products with a category as `with_category`.

-- COMMAND ----------

SELECT count(*) AS products,
       count(category) AS with_category
FROM products;