-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 04 · Built-in functions
-- MAGIC
-- MAGIC **What you will learn:** the functions you will use every day to clean and shape values: text
-- MAGIC (case, spaces, pieces, joining, replacing, patterns), numbers (rounding), dates (parts, adding,
-- MAGIC differences, formats, reading text dates), and `CASE WHEN` for your own rules. And how to find the
-- MAGIC function you need.
-- MAGIC
-- MAGIC ![Module 04 overview: Text; Numbers; Dates; Conditions; Find a function](../images/04_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table
-- MAGIC names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Upper and lower case
-- MAGIC
-- MAGIC **Concept.** A **function** takes values and returns a new one: `upper(text)` is the text in capital
-- MAGIC letters. `lower` makes it lower case, `initcap` capitalises the first letter of each word. The table
-- MAGIC doesn't change; the function only changes the value in the result.
-- MAGIC
-- MAGIC ![The country of customers 1, 3 and 16 with upper, lower and initcap](../images/04_upper_lower.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **1, 3 and 16**, show the country as stored, and in upper case, lower case and
-- MAGIC initial capitals, as `upper_country`, `lower_country` and `initcap_country`.

-- COMMAND ----------

SELECT customer_id,
       country,
       upper(country) AS upper_country,
       lower(country) AS lower_country,
       initcap(country) AS initcap_country
FROM customers
WHERE customer_id IN (1, 3, 16);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `lower` makes `'UK'` and `'uk'` the same text, but `'united kingdom'` is still different: changing the
-- MAGIC case alone doesn't clean this column. Section 8 does.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. Spaces: trim and length
-- MAGIC
-- MAGIC **Concept.** `length(text)` counts the characters, spaces included. `trim` removes spaces at the start
-- MAGIC and the end; `ltrim` and `rtrim` remove them on one side only.
-- MAGIC
-- MAGIC ![Names with hidden spaces: ' Eli' is 4 characters long, 3 after trim; 'Kiran  ' is 7, then 5](../images/04_trim.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **2, 5, 12, 19 and 38**, show the first name, its length as `name_length`, the
-- MAGIC name trimmed as `clean_name`, and the trimmed length as `clean_length`.

-- COMMAND ----------

SELECT customer_id,
       first_name,
       length(first_name) AS name_length,
       trim(first_name) AS clean_name,
       length(trim(first_name)) AS clean_length
FROM customers
WHERE customer_id IN (2, 5, 12, 19, 38);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Ben is 3 characters either way. The others had spaces you can't see in the table, only in the length.
-- MAGIC
-- MAGIC **Common mistake.** Filtering on text with hidden spaces: `WHERE first_name = 'Kevin'` finds nothing,
-- MAGIC because the stored value is `'Kevin '`. Compare `trim(first_name)`, or better, clean the column once.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. Pieces of text: substring and split
-- MAGIC
-- MAGIC **Concept.**
-- MAGIC
-- MAGIC - `substring(text, start, length)` takes part of the text; the first character is position 1.
-- MAGIC - `split(text, separator)` cuts the text into a list, an **array** (module 12 covers arrays).

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **1 and 2**, show the email, the first letter of the last name as `initial`,
-- MAGIC and the email split at `@` as `email_parts`.

-- COMMAND ----------

SELECT email,
       substring(last_name, 1, 1) AS initial,
       split(email, '@') AS email_parts
FROM customers
WHERE customer_id IN (1, 2);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. Joining text: concat, || and concat_ws
-- MAGIC
-- MAGIC **Concept.** `concat(a, b, ...)` and the operator `||` join text. If any part is `NULL`, the whole
-- MAGIC result is `NULL`. `concat_ws(separator, a, b, ...)` joins with a separator and skips the `NULL`s.
-- MAGIC
-- MAGIC ![concat returns NULL when the city is NULL; concat_ws skips the missing city](../images/04_concat_null.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **13, 14, 15 and 24**, show the first name and city, the first and last name
-- MAGIC joined with a space using `||` as `full_name`, the text "first name from city" with `concat` as
-- MAGIC `from_city`, and first name and city joined with `', '` using `concat_ws` as `name_and_city`.

-- COMMAND ----------

SELECT first_name,
       city,
       first_name || ' ' || last_name AS full_name,
       concat(first_name, ' from ', city) AS from_city,
       concat_ws(', ', first_name, city) AS name_and_city
FROM customers
WHERE customer_id IN (13, 14, 15, 24);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Mohan and Wendy have no city, so `from_city` is `NULL` for them: one missing part makes the whole
-- MAGIC `concat` missing. `concat_ws` gives just the name.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. replace and regular expressions
-- MAGIC
-- MAGIC **Concept.** `replace(text, old, new)` swaps every copy of one piece of text for another. A
-- MAGIC **regular expression** (regex) is a pattern that describes text: `[^A-Za-z ]` means "any character
-- MAGIC that isn't a letter or a space", `(.+)` means "one or more characters, remembered".
-- MAGIC `regexp_replace(text, pattern, new)` replaces what matches; `regexp_extract(text, pattern, 1)` returns
-- MAGIC what the first `( )` matched.
-- MAGIC
-- MAGIC ![replace turns the slashes in two signup dates into dashes, regexp_replace removes digits and punctuation from three product names, regexp_extract takes the text after @ from two emails](../images/04_replace_regexp.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3 and 6**, show `signup_date` with every `/` replaced by `-`, as
-- MAGIC `with_dashes`.

-- COMMAND ----------

SELECT customer_id,
       signup_date,
       replace(signup_date, '/', '-') AS with_dashes
FROM customers
WHERE customer_id IN (3, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For products **4, 19 and 20**, show the name, and the name with every character that isn't a
-- MAGIC letter or a space removed, as `letters_only`.

-- COMMAND ----------

SELECT product_id,
       product_name,
       regexp_replace(product_name, '[^A-Za-z ]', '') AS letters_only
FROM products
WHERE product_id IN (4, 19, 20);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **1 and 2**, show the email and the text after `@`, taken with
-- MAGIC `regexp_extract` and the pattern `'@(.+)'`, as `domain`.

-- COMMAND ----------

SELECT email,
       regexp_extract(email, '@(.+)', 1) AS domain
FROM customers
WHERE customer_id IN (1, 2);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. Numbers: round, ceil, floor, abs and %
-- MAGIC
-- MAGIC **Concept.** `round(x, d)` rounds to `d` decimal places (`round(x)` to a whole number). `ceil` rounds
-- MAGIC up, `floor` rounds down. `abs` drops the minus sign. `%` is the remainder after dividing.
-- MAGIC
-- MAGIC ![Products 1, 2, 3 and 8: the price rounded, with 10% off rounded to 2 decimals, rounded up, rounded down, the remainder after dividing by 10, and abs of the price minus 40](../images/04_numbers.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For products **1, 2, 3 and 8**, show the price, rounded to a whole number as `rounded`,
-- MAGIC the price with 10% off rounded to 2 decimals as `sale_price`, rounded up as `ceiling`, rounded down as
-- MAGIC `floored`, and the remainder after dividing by 10 as `remainder_10`.

-- COMMAND ----------

SELECT product_id,
       unit_price,
       round(unit_price) AS rounded,
       round(unit_price * 0.9, 2) AS sale_price,
       ceil(unit_price) AS ceiling,
       floor(unit_price) AS floored,
       unit_price % 10 AS remainder_10
FROM products
WHERE product_id IN (1, 2, 3, 8);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `unit_price * 0.9` has three decimals: 59.99 becomes 53.991, and `round(..., 2)` makes it a money
-- MAGIC amount, 53.99. `round` goes up from .5, so 39.50 becomes 40; `ceil` always goes up and `floor` always
-- MAGIC goes down.
-- MAGIC
-- MAGIC **Task:** For products **1, 2, 3 and 8**, show the price, the price minus 40 as `difference`, and how
-- MAGIC far the price is from 40, as a positive number with `abs`, as `distance_from_40`.

-- COMMAND ----------

SELECT product_id,
       unit_price,
       unit_price - 40 AS difference,
       abs(unit_price - 40) AS distance_from_40
FROM products
WHERE product_id IN (1, 2, 3, 8);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The Cast Iron Pan and the Wall Clock cost less than 40, so their difference is negative. `abs` drops
-- MAGIC the minus sign.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. Dates and times
-- MAGIC
-- MAGIC **Concept.** Date functions take a date apart, move it, or measure between two dates:
-- MAGIC
-- MAGIC - `year`, `month`, `day`, or `extract(part FROM date)`: one part of the date.
-- MAGIC - `date_trunc('MONTH', date)`: the start of the month (also `'YEAR'`, `'WEEK'`, `'DAY'`).
-- MAGIC - `date_format(date, pattern)`: the date as text, such as `'EEEE d MMM yyyy'` for "Thursday 2 Jan 2025".
-- MAGIC - `date_add(date, n)`: `n` days later. `datediff(end, start)`: the days between.
-- MAGIC   `months_between(end, start)`: the months between, with a fraction.
-- MAGIC - `current_date()`: today. The course data stops at 30 June 2026, so the examples measure from that
-- MAGIC   date instead, and their results don't change from day to day.
-- MAGIC
-- MAGIC ![Order 1001, placed on 2025-01-02, taken apart, moved and measured with the date functions](../images/04_dates.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For orders **1001, 1153 and 1240**, show the order date, its year, month and day (with
-- MAGIC `extract`), the first day of its month with `date_trunc` as `month_start`, the date written out with
-- MAGIC the pattern `'EEEE d MMM yyyy'` as `written`, the date 30 days later as `plus_30_days`, and the days
-- MAGIC and months from the order date to 30 June 2026 as `days_to_end` and `months_to_end`.

-- COMMAND ----------

SELECT order_id,
       order_date,
       year(order_date) AS year,
       month(order_date) AS month,
       extract(DAY FROM order_date) AS day,
       date_trunc('MONTH', order_date) AS month_start,
       date_format(order_date, 'EEEE d MMM yyyy') AS written,
       date_add(order_date, 30) AS plus_30_days,
       datediff(DATE'2026-06-30', order_date) AS days_to_end,
       months_between(DATE'2026-06-30', order_date) AS months_to_end
FROM orders
WHERE order_id IN (1001, 1153, 1240);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `date_trunc` returns a timestamp, midnight on the first day of the month.
-- MAGIC
-- MAGIC **Task:** Show today's date with `current_date()`.

-- COMMAND ----------

SELECT current_date();

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Concept.** `to_date(text, pattern)` reads a date written in any format: `dd` is the day, `MM` the
-- MAGIC month (capital M; small `mm` is minutes), `yyyy` the year. `try_to_date` returns `NULL` instead of an
-- MAGIC error when the text doesn't fit the pattern.
-- MAGIC
-- MAGIC **Task:** For customers **3 and 6**, whose sign-up dates are written day first, read `signup_date`
-- MAGIC with the pattern `'dd/MM/yyyy'`, as `signup`.

-- COMMAND ----------

SELECT customer_id,
       signup_date,
       to_date(signup_date, 'dd/MM/yyyy') AS signup
FROM customers
WHERE customer_id IN (3, 6);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** Using one pattern on a column that has two formats. `to_date('2025-06-18',
-- MAGIC 'dd/MM/yyyy')` stops the query with:
-- MAGIC
-- MAGIC ```text
-- MAGIC [CANNOT_PARSE_TIMESTAMP] Text '2025-06-18' could not be parsed at index 2. Use `try_to_date` to
-- MAGIC tolerate invalid input string and return NULL instead. SQLSTATE: 22007
-- MAGIC ```
-- MAGIC
-- MAGIC ![Two formats in one column: try_cast reads 2025-06-18, try_to_date reads 26/09/2025, coalesce takes whichever worked](../images/04_two_formats.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **3, 4, 22 and 29**, read `signup_date` whichever way it is written. Show it
-- MAGIC read as a standard date with `try_cast`, as `as_standard`; read with `try_to_date` and the pattern
-- MAGIC `'dd/MM/yyyy'`, as `as_day_first`; and the first of the two that works, with `coalesce`, as `signup`.

-- COMMAND ----------

SELECT customer_id,
       signup_date,
       try_cast(signup_date AS DATE) AS as_standard,
       try_to_date(signup_date, 'dd/MM/yyyy') AS as_day_first,
       coalesce(try_cast(signup_date AS DATE),
                try_to_date(signup_date, 'dd/MM/yyyy')) AS signup
FROM customers
WHERE customer_id IN (3, 4, 22, 29);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Chen and Dara now both have a date. `'unknown'` and `'2025-02-30'` stay `NULL`: no pattern can turn
-- MAGIC them into a real date.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 8. CASE WHEN and IF
-- MAGIC
-- MAGIC **Concept.** `CASE` returns a value chosen by your own rules. The **searched** form checks conditions
-- MAGIC in order and returns the first match; `ELSE` covers everything else (without it, `NULL`). The
-- MAGIC **simple** form compares one value with a list. `if(condition, a, b)` is a short `CASE` with two
-- MAGIC outcomes.
-- MAGIC
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC CASE WHEN condition_1 THEN result_1
-- MAGIC      WHEN condition_2 THEN result_2
-- MAGIC      ELSE other_result
-- MAGIC END
-- MAGIC
-- MAGIC CASE value WHEN match_1 THEN result_1
-- MAGIC            WHEN match_2 THEN result_2
-- MAGIC            ELSE other_result
-- MAGIC END
-- MAGIC ```
-- MAGIC
-- MAGIC ![Price bands with CASE: under 20 budget, under 50 standard, else premium](../images/04_case_when.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For products **3, 6, 9, 12, 13 and 20**, show the name and price, a price band as `band`
-- MAGIC (`'budget'` under 20, `'standard'` under 50, otherwise `'premium'`), and with `if`, `'on sale'` when
-- MAGIC the product is active and `'withdrawn'` when not, as `availability`.

-- COMMAND ----------

SELECT product_name,
       unit_price,
       CASE WHEN unit_price < 20 THEN 'budget'
            WHEN unit_price < 50 THEN 'standard'
            ELSE 'premium'
       END AS band,
       if(is_active, 'on sale', 'withdrawn') AS availability
FROM products
WHERE product_id IN (3, 6, 9, 12, 13, 20);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The Table Lamp, at 49.00, is `'standard'`: it fails `< 20`, then matches `< 50`, and `CASE` stops at
-- MAGIC the first match.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** For customers **1, 2, 3 and 16**, show the country, and a clean country as `clean_country`:
-- MAGIC with the simple form of `CASE` on the lower-case country, turn `'uk'` and `'united kingdom'` into
-- MAGIC `'United Kingdom'` and keep every other country as it is.

-- COMMAND ----------

SELECT customer_id,
       country,
       CASE lower(country)
            WHEN 'uk' THEN 'United Kingdom'
            WHEN 'united kingdom' THEN 'United Kingdom'
            ELSE country
       END AS clean_country
FROM customers
WHERE customer_id IN (1, 2, 3, 16);

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 9. Finding functions
-- MAGIC
-- MAGIC **Concept.** Databricks has hundreds of built-in functions. `SHOW FUNCTIONS LIKE 'pattern'` lists the
-- MAGIC ones whose names match, and `DESCRIBE FUNCTION name` explains one. The full list, grouped by topic,
-- MAGIC is in the Databricks documentation:
-- MAGIC [Built-in functions](https://docs.databricks.com/aws/en/sql/language-manual/sql-ref-functions-builtin).
-- MAGIC
-- MAGIC **Task:** List the functions whose names start with `date`.

-- COMMAND ----------

SHOW FUNCTIONS LIKE 'date*';

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show what `date_trunc` does.

-- COMMAND ----------

DESCRIBE FUNCTION date_trunc;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - `upper`, `lower`, `initcap` change case; `trim` removes spaces at the ends; `length` counts characters.
-- MAGIC - `substring` and `split` take pieces of text.
-- MAGIC - `concat` and `||` join text and return `NULL` if any part is `NULL`; `concat_ws` skips `NULL`s.
-- MAGIC - `replace` swaps text; `regexp_replace` and `regexp_extract` work with patterns.
-- MAGIC - `round`, `ceil`, `floor`, `abs` and `%` work on numbers.
-- MAGIC - Date functions take dates apart (`extract`, `date_trunc`), move them (`date_add`), measure them
-- MAGIC   (`datediff`, `months_between`) and format them (`date_format`).
-- MAGIC - `to_date` reads text with a pattern; `try_to_date` returns `NULL` when it doesn't fit.
-- MAGIC - `CASE WHEN` returns the result of the first rule that matches; `if` is the two-way version.
-- MAGIC - `SHOW FUNCTIONS` and `DESCRIBE FUNCTION` help you find a function.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show every customer with their full name in one column, the trimmed first name and the
-- MAGIC last name separated by a space, as `full_name`, and the email in lower case, as `email`.

-- COMMAND ----------

SELECT trim(first_name) || ' ' || last_name AS full_name,
       lower(email) AS email
FROM customers;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** For every order placed in 2026, show the order number, the order date and the name of the
-- MAGIC weekday it was placed on, as `weekday`.

-- COMMAND ----------

SELECT order_id,
       order_date,
       date_format(order_date, 'EEEE') AS weekday
FROM orders
WHERE year(order_date) = 2026;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** Show every product with its category cleaned: trimmed, with initial capitals, and
-- MAGIC `'Unknown'` when it is missing, as `clean_category`.

-- COMMAND ----------

SELECT product_name,
       category,
       coalesce(initcap(trim(category)), 'Unknown') AS clean_category
FROM products;