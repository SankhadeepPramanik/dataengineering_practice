# SQL Full Course on Databricks

A beginner SQL course on Databricks by Narender Kumar (@DataBeli). It starts from your first
`SELECT` and ends with the SQL a data engineer or analyst uses every day: joins, window functions,
`MERGE`, loading files and JSON.

Everything runs on **Databricks Free Edition**, on serverless compute.

## What's in this repository

| Folder | What it holds |
| --- | --- |
| `practice_notebooks/` | The course notebooks with the code cells left empty (`-- Your code here`). Each cell has a task above it: write the SQL yourself. |
| `solution_notebooks/` | The same notebooks with every cell filled in and its output, to check your work against. |
| `images/` | The diagrams the notebooks show. Keep this folder next to the two notebook folders, or the pictures won't appear. |

## Modules

| # | Module | What you learn |
| --- | --- | --- |
| 00 | Start here and setup | Create the course schema, the six tables of a small online store, and two data files |
| 01 | How Databricks organises data | Tables, keys, `catalog.schema.table`, `USE` and `SHOW` |
| 02 | First queries | `SELECT`, `WHERE`, `ORDER BY`, `LIMIT` |
| 03 | Data types, casting and NULLs | `CAST`, `try_cast`, how `NULL` behaves |
| 04 | Built-in functions | Text, numbers, dates and `CASE WHEN` |
| 05 | Aggregation | `GROUP BY`, `HAVING`, `PIVOT` |
| 06 | Joins | Inner, outer, semi and anti joins, and the traps that change your row counts |
| 07 | Subqueries, CTEs and set operations | `EXISTS`, `WITH`, `UNION`, `EXCEPT` |
| 08 | Window functions | `ROW_NUMBER`, `LAG`, running totals, `QUALIFY` |
| 09 | Create and change tables | `CREATE TABLE`, `INSERT`, `UPDATE`, views and functions |
| 10 | MERGE and table history | `MERGE`, time travel, `RESTORE` |
| 11 | Loading files | Volumes, `read_files`, `COPY INTO` |
| 12 | JSON, arrays and structs | `from_json`, `explode`, `VARIANT` |

## Get started

### 1. Get a workspace

Sign up for Databricks Free Edition. It gives you a workspace with serverless compute.

### 2. Bring the course into your workspace

The simplest way is a **Git folder**, which copies the whole repository, pictures included:

1. In the sidebar, click **Workspace** and open the folder where you want the course.
2. Click **Create** > **Git folder**.
3. In **Git repository URL**, paste this repository's URL. Choose **GitHub** as the Git provider and
   give the folder a name, for example `sql_course`.
4. Click **Create Git folder**.

The Databricks documentation says Git folders need Git credentials set up in your workspace. If
Databricks asks for them, follow
[Git folders](https://docs.databricks.com/aws/en/repos/git-operations-with-repos) in the Databricks
documentation.

Without Git, you can download the notebooks from GitHub and import them one by one: in **Workspace**,
right-click a folder, click **Import**, and pick a `.ipynb` file. The pictures don't come with the
notebooks this way, so a Git folder is the better choice.

### 3. Run the setup notebook once

Open `practice_notebooks/00_start_here_and_setup`. In the compute selector at the top right, choose
**Serverless**, then click **Run all**. It creates:

- the schema `workspace.sql_course`, with the six tables of the online store: `customers`,
  `products`, `orders`, `order_items`, `payments` and `returns`
- the volume `raw`, with two files the loading lessons use: `products/products_day2.csv` and
  `events/events.json`

Running it again replaces the tables and files with fresh copies, so it also resets the data if you
change something by mistake.

### 4. Work through the modules in order

Open each notebook in `practice_notebooks/`, read the explanation, and write the SQL for each task in
the empty cell below it. Cells marked `-- Run this cell as it is.` are already filled in: run them as
they are. When you're stuck, or to check your result, open the same notebook in
`solution_notebooks/`.

## Good to know

- **Free Edition has a daily compute limit.** If you go over it, compute stops until the next day.
  Your tables and files are kept.
- **Every lesson uses the same data**, a small online store that's deliberately messy: extra spaces,
  mixed case, missing values and duplicates, so the cleaning lessons have something real to fix.
- **One step in module 11 uses the SQL warehouse:** creating a table from a file in the UI. Free
  Edition's warehouse starts by itself when you need it.

## Author

Narender Kumar: Senior Data Architect, Azure certified Solutions Architect, Databricks MVP.
YouTube: [@DataBeli](https://www.youtube.com/@DataBeli)
