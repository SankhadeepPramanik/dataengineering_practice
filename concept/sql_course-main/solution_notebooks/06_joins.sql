-- Databricks notebook source
-- MAGIC %md
-- MAGIC # Module 06 · Joins
-- MAGIC
-- MAGIC **What you will learn:** how to combine rows from two or more tables with inner, outer, cross and
-- MAGIC self joins; the semi and anti joins data engineers use every day; the traps that quietly change
-- MAGIC your row counts; and the broadcast join hint.
-- MAGIC
-- MAGIC ![Module 06 overview: Match rows; Special joins; Bigger joins; Pitfalls; Speed](../images/06_overview.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Make `workspace.sql_course` the current schema, so the cells below can use short table names.

-- COMMAND ----------

-- Run this cell as it is.
USE workspace.sql_course;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 1. Why data is split across tables
-- MAGIC
-- MAGIC **Concept.** The store doesn't write a customer's name and email on every order. It keeps each
-- MAGIC customer once in `customers`, and each order points to its customer through `customer_id`. Storing
-- MAGIC every fact once, in its own table, is called **normalisation**: a change (a new email, say) happens
-- MAGIC in one place.
-- MAGIC
-- MAGIC ![One wide table repeats Dara's name and email on each of her orders; customers stores her once (customer_id is its primary key) and orders points to her with customer_id (a foreign key)](../images/06_split_tables.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `customers.customer_id` is a **primary key** (PK): it identifies one customer. `orders.customer_id`
-- MAGIC is a **foreign key** (FK): it points to a row in another table. A **join** follows that pointer and
-- MAGIC puts the matching rows side by side.
-- MAGIC
-- MAGIC **Task:** Look at the first 5 orders in `orders`. Each order knows its customer only as a number.

-- COMMAND ----------

SELECT *
FROM orders
ORDER BY order_id
LIMIT 5;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 2. A small slice of the store
-- MAGIC
-- MAGIC Each join in this module runs first on a few real rows, so you can see the whole input and the
-- MAGIC whole output at once, and then on the whole table. `IN (...)` keeps only the values in the list.
-- MAGIC
-- MAGIC The picture shows the rows used in the joins below: which customers have orders, which have none, and which orders point to a customer who isn't in the table.
-- MAGIC
-- MAGIC ![Customers 3, 4, 6, 15 and 28 and the orders of customers 3, 4, 6, 41 and 43: Chen, Dara and Farah have orders (Dara two), Nora and Arjun have none, and orders 1024 and 1182 point to customers 41 and 43, who are not in customers](../images/06_sample_data.png)
-- MAGIC
-- MAGIC **Task:** Show customers **3, 4, 6, 15 and 28** from `customers`.

-- COMMAND ----------

SELECT *
FROM customers
WHERE customer_id IN (3, 4, 6, 15, 28)
ORDER BY customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the orders of customers **3, 4, 6, 41 and 43** from `orders`.

-- COMMAND ----------

SELECT *
FROM orders
WHERE customer_id IN (3, 4, 6, 41, 43)
ORDER BY customer_id, order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Dara (customer 4) has two orders, Chen (3) and Farah (6) one each, Nora (15) and Arjun (28) none.
-- MAGIC Orders 1024 and 1182 belong to customers 41 and 43, who aren't in `customers`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 3. INNER JOIN
-- MAGIC
-- MAGIC **Concept.** A join compares every row of one table with the rows of another and keeps the pairs
-- MAGIC where the join condition is true. An **inner join** keeps only those matching pairs; a row with no
-- MAGIC partner disappears from the result.
-- MAGIC
-- MAGIC ![INNER JOIN of customers 3, 4, 6, 15 and 28 with their orders: Chen, Dara and Farah's orders match; Nora, Arjun and orders 1024 and 1182 are dropped](../images/06_inner_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT columns
-- MAGIC FROM left_table AS a
-- MAGIC INNER JOIN right_table AS b
-- MAGIC   ON a.key_column = b.key_column
-- MAGIC ```
-- MAGIC
-- MAGIC `AS c` gives a table a short name, an **alias**. `c.first_name` then means "the `first_name` column
-- MAGIC of `c`". You need the alias whenever both tables have a column with the same name, like
-- MAGIC `customer_id`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** How many rows will the inner join of customers 3, 4, 6, 15 and 28 with their orders
-- MAGIC return?
-- MAGIC
-- MAGIC **Task:** Inner join `customers` to `orders` on `customer_id`, for customers **3, 4, 6, 15 and 28**.

-- COMMAND ----------

SELECT *
FROM customers AS c
INNER JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IN (3, 4, 6, 15, 28)
ORDER BY c.customer_id, o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows. Dara appears twice because she has two orders. Nora and Arjun have no orders, so the
-- MAGIC inner join drops them.
-- MAGIC
-- MAGIC **Databricks note.** `JOIN` on its own means `INNER JOIN`. This course writes `INNER JOIN` in full
-- MAGIC so the intent is clear.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Now the whole table: inner join `customers` to `orders` on `customer_id`, and look at the first 10 orders.

-- COMMAND ----------

SELECT *
FROM customers AS c
INNER JOIN orders AS o
  ON c.customer_id = o.customer_id
ORDER BY o.order_id
LIMIT 10;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** `orders` has 240 rows. How many rows does the inner join return?
-- MAGIC
-- MAGIC **Task:** Count the rows of the same inner join.

-- COMMAND ----------

SELECT count(*) AS joined_rows
FROM customers AS c
INNER JOIN orders AS o
  ON c.customer_id = o.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 232, so eight orders vanished: five guest orders with no `customer_id`, and three orders whose
-- MAGIC customer account no longer exists.
-- MAGIC
-- MAGIC **Common mistake.** Reading an inner join as "all orders, with their customer". It means "only the
-- MAGIC orders that found a customer". Count the rows before and after a join to see what it dropped.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 4. LEFT JOIN
-- MAGIC
-- MAGIC **Concept.** A **left join** (`LEFT OUTER JOIN` in full) keeps every row of the left table, the one
-- MAGIC after `FROM`. Where a row has no match, the columns from the right table are `NULL`.
-- MAGIC
-- MAGIC ![LEFT JOIN of customers 3, 4, 6, 15 and 28 with their orders: all five are kept; Nora and Arjun get NULL order columns](../images/06_left_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Which of customers 3, 4, 6, 15 and 28 will show `NULL` in `order_id`?
-- MAGIC
-- MAGIC **Task:** Left join `customers` to `orders` on `customer_id`, for customers **3, 4, 6, 15 and 28**.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IN (3, 4, 6, 15, 28)
ORDER BY c.customer_id, o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Six rows: the four matches, plus Nora and Arjun with `NULL` order columns. Orders 1024 and 1182 are
-- MAGIC missing, because they are on the right side.
-- MAGIC
-- MAGIC **Task:** Find every customer who has never placed an order: left join `customers` to `orders` on `customer_id`, and keep only the rows that found no order.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE o.order_id IS NULL
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 5. RIGHT JOIN
-- MAGIC
-- MAGIC **Concept.** A **right join** is the mirror image: it keeps every row of the right table. Most
-- MAGIC people write a left join with the tables swapped instead; the result is the same.
-- MAGIC
-- MAGIC ![RIGHT JOIN with the orders of customers 3, 4, 6, 41 and 43: all six orders are kept; orders 1024 and 1182 get NULL customer columns](../images/06_right_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Right join `customers` to `orders` on `customer_id`, for the orders of customers **3, 4, 6, 41 and 43**. This time pick the rows by the customer number stored on the order, because customers 41 and 43 are not in `customers`.

-- COMMAND ----------

SELECT *
FROM customers AS c
RIGHT JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE o.customer_id IN (3, 4, 6, 41, 43)
ORDER BY o.customer_id, o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Six rows, one per order. Orders 1024 and 1182 are kept, with `NULL` for the customer. Nora and
-- MAGIC Arjun are gone: they are on the left side and have no orders.
-- MAGIC
-- MAGIC **Task:** Find every order that has no matching customer: right join `customers` to `orders` on `customer_id`, and keep only the rows that found no customer.

-- COMMAND ----------

SELECT *
FROM customers AS c
RIGHT JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL
ORDER BY o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC The eight orders the inner join dropped: five guest orders (`customer_id` is `NULL`) and three
-- MAGIC orders for customers 41, 42 and 43, who aren't in `customers`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 6. FULL OUTER JOIN
-- MAGIC
-- MAGIC **Concept.** A **full outer join** keeps every row from both tables: the matches, the unmatched left
-- MAGIC rows and the unmatched right rows.
-- MAGIC
-- MAGIC ![FULL OUTER JOIN of the slice: every customer and every order is kept](../images/06_full_outer_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Full outer join `customers` to `orders` on `customer_id`. Keep customers **3, 4, 6, 15 and 28**, and the orders of customers **41 and 43**.

-- COMMAND ----------

SELECT *
FROM customers AS c
FULL OUTER JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IN (3, 4, 6, 15, 28)
   OR o.customer_id IN (41, 43)
ORDER BY c.customer_id NULLS LAST, o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Eight rows: four matches, Nora and Arjun without orders, and orders 1024 and 1182 without a customer.
-- MAGIC
-- MAGIC **Task:** Count the rows of a full outer join of the whole `customers` and `orders` tables on `customer_id`.

-- COMMAND ----------

SELECT count(*) AS full_join_rows
FROM customers AS c
FULL OUTER JOIN orders AS o
  ON c.customer_id = o.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 244 = 232 matched pairs + 4 customers with no orders + 8 orders with no customer.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 7. CROSS JOIN
-- MAGIC
-- MAGIC **Concept.** A **cross join** pairs every row of one table with every row of the other. It has no
-- MAGIC `ON`. The result has (rows on the left) × (rows on the right) rows.
-- MAGIC
-- MAGIC ![CROSS JOIN of customers 1 to 3 with products 1 and 2 gives six rows](../images/06_cross_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Three customers and two products. How many rows?
-- MAGIC
-- MAGIC **Task:** Cross join customers **1, 2 and 3** with products **1 and 2**.

-- COMMAND ----------

SELECT *
FROM customers AS c
CROSS JOIN products AS p
WHERE c.customer_id IN (1, 2, 3)
  AND p.product_id IN (1, 2)
ORDER BY c.first_name, p.product_name;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count every combination of a customer and a product.

-- COMMAND ----------

SELECT count(*) AS combinations
FROM customers AS c
CROSS JOIN products AS p;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Common mistake.** Forgetting the `ON` condition. Databricks then treats the join as a cross join:
-- MAGIC 40 × 20 is only 800 rows here, but two tables of a million rows each would give a million million.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 8. Self join
-- MAGIC
-- MAGIC **Concept.** A **self join** joins a table to itself. It needs two different aliases, so SQL can
-- MAGIC tell the two copies apart. In `customers`, the column `referred_by` holds the `customer_id` of the
-- MAGIC customer who recommended the store.
-- MAGIC
-- MAGIC ![Self join: the nine referred customers, each linked from referred_by to the customer_id of their referrer](../images/06_self_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Join `customers` to itself to show who referred whom: one copy for the customer and one for the referrer, matching the customer's `referred_by` to the referrer's `customer_id`. Show the customer's first name and the referrer's first name. Customers nobody referred are left out.

-- COMMAND ----------

SELECT c.first_name, r.first_name AS referrer_name
FROM customers AS c
INNER JOIN customers AS r
  ON c.referred_by = r.customer_id
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Nine rows: the nine customers who were referred. Some names have extra spaces (`' Rosa '`): the
-- MAGIC data is messy on purpose.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 9. Three or more tables
-- MAGIC
-- MAGIC **Concept.** Joins chain: each `JOIN` adds one more table with its own `ON`. An order's products
-- MAGIC live in `order_items`, and their names in `products`, so the product names of an order take two
-- MAGIC joins.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the lines of order **1154** with their product names: join `orders` to `order_items` on `order_id`, then `order_items` to `products` on `product_id`.

-- COMMAND ----------

SELECT *
FROM orders AS o
INNER JOIN order_items AS i
  ON o.order_id = i.order_id
INNER JOIN products AS p
  ON i.product_id = p.product_id
WHERE o.order_id = 1154
ORDER BY i.line_no;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 10. Multi-column keys
-- MAGIC
-- MAGIC **Concept.** Sometimes one column isn't enough to identify a row. An order line is identified by
-- MAGIC two columns together, `order_id` and `line_no`, and `returns` uses the same pair. Joining on only
-- MAGIC one of them matches lines that don't belong together.
-- MAGIC
-- MAGIC ![Orders 1033 and 1060: joining on order_id only matches line 2 of order 1060 to the return of line 1; joining on both columns doesn't](../images/06_multi_column_key.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Order 1033 has one line, and it was returned. Order 1060 has two lines, and only
-- MAGIC line 1 was returned. How many rows if you join on `order_id` only?
-- MAGIC
-- MAGIC **Task:** Inner join `order_items` to `returns` on `order_id` **only**, for orders **1033 and 1060**.

-- COMMAND ----------

SELECT *
FROM order_items AS i
INNER JOIN returns AS r
  ON i.order_id = r.order_id
WHERE i.order_id IN (1033, 1060)
ORDER BY i.order_id, i.line_no;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Three rows, and one is wrong: line 2 of order 1060 picked up the return of line 1.
-- MAGIC
-- MAGIC **Task:** Run it again, matching on both `order_id` and `line_no`.

-- COMMAND ----------

SELECT *
FROM order_items AS i
INNER JOIN returns AS r
  ON i.order_id = r.order_id
 AND i.line_no = r.line_no
WHERE i.order_id IN (1033, 1060)
ORDER BY i.order_id, i.line_no;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Now every return: the same join on both columns, over the whole tables.

-- COMMAND ----------

SELECT *
FROM order_items AS i
INNER JOIN returns AS r
  ON i.order_id = r.order_id
 AND i.line_no = r.line_no
ORDER BY i.order_id, i.line_no;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 15 rows, one per return. Joined on `order_id` alone, the same tables give 36 rows.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 11. ON vs USING
-- MAGIC
-- MAGIC **Concept.** When the key column has the same name in both tables, `USING (column)` is a shorter way
-- MAGIC to write the condition. With `USING`, `SELECT *` shows the key column once, first, instead of once
-- MAGIC per table.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Inner join `customers` to `orders` with `USING (customer_id)` instead of `ON`, for customers **3 and 4**.

-- COMMAND ----------

SELECT *
FROM customers AS c
INNER JOIN orders AS o
  USING (customer_id)
WHERE customer_id IN (3, 4)
ORDER BY o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `customer_id` comes once, first, then the other columns of `customers`, then the other columns of
-- MAGIC `orders`. `USING` only works when the names match. The self join in section 8 compares
-- MAGIC `referred_by` with `customer_id`, so it needs `ON`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 12. LEFT SEMI JOIN
-- MAGIC
-- MAGIC **Concept.** A **semi join** answers "which rows on the left have at least one match on the right?"
-- MAGIC It returns only the left table's columns, and each left row at most once, however many matches it
-- MAGIC has.
-- MAGIC
-- MAGIC ![LEFT SEMI JOIN of customers 3, 4, 6, 15 and 28 with orders: Chen, Dara and Farah are kept once each, with only the customer columns](../images/06_semi_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Databricks note.** Databricks SQL has `LEFT SEMI JOIN` and `LEFT ANTI JOIN` as join types (the
-- MAGIC word `LEFT` is optional). Many other databases don't; there you write the same thing with `EXISTS`
-- MAGIC and `NOT EXISTS`.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Dara has two orders. How many times will she appear?
-- MAGIC
-- MAGIC **Task:** Left semi join `customers` to `orders` on `customer_id`, for customers **3, 4, 6, 15 and 28**.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT SEMI JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IN (3, 4, 6, 15, 28)
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Once. The inner join returned Dara twice; the semi join only asks whether she has an order.
-- MAGIC
-- MAGIC **Common mistake.** Selecting a column from the right table, such as `o.order_id`, after a semi
-- MAGIC join. The right table's columns aren't in the result, so the query fails with
-- MAGIC `UNRESOLVED_COLUMN`: "A column, variable, or function parameter with name `o`.`order_id` cannot be
-- MAGIC resolved."

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Count the rows of a left semi join of the whole `customers` table to `orders` on `customer_id`.

-- COMMAND ----------

SELECT count(*) AS customers_with_orders
FROM customers AS c
LEFT SEMI JOIN orders AS o
  ON c.customer_id = o.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 36 of the 40 customers. The inner join gave 232 rows, one per order; the semi join gives one row
-- MAGIC per customer.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 13. LEFT ANTI JOIN
-- MAGIC
-- MAGIC **Concept.** An **anti join** is the opposite: it keeps the left rows that have **no** match on the
-- MAGIC right.
-- MAGIC
-- MAGIC ![LEFT ANTI JOIN of customers 3, 4, 6, 15 and 28 with orders: only Nora and Arjun, who have no orders, are kept](../images/06_anti_join.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Left anti join `customers` to `orders` on `customer_id`, for customers **3, 4, 6, 15 and 28**.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT ANTI JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE c.customer_id IN (3, 4, 6, 15, 28)
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Find the products that have never been sold: left anti join `products` to `order_items` on `product_id`.

-- COMMAND ----------

SELECT *
FROM products AS p
LEFT ANTI JOIN order_items AS i
  ON p.product_id = i.product_id
ORDER BY p.product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Interview angle.** "Find the customers who never placed an order" is a classic question. Three
-- MAGIC answers give the same rows: `LEFT JOIN` with `WHERE ... IS NULL` (section 4), `NOT EXISTS`, and on
-- MAGIC Databricks `LEFT ANTI JOIN`. Being able to name more than one, and say which reads most clearly,
-- MAGIC goes down well.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 14. Pitfall: duplicate keys multiply rows
-- MAGIC
-- MAGIC **Concept.** If a key appears twice on the left and twice on the right, the join returns 2 × 2 = 4
-- MAGIC rows for it. Every left row pairs with every matching right row. Add up a column after such a join
-- MAGIC and the total is too big.
-- MAGIC
-- MAGIC ![Order 1016 has two items and two payments; the join gives four rows, so each payment is counted twice](../images/06_duplicate_keys.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Order 1016 has two items and was paid with two payments, a gift card and a card. How
-- MAGIC many rows does joining its items to its payments give?
-- MAGIC
-- MAGIC **Task:** Inner join `order_items` to `payments` on `order_id`, for order **1016**. Show each line number, the line value (quantity times unit price), and the payment method and amount.

-- COMMAND ----------

SELECT i.line_no, i.quantity * i.unit_price AS line_value, p.method, p.amount
FROM order_items AS i
INNER JOIN payments AS p
  ON i.order_id = p.order_id
WHERE i.order_id = 1016
ORDER BY i.line_no, p.payment_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Four rows: each item appears once per payment, and each payment once per item.
-- MAGIC
-- MAGIC **Task:** From `payments` alone, add up the amount paid for order **1016**.

-- COMMAND ----------

SELECT sum(amount) AS paid
FROM payments
WHERE order_id = 1016;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Add up the payment amount for order **1016** again, this time after the same join of `order_items` and `payments`.

-- COMMAND ----------

SELECT sum(p.amount) AS paid_after_join
FROM order_items AS i
INNER JOIN payments AS p
  ON i.order_id = p.order_id
WHERE i.order_id = 1016;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 109.00 against 218.00: the join counted each payment once per item.
-- MAGIC
-- MAGIC **Common mistake.** Adding up a column after joining to a table with several rows per key. Take
-- MAGIC each total from the table it belongs to, or add each table up per order first and then join one row
-- MAGIC per order to one row per order.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Interview angle.** "My revenue doubled after I added a join" is a favourite debugging question.
-- MAGIC The answer is a key that isn't unique on one side. Check with `count(*)` before and after the join.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 15. Pitfall: NULL keys never match
-- MAGIC
-- MAGIC **Concept.** `NULL = NULL` isn't true; it is `NULL` (unknown). So a row whose key is `NULL` never
-- MAGIC matches anything in a join, not even another `NULL`.
-- MAGIC
-- MAGIC ![The five guest orders have NULL customer_id: joined with = they match nothing, joined with <=> each matches all five](../images/06_null_keys.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Show the guest orders: the orders with no customer number.

-- COMMAND ----------

SELECT *
FROM orders
WHERE customer_id IS NULL
ORDER BY order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Predict:** Join the guest orders to `orders` on `customer_id`. Every one of them has `NULL` there.
-- MAGIC How many rows match?
-- MAGIC
-- MAGIC **Task:** Join `orders` to itself on `customer_id`, keep only the guest orders, and count the rows.

-- COMMAND ----------

SELECT count(*) AS matched_rows
FROM orders AS a
INNER JOIN orders AS b
  ON a.customer_id = b.customer_id
WHERE a.customer_id IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Zero: not even a guest order matches itself. This is why the five guest orders dropped out of the
-- MAGIC inner join in section 3.
-- MAGIC
-- MAGIC **Task:** The null-safe equality operator `<=>` treats two `NULL`s as equal. Run the same count with `<=>` in place of `=`.

-- COMMAND ----------

SELECT count(*) AS matched_rows
FROM orders AS a
INNER JOIN orders AS b
  ON a.customer_id <=> b.customer_id
WHERE a.customer_id IS NULL;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC 25 = 5 × 5: every guest order now matches every guest order. Two guest orders have nothing in
-- MAGIC common, so for keys this is rarely what you want. Keep the `NULL` rows with an outer join instead.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 16. Pitfall: a filter in ON vs in WHERE
-- MAGIC
-- MAGIC **Concept.** In a left join, a condition in `ON` decides which right rows count as a match; every
-- MAGIC left row is still kept. A condition in `WHERE` runs after the join and removes rows, including the
-- MAGIC left rows whose right side is `NULL`. A `WHERE` on the right table can turn a left join into an
-- MAGIC inner join without any error.
-- MAGIC
-- MAGIC ![Customers 1 to 6: the cancelled filter in ON keeps all six; the same filter in WHERE removes the three with NULL](../images/06_on_vs_where.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Left join `customers` to `orders` for customers **1 to 6**, with two conditions in `ON`: the same `customer_id`, and an order status of `'cancelled'`.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT JOIN orders AS o
  ON c.customer_id = o.customer_id
 AND o.status = 'cancelled'
WHERE c.customer_id <= 6
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC All six customers, with `NULL` where a customer has no cancelled order.
-- MAGIC
-- MAGIC **Predict:** Move `o.status = 'cancelled'` into `WHERE`. How many rows now?
-- MAGIC
-- MAGIC **Task:** Run the same query, but move the status condition from `ON` to `WHERE`.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT JOIN orders AS o
  ON c.customer_id = o.customer_id
WHERE o.status = 'cancelled'
  AND c.customer_id <= 6
ORDER BY c.customer_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Three rows. Customers 3, 4 and 6 had `NULL` status after the join, and `NULL = 'cancelled'` isn't
-- MAGIC true, so `WHERE` removed them.
-- MAGIC
-- MAGIC **Common mistake.** Filtering the right table of a left join in `WHERE`. Put conditions on the
-- MAGIC right table in `ON` when you want to keep every left row; put conditions on the left table in
-- MAGIC `WHERE`. (`c.customer_id <= 6` is on the left table, so it belongs in `WHERE`.)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## 17. Broadcast join
-- MAGIC
-- MAGIC **Concept.** Databricks runs a query on several computers at once, called **workers**, each holding
-- MAGIC part of the data. To join, rows with the same key must meet on the same worker. There are two ways:
-- MAGIC **shuffle** both tables, sending every row across the network to the worker that handles its key;
-- MAGIC or **broadcast** the small table, copying it whole to every worker so the big table stays where it
-- MAGIC is. For a small table, broadcasting is much cheaper.
-- MAGIC
-- MAGIC ![Shuffle sends both order_items and products across the network; broadcast copies the small products table to every worker](../images/06_broadcast_vs_shuffle.png)

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** Put `EXPLAIN` in front of an inner join of `order_items` and `products` on `product_id`, to see the plan Databricks will use without running the query. Look for `BroadcastHashJoin`.

-- COMMAND ----------

EXPLAIN
SELECT *
FROM order_items AS i
INNER JOIN products AS p
  ON i.product_id = p.product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC `PhotonBroadcastHashJoin` (Photon is the Databricks engine that runs the query). Databricks chose a
-- MAGIC broadcast on its own, because it knows `products` is small.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Syntax.**
-- MAGIC
-- MAGIC ```sql
-- MAGIC SELECT /*+ BROADCAST(small_table_alias) */ columns
-- MAGIC FROM big_table AS b
-- MAGIC INNER JOIN small_table AS s
-- MAGIC   ON b.key = s.key
-- MAGIC ```
-- MAGIC
-- MAGIC A **hint** is a comment starting with `/*+` that suggests a plan. `BROADCAST(s)` names the table or
-- MAGIC alias to copy to every worker. `SHUFFLE_HASH(s)` asks for a shuffle instead.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Task:** The course tables are small, so Databricks always broadcasts them. To see what a shuffle looks like, run the same `EXPLAIN` with a `SHUFFLE_HASH` hint on `products`. Look for `ShuffledHashJoin` and `hashpartitioning`, the shuffle.

-- COMMAND ----------

EXPLAIN
SELECT /*+ SHUFFLE_HASH(p) */ *
FROM order_items AS i
INNER JOIN products AS p
  ON i.product_id = p.product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC Both tables are now shuffled. On tables this small that is slower; it is here only so you recognise
-- MAGIC a shuffle. Databricks chooses a shuffle on its own when both tables are big.
-- MAGIC
-- MAGIC **Task:** Run the same `EXPLAIN` once more with a `BROADCAST` hint on `products`, and check that the plan is a broadcast again.

-- COMMAND ----------

EXPLAIN
SELECT /*+ BROADCAST(p) */ *
FROM order_items AS i
INNER JOIN products AS p
  ON i.product_id = p.product_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Databricks note.** The hint makes Databricks broadcast that table even when it is above the size
-- MAGIC Databricks would broadcast on its own, but the docs say the hint isn't guaranteed to be followed.
-- MAGIC Use it only when you know the table is small and the plan shows a shuffle. Broadcasting a large
-- MAGIC table copies all of it to every worker, which is slower, not faster.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Recap
-- MAGIC
-- MAGIC - A join puts rows of two tables side by side wherever the join condition is true.
-- MAGIC - `INNER JOIN` keeps only matches. `LEFT`, `RIGHT` and `FULL OUTER JOIN` also keep unmatched rows
-- MAGIC   from one or both sides, with `NULL` for the missing columns.
-- MAGIC - `CROSS JOIN` pairs every row with every row; a missing `ON` does the same by accident.
-- MAGIC - A self join uses two aliases for the same table.
-- MAGIC - Chain joins one table at a time, and join on every column of the key (`AND`).
-- MAGIC - `USING (column)` is short for an equality on columns with the same name.
-- MAGIC - `LEFT SEMI JOIN` keeps left rows that have a match, once each; `LEFT ANTI JOIN` keeps those that
-- MAGIC   don't.
-- MAGIC - Duplicate keys multiply rows, `NULL` keys never match, and a `WHERE` on the right table of a left
-- MAGIC   join removes the unmatched rows. Count rows before and after a join.
-- MAGIC - `EXPLAIN` shows whether a join broadcasts or shuffles; `/*+ BROADCAST(t) */` asks for a
-- MAGIC   broadcast.

-- COMMAND ----------

-- MAGIC %md
-- MAGIC ## Practice
-- MAGIC
-- MAGIC **Try it.** Show every order placed through the `app` channel in **June 2026**, with its customer. Keep the orders whose customer is unknown.

-- COMMAND ----------

SELECT *
FROM orders AS o
LEFT JOIN customers AS c
  ON o.customer_id = c.customer_id
WHERE o.channel = 'app'
  AND o.order_date BETWEEN '2026-06-01' AND '2026-06-30'
ORDER BY o.order_id;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** List every returned item with its product: join `returns` to `order_items` on the full key of an order line, then to `products`.

-- COMMAND ----------

SELECT *
FROM returns AS r
INNER JOIN order_items AS i
  ON r.order_id = i.order_id
 AND r.line_no = i.line_no
INNER JOIN products AS p
  ON i.product_id = p.product_id
ORDER BY r.order_id, r.line_no;

-- COMMAND ----------

-- MAGIC %md
-- MAGIC **Try it.** List the customers who have at least one cancelled order, each customer once.

-- COMMAND ----------

SELECT *
FROM customers AS c
LEFT SEMI JOIN orders AS o
  ON c.customer_id = o.customer_id
 AND o.status = 'cancelled'
ORDER BY c.customer_id;