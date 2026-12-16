# E-Commerce Sales and Customer Analytics

**Data Analyst Capstone Project · SQL · Power BI · Excel**

An end-to-end analysis of **1,12,991 orders** from an online retailer in Ghana (2015–2020). The project cleans and models the data, answers 20 objective and 16 subjective business questions with MySQL and DAX, and presents the findings in a 3-tab interactive Power BI dashboard.

---

## Table of contents

- [Problem statement](#problem-statement)
- [Dataset](#dataset)
- [Tools used](#tools-used)
- [Repository structure](#repository-structure)
- [Data model](#data-model)
- [Data cleaning](#data-cleaning)
- [Key DAX measures](#key-dax-measures)
- [SQL analysis](#sql-analysis)
- [Dashboard](#dashboard)
- [Key insights](#key-insights)
- [Recommendations](#recommendations)
- [How to use this project](#how-to-use-this-project)
- [Author](#author)

---

## Problem statement

On paper the business looks healthy: **₹10.72 Cr** in revenue across 44 products, 5 categories and 26 locations. Underneath, three warning signs stand out:

| Signal | Value |
|---|---|
| Orders returned | **27%** (30,523 of 1,12,991) |
| Average customer rating | **2.73 / 5** |
| Repeat customers | **0**, every customer ordered exactly once |

The goal was to find out what really drives revenue, returns and ratings, and where leadership should act first.

---

## Dataset

| Table | Rows | Columns | Description |
|---|---|---|---|
| `orders` | 1,12,991 | 19 | One row per order: dates, product, category, sub-category, unit price, quantity, shipping fee, sale price, status, return reason, rating, delivery type, location |
| `customers` | 1,12,999 | 3 | CustomerID, Customer Age, Customer Gender |

**At a glance:** 6,02,806 units sold · 44 products · 5 categories · 26 locations · 3 delivery types · average delivery time 9.41 days

**Customers vs orders:** 1,12,999 customers and 1,12,991 orders. 9 customers never placed an order, and 1 order has a CustomerID that is not in the customers table.

**Pricing rule in the data:** `Sale Price = (Unit Price × Order Quantity) + Shipping Fee`

---

## Tools used

| Tool | Used for |
|---|---|
| **Power Query (M)** | Cleaning, merging Customer Age into Orders, data types |
| **Power BI Desktop** | Data model, DAX measures, 3-tab dashboard |
| **MySQL / MySQL Workbench** | CTEs, window functions and the EER diagram (Q14–Q20, subjective Q8) |
| **Microsoft Excel** | Source data and checks |

---

## Repository structure

```
├── My_Sql_Final.sql      # MySQL queries: objective Q14–Q20 and subjective Q8
├── Powerbi_final.pbix    # Power BI report: data model, DAX measures, dashboard
├── PPT_Final.pptx        # Storytelling presentation of findings
├── Word_final.docx       # Full written answers to all objective and subjective questions
└── README.md
```

---

## Data model

### MySQL

- **customers**: `CustomerID` (PK), `Customer Age`, `Customer Gender`
- **orders**: `OrderID` (PK), `CustomerID` (FK → customers.CustomerID), plus 17 order attributes
- **Relationship:** one-to-many, non-identifying (`fk_orders_customers`)

```mermaid
erDiagram
    customers ||--o{ orders : "CustomerID"
    customers {
        INT CustomerID PK
        INT Customer_Age
        TEXT Customer_Gender
    }
    orders {
        INT OrderID PK
        INT CustomerID FK
        TEXT OrderDate
        TEXT Delivery_Date
        TEXT Location
        TEXT Zone
        TEXT Delivery_Type
        TEXT Product_Category
        TEXT SubCategory
        TEXT Product
        INT Unit_Price
        INT Shipping_Fee
        INT Order_Quantity
        INT Sale_Price
        TEXT Status
        TEXT Reason
        INT Rating
        INT Customer_Age
        INT Date_Difference
    }
```

### Power BI (star schema)

- **Fact table:** `Orders`
- **Dimension tables:** `Customers`, `Calendar`
- `Customers` 1 → * `Orders` on CustomerID (cross-filter: both, so age and gender slicers filter orders)
- `Calendar` 1 → * `Orders` on date (marked as date table)

```mermaid
erDiagram
    CUSTOMERS ||--o{ ORDERS : "CustomerID"
    CALENDAR  ||--o{ ORDERS : "Date"
    CUSTOMERS {
        int CustomerID PK
        int CustomerAge
        string CustomerGender
    }
    ORDERS {
        int OrderID PK
        int CustomerID FK
        date OrderDate
        date DeliveryDate
        string ProductCategory
        string Product
        decimal SalePrice
        string Status
        int Rating
    }
    CALENDAR {
        date Date PK
        int Year
        int Month
    }
```

---

## Data cleaning

All cleaning was done in Power Query before analysis:

1. **Removed empty import columns:** Column18 to Column22.
2. **Set data types:** Date for Order Date and Delivery Date, Decimal for prices, Whole Number for IDs, quantity, fee and rating.
3. **Fixed text inconsistencies in `Reason`:** spelling (`"Delivey"` → `"Delivery"`) and hyphen spacing, so return reasons group correctly.
4. **Handled blanks:** blank `Reason` on delivered orders set to `"Not Applicable"`; null CustomerID, Product Category and Unit Price rows removed.
5. **Merged Customer Age into Orders:** Merge Queries on CustomerID with a Left Outer join.
6. **Created a delivery-time column:** `Date Difference` (days between order and delivery).

In MySQL, text dates are converted with `STR_TO_DATE(orderdate, '%d-%b-%y')`.

---

## Key DAX measures

```dax
Total Revenue      = SUM(Orders[Sale Price])
Total Quantity     = SUM(Orders[Order Quantity])
Date Difference    = DATEDIFF(Orders[OrderDate], Orders[Delivery Date], DAY)        -- calculated column
Average of days    = CALCULATE(AVERAGE(Orders[Date Difference]), Orders[Status] = "Delivered")
Returned Products  = CALCULATE(DISTINCTCOUNT(Orders[OrderID]), Orders[Status] = "Returned")

-- Fashion sales shipped from abroad (row iterator + CALCULATE)
per cat per delivery sales =
    CALCULATE(
        SUMX(Orders, Orders[Sale Price]),
        Orders[Product Category] = "Fashion",
        Orders[Delivery Type] = "Shipped from Abroad"
    )

-- Time intelligence
Calendar             = CALENDAR(MIN(Orders[OrderDate]), MAX(Orders[OrderDate]))
Same period last year = CALCULATE([Total Revenue], SAMEPERIODLASTYEAR(Calendar[Date]))
```

**DAX functions used:** `SUM`, `SUMX`, `AVERAGE`, `DISTINCTCOUNT`, `CALCULATE`, `DATEDIFF`, `CALENDAR`, `YEAR`, `MONTH`, `SAMEPERIODLASTYEAR`

---

## SQL analysis

| # | Question | Techniques |
|---|---|---|
| Q14 | Top 5 customers by a composite score (50% revenue, 30% frequency, 20% average order value) | CTEs, min-max normalisation with `MIN/MAX() OVER()`, `NULLIF`, `COALESCE` |
| Q15 | Month-over-month revenue growth | `STR_TO_DATE`, `DATE_FORMAT`, `LAG()` |
| Q16 | Rolling 3-month average revenue per category | `AVG() OVER (PARTITION BY … ROWS BETWEEN 2 PRECEDING AND CURRENT ROW)` |
| Q17 | 15% discount for customers with 10+ orders | `UPDATE … JOIN` with a CTE |
| Q18 | Average days between consecutive orders (5+ orders) | `LAG()`, `DATEDIFF` |
| Q19 | Customers with revenue more than 30% above average | CTEs, `CROSS JOIN` |
| Q20 | Top 3 categories by year-over-year sales growth | `LAG()` by category, YoY % |
| Subj. Q8 | Spend percentiles for loyalty tiers | `PERCENT_RANK()` |

**Note on results:** every customer in the data placed exactly one order. So Q17 updates 0 rows, Q18 returns NULL, and the composite score in Q14 tops out at 0.7000 (39 customers tie). The queries are written to work correctly on data with repeat customers.

---

## Dashboard

The report has three dashboard tabs, each with its own slicers:

| Tab | For | Shows |
|---|---|---|
| **Main** | Leadership | KPI cards (603K units, ₹10.72 Cr revenue, 2.73 rating), revenue by category, yearly revenue trend |
| **Product** | Management | Average rating by category and a product table that flags the weakest-rated items |
| **Individual Product** | Stakeholders | One product's category, rating, units and revenue, colour-coded red to green |

**Slicers:** Year, Product Category, Customer Age, Gender, Delivery Type

---

## Key insights

1. **Revenue was flat for 5 years, then jumped 43% in 2020** (₹2.40 Cr vs ₹1.68 Cr in 2019). Unique customers rose from 17,624 in 2015 to 25,179 in 2020.
2. **Health & Beauty and Fashion drive 63% of units sold.** Electronics sells the fewest units (36K).
3. **Returns have five near-equal causes (about 19% each):** quality defects, missing parts, not fitting expectations, wrong item and description mismatch. Quality, fulfilment and listing accuracy all need fixing.
4. **Ratings do not drive revenue.** 5-star orders earn the least (₹1.55 Cr) and 2-star orders the most (₹2.56 Cr). Price point and category matter more than stars.
5. **Delivery type sets wait time** (Express 3.5, Standard 10.0, Shipped from Abroad 15.0 days), but wait time does not move ratings. Order status does: returned orders average 2.0 against 3.0 for delivered ones.
6. **74% of revenue comes from 4 locations:** Greater Accra, Ashanti, Western and Weija.
7. **September is the weakest month,** about 20% below January.
8. **Zero repeat customers.** Every customer bought once, which is the biggest untapped source of revenue.

---

## Recommendations

- **Cut returns to lift ratings:** supplier QC audits, barcode checks before dispatch, audited listing photos and sizes, and a post-delivery feedback prompt.
- **Price and time offers smarter:** run September promotions and make high-priced, low-volume items (for example Canon DSLRs) easier to buy with no-cost EMI and bundles.
- **Turn one-time buyers into repeat customers:** a tiered loyalty programme (Platinum, Gold, Silver, Welcome) based on spend percentiles, led by a welcome offer on the second order.
- **Where not to spend:** faster shipping or price cuts alone will not fix ratings; returns will.

---

## How to use this project

**Power BI**
1. Install [Power BI Desktop](https://powerbi.microsoft.com/desktop/) (free).
2. Open `Powerbi_final.pbix`.
3. Use the **Main**, **Product** and **Individual Product** tabs and the slicers to explore.

**SQL**
1. Import the Orders and Customers data into a MySQL database (for example with MySQL Workbench's Table Data Import Wizard).
2. Open `My_Sql_Final.sql` and run each query block.

**Reports**
- `Word_final.docx` has the full answer to every question, with screenshots.
- `PPT_Final.pptx` presents the story: problem, data, analysis, conclusion, recommendations and dashboard.

---

## Author

**KVSS Bharadwaj**
Data Analyst Capstone Project, Newton School

Thanks to **Rushika Kale** (Newton School) for guidance and feedback throughout the project.
