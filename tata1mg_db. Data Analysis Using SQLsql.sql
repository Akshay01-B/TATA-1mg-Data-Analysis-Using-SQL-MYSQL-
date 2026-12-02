use tata1mg_db;

-- 1. For October 2026, find total orders, 
-- delivered orders, revenue and average order value (AOV).



-- Total Orders 
SELECT 
    COUNT(order_id) AS total_orders
FROM
    orders where year(order_datetime) = 2026 and month(order_datetime) = 10;


-- Delivered Orders
SELECT 
    COUNT(order_id) AS delivered_orders
FROM
    orders
WHERE
    order_status = 'Delivered' and year(order_datetime) = 2026 and month(order_datetime) = 10;



-- Revenue
SELECT 
    COUNT(order_value) AS revenue
FROM
    orders
WHERE
    order_status = 'Delivered' and year(order_datetime) = 2026 and month(order_datetime) = 10;


-- Average Order Value (AOV)
select round(sum(order_value)/count(order_id),2) AOV from orders 
where year(order_datetime) = 2026 and month(order_datetime) = 10;

-- Another Solution
select
count(*) as total_orders,
sum(order_status = 'Delivered') as delivered_orders,
sum(case when order_status ='Delivered'
then order_value end) as revenue,
round(avg(case when order_status = 'Delivered'
then order_value end),2) as aov
from orders
where order_datetime >='2026-10-01'
and order_datetime < '2026-11-01';


-- 2. List the top 10 cities by number of orders, with each city's % share of all orders.

select cities.city_name,
count(orders.order_id) as  total_orders,
concat(round((count(orders.order_id)/(select count(order_id) from orders))*100,2),'%') as percent_of_total
from cities join customers
on cities.city_id = customers.city_id
join orders
on customers.customer_id = orders.customer_id
group by cities.city_name
order by total_orders desc limit 10;


-- Another Solution 

select
c.city_name,
count(*) as orders,
round(100 * count(*)/sum(count(*)) over(),2)
as percent_of_total
from orders o
join customers cu 
on cu.customer_id = o.customer_id
join cities c
on c.city_id = cu.city_id
group by c.city_name
order by orders desc
limit 10;


-- 3. For each express city, find the % of express orders delivered after 60 minutes.

with express as (
select c.city_name,
timestampdiff(minute, o.order_datetime,
o.delivered_datetime) as mins
from orders o
join customers cu 
on cu.customer_id = o.customer_id
join cities c
on c.city_id = cu.city_id
where o.delivery_type ='Express'
and o.delivered_datetime is not null
)
select 
city_name,
count(*) as express_orders,
sum(mins > 60) as breached,
round(100 * sum(mins > 60)/count(*), 2) as breach_pct
from express
group by city_name
order by breach_pct desc;

-- 4. Compare Fever & Cold sales in Sep–Oct 2026 with Sep–Oct 2025, by region, with YoY growth %.


WITH season AS (
  SELECT c.region,
    SUM(CASE WHEN YEAR(o.order_datetime) = 2025
      THEN oi.quantity * oi.unit_price ELSE 0 END)
      AS sales_2025,
    SUM(CASE WHEN YEAR(o.order_datetime) = 2026
      THEN oi.quantity * oi.unit_price ELSE 0 END)
      AS sales_2026
  FROM orders o
  JOIN order_items oi ON oi.order_id = o.order_id
  JOIN products p     ON p.product_id = oi.product_id
  JOIN customers cu   ON cu.customer_id = o.customer_id
  JOIN cities c       ON c.city_id = cu.city_id
  WHERE p.category = 'Fever & Cold'
    AND oi.item_status = 'Fulfilled'
    AND o.order_status = 'Delivered'
    AND MONTH(o.order_datetime) IN (9, 10)
  GROUP BY c.region
)
SELECT region, sales_2025, sales_2026,
  ROUND(100 * (sales_2026 - sales_2025) / sales_2025, 1)
    AS yoy_growth_pct
