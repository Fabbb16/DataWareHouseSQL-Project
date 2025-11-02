use datawarehouse;
EXEC dbo.load_dbo;
EXEC silver.sp_DataCleaningTiming;



-- selcet statements to see if the data was actually loaded from the import table from
Select * from dbo.crm_cust_info;
Select * from dbo.crm_prd_info;
Select * from dbo.crm_sales_details;
Select * from dbo.erp_cust;
Select * from dbo.erp_loc;
Select * from dbo.erp_px_cat;

-- Creating schemas for the db
Create schema BRONZE;
Create schema SILVER;
Create schema GOLD;



-- QUALITY CHECK FOR BRONZE LAYER
-- TABLE 1 CRM

-- check for primary key
Select count(*),cst_id from dbo.crm_cust_info
group by cst_id
having count(*) > 1 or cst_id is null;


-- check for unwanted space

Select * from dbo.crm_cust_info where cst_firstname != TRIM(cst_firstname);

-- data consistency
Select distinct cst_gndr from dbo.crm_cust_info;


-- CHECK FOR DUPLICATES IN SILVER LAYER
-- This should tell us that the data cleaning from the bronze was done successfully and in the silver layer was inouted all the cleaned data

Select count(*),cst_id from silver.crm_cust_info
group by cst_id
having count(*) > 1 or cst_id is null;



-- QUALITY CHECK FOR BRONZE LAYER
-- TABLE 2 CRM
Select 
prd_id,
prd_key,
replace(substring(prd_key, 1, 5), '-', '_') as CategoryID,
prd_nm,
prd_cost,
prd_line,
prd_start_date,
prd_end_date
From dbo.crm_prd_info
Where replace(substring(prd_key, 1, 5), '-', '_') Not In
(Select distinct erp_id from dbo.erp_px_cat);


Select 
prd_id,
prd_key,
replace(substring(prd_key, 1, 5), '-', '_') as CategoryID,
substring(prd_key, 7, Len(prd_key)) as ProductKEY,
prd_nm,
prd_cost,
prd_line,
prd_start_date,
prd_end_date
From dbo.crm_prd_info
Where substring(prd_key, 7, Len(prd_key))  In
(Select sls_prd_key from dbo.crm_sales_details);


-- Query to see if the name has any spaces
Select prd_nm 
From dbo.crm_prd_info
Where prd_nm != TRIM(prd_nm);


-- prd cost

Select prd_cost 
From dbo.crm_prd_info
Where prd_cost is Null;

-- Select the quality of end date
Select * from dbo.crm_prd_info
Where prd_end_date < prd_start_date;


SELECT 
    prd_id,
    prd_key,
    prd_nm,
    prd_start_date,
    prd_end_date,
    DATEADD(DAY, -1, LEAD(prd_start_date) OVER (
        PARTITION BY prd_key 
        ORDER BY prd_start_date
    )) AS prd_test_date
FROM dbo.crm_prd_info
WHERE prd_key IN ('AC-HE-HL-U509R', 'AC-HE-HL-U509');



-- Clearing the third table(CRM)

-- First column
Select
sls_ord_num,
sls_prd_key,
sls_cust_id,
sls_order_dt,
sls_ship_dt,
sls_due_dt,
sls_sales,
sls_quantity,
sls_price
From dbo.crm_sales_details
Where sls_ord_num != TRIM(sls_ord_num);

-- Second and Third Column
Select
sls_ord_num,
sls_prd_key,
sls_cust_id,
sls_order_dt,
sls_ship_dt,
sls_due_dt,
sls_sales,
sls_quantity,
sls_price
From dbo.crm_sales_details
Where sls_prd_key NOT In (Select prd_key From silver.crm_prd_info);


Select
sls_ord_num,
sls_prd_key,
sls_cust_id,
sls_order_dt,
sls_ship_dt,
sls_due_dt,
sls_sales,
sls_quantity,
sls_price
From dbo.crm_sales_details
Where sls_cust_id NOT In (Select cst_id From silver.crm_cust_info);

-- Fourth Colunm
-- Order date must be earlier than 2 other dates

Select * From dbo.crm_sales_details Where sls_order_dt > sls_ship_dt OR sls_order_dt > sls_due_dt;

-- it was good


-- sales = qty * price and those columns do not accept negative values or Nulls or zeros

Select Distinct
sls_sales as old_sls_sales,
sls_quantity as old_sls_quantity,
sls_price as old_sls_price,

Case When sls_sales is Null OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price)
        THEN sls_quantity * ABS(sls_price)
    Else sls_sales
End as sls_sales,

Case When sls_price is Null OR sls_price <= 0 OR sls_price != sls_sales / sls_quantity
        THEN sls_sales / NULLIF(sls_quantity,0)
    Else sls_price
End as sls_price

From dbo.crm_sales_details
Where sls_sales != sls_quantity * sls_price
OR sls_sales is Null OR sls_quantity is Null OR sls_price is Null
OR sls_sales <= 0 OR sls_quantity <= 0 OR sls_price <= 0;

-- --------------------------------------------


    Select Distinct
    ci.cst_gndr,
    ca.erp_gender,
    CASE When ci.cst_gndr != 'n/a' Then ci.cst_gndr
        Else COALESCE(ca.erp_gender, 'n/a')
    End as new_gender
    From silver.crm_cust_info as ci
    LEFT JOIN silver.erp_cust as ca
    ON ci.cst_key = ca.erp_cid
    LEFT JOIN silver.erp_loc as la
    ON ci.cst_key = la.erp_cid Order By 1,2;