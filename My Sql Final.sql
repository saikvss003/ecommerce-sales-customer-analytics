-- 14th question

WITH Customer_matrics as (
SELECT customerID,
	   sum(`Sale price`) as Total_Revenue,
       count(DISTINCT orderID) as Order_Frequency,
       avg(`Sale Price`) as avg_order_value
       from orders
       where customerID is not null
       group by customerID
),
normalised_matrics as (
select customerid,
        total_revenue,
        order_frequency,
        avg_order_value,
       coalesce((Total_Revenue-MIN(Total_Revenue) over())/NULLIF(Max(Total_Revenue) over() - Min(Total_Revenue) over(),0),0) as Norm_Revenue,
       coalesce((Order_Frequency-MIN(Order_Frequency) over())/NULLIF(Max(Order_Frequency) over() - Min(order_frequency) over(),0),0) as Norm_Frequency,
       coalesce((avg_order_value - MIN(avg_order_value) over())/NULLIF(Max(avg_order_value) over() - Min(avg_order_value) over(),0),0) as Norm_aov
       from customer_matrics
)
select customerid,
        total_revenue,
        order_frequency,
        ROUND(avg_order_value,2) as avg_order_value,
ROUND((0.5 * Norm_Revenue) + (0.3 * Norm_Frequency) + (0.2 * Norm_aov),4) as composite_score
from normalised_matrics
order by composite_score desc
limit 5;

-- 15th Question

WITH Monthly_Sales as (
select  date_format(str_to_date(orderdate,"%d-%b-%y"),"%Y-%m") as order_month,
        sum(`sale price`) as total_revenue
        from orders 
        where orderid is not null
        group by order_month
),
lagged_sales as (
 select  order_month,
        total_revenue,
        lag(total_revenue) over(order by order_month) as previous_month_revenue
        from Monthly_Sales
)
select order_month,
       total_revenue,
       previous_month_revenue,
       ROUND((total_revenue - previous_month_revenue)/NULLIF(previous_month_revenue,0)*100,2) as MOM_Growth_percentage
       from lagged_sales;
       
-- 16th Question

With monthly_category_revenue as 
(
select date_format(str_to_date(orderdate,"%d-%b-%y"),"%Y-%m") as order_month,
        `product category`,
        sum(`sale price`) as Monthly_Revenue 
        from orders 
        where orderid is not null
        group by order_month,`product category` 
)
select order_month,
       `product category`,
       Monthly_Revenue,
       ROUND(avg(Monthly_Revenue) over( partition by `product category` order by order_month rows between 2 preceding and current row),2)
       as avg_Three_month
       from monthly_category_revenue
       
-- 17th Question

with frequent_customers as (
select customerid, 
      count(distinct orderid) as count_orders
      from orders
      group by customerid
      having count(distinct orderid)>=10
)
update orders o
       join frequent_customers fc
       on fc.customerid = o.customerid
       set `sale price`= ROUND(`sale price`* 0.85,2) 
       
-- 18th question

with frequent_customers as (
select customerid, 
      count(distinct orderid) as orders_count
      from orders
      group by customerid
      having count(distinct orderid) >=1
),
customer_orders as (
select distinct 
       o.customerid,
       o.orderid,
       str_to_date(o.orderdate,"%d-%b-%y") as order_dt
       from orders o
       join frequent_customers fc 
       on fc.customerid = o.customerid 
),
order_gaps as (
select customerid,
       orderid,
       order_dt,
       lag(order_dt) over(partition by customerid order by order_dt asc) as prev_order_date,
       datediff(order_dt, lag(order_dt) over(partition by customerid order by order_dt asc)) as days_btw_orders
       from customer_orders
)
select round(avg(days_btw_orders),2) as avg_days_between_consecutive_orders
from order_gaps

-- 19th Question 

with sum_revenue_customer as (
select customerid,
       sum(`sale Price`) as total_revenue
       from orders
       group by customerid
),
avg_revenue_customer as (
       select 
       avg(total_revenue) as avg_revenue
       from sum_revenue_customer
)
select  src.customerid,
	    src.total_revenue,
        ROUND(arc.avg_revenue,2) AS avg_revenue
        from sum_revenue_customer src
        cross join avg_revenue_customer arc
        where src.total_revenue > 1.3*(arc.avg_revenue)
	    order by src.total_revenue desc
        
-- 20th question

with revenue_per_category_date as (
select `product category`,
date_format(str_to_date(orderdate,"%d-%b-%y"),"%Y") as order_dt,
sum(`sale price`) as total_sales
from orders
group by `product category`,order_dt
),
prev_year_revenue as (
select `product category`,
       order_dt,
       total_sales,
	   lag(total_sales) over(partition by `product category` order by order_dt asc) as prev_yr_sales
       from revenue_per_category_date 
)
select `product category`,
        order_dt,
        total_sales,
        prev_yr_sales,
        (total_sales - prev_yr_sales) AS sales_increase,
        ((total_sales - prev_yr_sales)/prev_yr_sales)*100 as yoy_percentage
        from prev_year_revenue
        where order_dt ="2020"
        order by yoy_percentage desc
        limit 3;
        
-- 8th subjective question 1st query 
        
        WITH spend_data AS (
      SELECT c.customerid, 
      SUM(o.`sale price`) AS Total_spends
  FROM orders o
    JOIN customers c ON c.customerid = o.customerid
    GROUP BY c.customerid
),
ranked AS (
SELECT Total_spends,
        PERCENT_RANK() OVER (ORDER BY Total_spends) AS pr
    FROM spend_data
)
SELECT 
  MIN(CASE WHEN pr >= 0.50 THEN Total_spends END) AS median_approx,
 MIN(CASE WHEN pr >= 0.75 THEN Total_spends END) AS p75_approx,

 MIN(CASE WHEN pr >= 0.90 THEN Total_spends END) AS p90_approx
FROM ranked;

-- 8th subjective question 2nd query 

select c.customerid,
        max(o.`sale price`) as Total_spends
from orders o
join customers c 
on c.customerid = o.customerid
group by c.customerid
order by total_spends desc