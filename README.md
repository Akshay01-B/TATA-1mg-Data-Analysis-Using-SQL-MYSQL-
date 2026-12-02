# Tata 1mg Data Analysis Using SQL

A MySQL-based analytics project on a Tata 1mg-style online pharmacy and diagnostics database (`tata1mg_db`). It answers 8 business questions on orders, delivery performance, seasonal demand, stock-outs, lab operations and generic-medicine savings.

![MySQL](https://img.shields.io/badge/MySQL-8.0+-blue)
![SQL](https://img.shields.io/badge/Language-SQL-orange)

## Table of Contents

- [Project Overview](#project-overview)
- [Business Questions](#business-questions)
- [Database Schema](#database-schema)
- [SQL Concepts Used](#sql-concepts-used)
- [Repository Structure](#repository-structure)
- [How to Run](#how-to-run)
- [Query Notes and Improvements](#query-notes-and-improvements)
- [Key Learnings](#key-learnings)
- [Author](#author)

## Project Overview

Tata 1mg sells medicines online and offers home lab-test collection. This project uses SQL to turn raw operational tables into metrics that category, logistics, lab and pricing teams can act on.

The analysis covers four areas:

- **Order performance:** monthly KPIs and city-wise demand
- **Delivery quality:** express orders breaching the 60-minute promise
- **Seasonal demand and supply:** Fever & Cold sales growth and stock-outs
- **Diagnostics and savings:** fever-panel booking spikes, phlebotomist ranking and generic substitution savings

## Business Questions

| # | Question | Main techniques |
|---|----------|-----------------|
| 1 | For October 2026, find total orders, delivered orders, revenue and average order value (AOV). | `COUNT`, `SUM(CASE WHEN)`, `AVG`, date-range filter |
| 2 | List the top 10 cities by orders with each city's % share of all orders. | Joins, `SUM(COUNT(*)) OVER()`, `LIMIT` |
| 3 | For each express city, find the % of express orders delivered after 60 minutes. | CTE, `TIMESTAMPDIFF` |
| 4 | Compare Fever & Cold sales in Sep-Oct 2026 vs Sep-Oct 2025 by region, with YoY growth %. | 5-table join, `CASE WHEN` pivot |
| 5 | Count fever-panel test bookings per city per week since Aug 2026 and flag weeks up more than 50%. | `YEARWEEK`, `LAG()` |
| 6 | For Sep-Oct 2026, list out-of-stock Fever & Cold products with orders affected and units lost, by city. | `COUNT(DISTINCT)`, `HAVING` |
| 7 | Rank phlebotomists within each city by completed collections (ranks 1 to 3, including ties). | `DENSE_RANK() OVER (PARTITION BY)` |
| 8 | By category, find items switched to a cheaper generic, the % switched and total customer savings. | Self-join with `LEFT JOIN` |

## Database Schema

The queries use these tables in `tata1mg_db`:

| Table | Description | Key columns used |
|-------|-------------|------------------|
| `orders` | One row per order | `order_id`, `customer_id`, `order_datetime`, `delivered_datetime`, `order_status`, `order_value`, `delivery_type` |
| `order_items` | Line items within an order | `order_id`, `product_id`, `quantity`, `unit_price`, `item_status`, `substituted_from_product_id` |
| `products` | Product catalogue | `product_id`, `product_name`, `category`, `selling_price` |
| `customers` | Customer master | `customer_id`, `city_id` |
| `cities` | City and region master | `city_id`, `city_name`, `region` |
| `lab_bookings` | Diagnostic test bookings | `test_id`, `phlebotomist_id`, `booking_datetime`, `collection_status` |
| `lab_tests` | Test catalogue | `test_id`, `test_category` |
| `phlebotomists` | Sample collectors | `phlebotomist_id`, `phlebotomist_name`, `city_id` |

Relationships:

```
orders -> customers -> cities
orders -> order_items -> products
lab_bookings -> lab_tests
lab_bookings -> phlebotomists -> cities
```

## SQL Concepts Used

- Inner joins across up to five tables, and a self-join with `LEFT JOIN`
- Subqueries and Common Table Expressions (CTEs)
- Window functions: `LAG`, `DENSE_RANK`, `SUM() OVER`
- Conditional aggregation with `CASE WHEN` and boolean sums
- Date and time functions: `TIMESTAMPDIFF`, `YEARWEEK`, `YEAR`, `MONTH`
- `GROUP BY`, `HAVING`, `ORDER BY`, `LIMIT`, `COUNT(DISTINCT)`, `ROUND`

## Repository Structure

```
.
├── README.md
├── sql/
│   └── tata1mg_db_Data_Analysis_Using_SQL.sql   # All 8 queries
├── presentation/
│   └── Tata1mg_SQL_Data_Analysis.pptx           # Project slides
└── report/
    └── Final_Project_Report.pdf                 # Full project report
```

> Adjust the paths above to match how you organise your repository.

## How to Run

**Requirements:** MySQL 8.0 or later (window functions and CTEs need 8.0+) and a client such as MySQL Workbench or the `mysql` CLI.

1. Clone the repository:
   ```bash
   git clone https://github.com/<your-username>/<your-repo-name>.git
   cd <your-repo-name>
   ```
2. Load the `tata1mg_db` database into your MySQL server. The dataset is not included in this repository.
3. Run the script:
   ```bash
   mysql -u <user> -p < sql/tata1mg_db_Data_Analysis_Using_SQL.sql
   ```
   Or open the `.sql` file in MySQL Workbench and run each query separately.

## Query Notes and Improvements

A few points from reviewing the script:

- **Q1 revenue:** the first version uses `COUNT(order_value)`, which counts orders instead of adding up value. Use `SUM(order_value)`, as the consolidated query does.
- **Q1 AOV:** the first version includes all orders. For consistency with revenue, use delivered orders only.
- **Date filters:** prefer ranges such as `>= '2026-10-01' AND < '2026-11-01'` over `YEAR()` and `MONTH()`, so indexes can be used.
- **Division safety:** wrap denominators in `NULLIF(..., 0)` in Q4 and Q5 to avoid divide-by-zero errors.
- **Q4 year filter:** add an explicit year filter so months 9 and 10 from other years are not scanned.

## Key Learnings

- Turning a business question into a clear metric before writing SQL
- Using CTEs and window functions to keep complex logic readable
- Guarding results against noise with minimum-volume thresholds
- Validating queries by checking definitions (delivered vs all orders, fulfilled vs out-of-stock items)

## Author

**Akshay Besekar**
[LinkedIn](https://www.linkedin.com/in/your-profile) | [GitHub](https://github.com/your-username)