FROM season
ORDER BY yoy_growth_pct DESC;

-- 5.Count fever-panel test bookings per city per week since Aug 2026. Flag weeks that jumped more than 50% over the previous week. 

WITH weekly AS (
  SELECT c.city_name,
    YEARWEEK(b.booking_datetime, 3) AS yr_wk,
    COUNT(*) AS bookings
  FROM lab_bookings b
  JOIN lab_tests t ON t.test_id = b.test_id
  JOIN phlebotomists ph
    ON ph.phlebotomist_id = b.phlebotomist_id
  JOIN cities c   ON c.city_id = ph.city_id
  WHERE t.test_category = 'Fever Panel'
    AND b.booking_datetime >= '2026-08-01'
  GROUP BY c.city_name, yr_wk
),
wow AS (
  SELECT *, LAG(bookings) OVER (
    PARTITION BY city_name
    ORDER BY yr_wk) AS prev_week
  FROM weekly
)
SELECT city_name, yr_wk, prev_week, bookings,
  ROUND(100 * (bookings - prev_week) / prev_week, 1)
    AS wow_growth_pct
FROM wow
WHERE bookings >= 15
  AND (bookings - prev_week) / prev_week > 0.5
ORDER BY yr_wk, city_name;


-- 6. For Sep–Oct 2026, list Fever & Cold products marked Out of Stock, with orders affected and units lost, by city.

SELECT
  c.city_name,
  p.product_name,
  COUNT(DISTINCT oi.order_id) AS orders_affected,
  SUM(oi.quantity)            AS units_lost
FROM order_items oi
JOIN orders o     ON o.order_id = oi.order_id
JOIN products p   ON p.product_id = oi.product_id
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN cities c     ON c.city_id = cu.city_id
WHERE oi.item_status = 'Out of Stock'
  AND p.category = 'Fever & Cold'
  AND o.order_datetime >= '2026-09-01'
  AND o.order_datetime <  '2026-11-01'
GROUP BY c.city_name, p.product_name
HAVING orders_affected >= 5
ORDER BY orders_affected DESC;


-- 7. Rank phlebotomists within each city by completed collections. Return ranks 1 to 3, including ties.

WITH perf AS (
  SELECT c.city_name, ph.phlebotomist_name,
    SUM(b.collection_status = 'Collected') AS collected,
    SUM(b.collection_status = 'Missed')    AS missed
  FROM lab_bookings b
  JOIN phlebotomists ph
    ON ph.phlebotomist_id = b.phlebotomist_id
  JOIN cities c ON c.city_id = ph.city_id
  GROUP BY c.city_name, ph.phlebotomist_id,
           ph.phlebotomist_name
),
ranked AS (
  SELECT *, DENSE_RANK() OVER (
    PARTITION BY city_name
    ORDER BY collected DESC) AS rnk
  FROM perf
)
SELECT city_name, rnk, phlebotomist_name, collected, missed
FROM ranked
WHERE rnk <= 3
ORDER BY city_name, rnk;

-- 8. By category, find items switched to a cheaper generic, the % switched, and total customer savings.

SELECT
  bought.category,
  COUNT(*) AS total_items,
  SUM(oi.substituted_from_product_id IS NOT NULL)
    AS switched_items,
  ROUND(100 * SUM(oi.substituted_from_product_id
    IS NOT NULL) / COUNT(*), 2) AS switched_pct,
  ROUND(SUM((original.selling_price - oi.unit_price)
    * oi.quantity), 2) AS customer_savings
FROM order_items oi
JOIN products bought
  ON bought.product_id = oi.product_id
LEFT JOIN products original
  ON original.product_id = oi.substituted_from_product_id
WHERE oi.item_status = 'Fulfilled'
GROUP BY bought.category
ORDER BY customer_savings DESC;



