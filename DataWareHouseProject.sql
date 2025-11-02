-- create the databse
Create Database Datawarehouse;

-- use that database(connect to that db)
use Datawarehouse;



-- BRONZE LAYER
-- creating tables

Create Table dbo.crm_cust_info (
	cst_id INT,
    cst_key varchar(500),
    cst_firstname varchar(500),
    cst_lastname varchar(500),
    cst_marital_status varchar(500),
    cst_gndr varchar(500),
    cst_create_date datetime
); 


Create Table dbo.crm_prd_info (
	prd_id INT,
	prd_key varchar(50),
	prd_nm varchar(50),
	prd_cost INT,
	prd_line varchar(50),
	prd_start_date date,
	prd_end_date date
);

Create Table dbo.crm_sales_details (
	sls_ord_num varchar(50),
	sls_prd_key varchar(50),
	sls_cust_id int,
	sls_order_dt date,
	sls_ship_dt date,
	sls_due_dt date,
	sls_sales int,
	sls_quantity int,
	sls_price int
);

DROP TABLE dbo.crm_sales_details;

Create Table dbo.erp_cust (
	erp_cid varchar(50),
	erp_b_date date,
	erp_gender varchar(50)
);

Create Table dbo.erp_loc (
	erp_cid varchar(50),
	erp_country varchar(50)
);


Create Table dbo.erp_px_cat (
	erp_id varchar(50),
	erp_cat varchar(50),
	erp_subcat varchar(50),
	erp_maintenance varchar(50)
);


-- SILVER LAYER
-- Creating tables
Create Table silver.crm_cust_info (
	cst_id INT,
    cst_key varchar(500),
    cst_firstname varchar(500),
    cst_lastname varchar(500),
    cst_marital_status varchar(500),
    cst_gndr varchar(500),
    cst_create_date datetime,
    dwh_create_date datetime default CURRENT_TIMESTAMP
); 


Create Table silver.crm_prd_info (
	prd_id INT,
	cat_id varchar(50),
	prd_key varchar(50),
	prd_nm varchar(50),
	prd_cost INT,
	prd_line varchar(50),
	prd_start_date date,
	prd_end_date date,
);

DROP Table silver.crm_sales_details;

Create Table silver.crm_sales_details (
	sls_ord_num varchar(50),
	sls_prd_key varchar(50),
	sls_cust_id int,
	sls_order_dt date,
	sls_ship_dt date,
	sls_due_dt date,
	sls_sales int,
	sls_quantity int,
	sls_price int,
    dwh_create_date datetime default CURRENT_TIMESTAMP
);

Create Table silver.erp_cust (
	erp_cid varchar(50),
	erp_b_date date,
	erp_gender varchar(50),
    dwh_create_date datetime default CURRENT_TIMESTAMP
);

Create Table silver.erp_loc (
	erp_cid varchar(50),
	erp_country varchar(50),
    dwh_create_date datetime default CURRENT_TIMESTAMP
);


Create Table silver.erp_px_cat (
	erp_id varchar(50),
	erp_cat varchar(50),
	erp_subcat varchar(50),
	erp_maintenance varchar(50),
    dwh_create_date datetime default CURRENT_TIMESTAMP
);


-- Insert data into tables (BRONZE LAYER)
-- TRUNCATE method  empties the table completely
/* 
Stored procedures in SQL Server are like pre-packaged scripts that you can run on demand.
Instead of running over and over one script we can run the stored procedure
*/

CREATE OR ALTER PROCEDURE dbo.load_dbo AS
BEGIN
	BEGIN TRY

		DECLARE @start_time DATETIME, @end_time DATETIME;

		PRINT '===========================';
		PRINT 'LOADING THE BRONZE LAYER';
		PRINT '===========================';


		PRINT '===============================';
		PRINT 'LOADING THE CRM TABLES';
		PRINT '===============================';

		SET @start_time = GETDATE();
		TRUNCATE TABLE dbo.crm_cust_info;
		BULK INSERT dbo.crm_cust_info
		FROM 'C:\cust_info.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);
		SET @end_time = GETDATE();
		PRINT '>> LOAD DURATION for the dbo.crm_cust_info: ' + CAST(DATEDIFF(second, @start_time, @end_time) AS VARCHAR) + 'seconds'; 

		TRUNCATE TABLE dbo.crm_prd_info;
		BULK INSERT dbo.crm_prd_info
		FROM 'C:\Users\User\Downloads\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_crm\prd_info.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);

		TRUNCATE TABLE dbo.crm_sales_details;
		BULK INSERT dbo.crm_sales_details
		FROM'C:\Users\User\Downloads\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_crm\sales_details.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);

		PRINT '===============================';
		PRINT 'LOADING THE ERP TABLES';
		PRINT '===============================';
		TRUNCATE TABLE dbo.erp_cust;
		BULK INSERT dbo.erp_cust
		FROM 'C:\Users\User\Downloads\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\CUST_AZ12.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);

		TRUNCATE TABLE dbo.erp_loc;
		BULK INSERT dbo.erp_loc
		FROM 'C:\Users\User\Downloads\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\LOC_A101.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);


		TRUNCATE TABLE dbo.erp_px_cat;
		BULK INSERT dbo.erp_px_cat
		FROM 'C:\Users\User\Downloads\sql-data-warehouse-project\sql-data-warehouse-project\datasets\source_erp\PX_CAT_G1V2.csv'
		WITH (
			FIRSTROW = 2,
			FIELDTERMINATOR = ',',
			TABLOCK
		);
	END TRY

	BEGIN CATCH
		PRINT '=====================';
		PRINT 'ERROR DURING LOADING TEH BRONZE LAYER';
		PRINT '=====================';
	END CATCH
END


------------------------------------------
-- Silver Layer
------------------------------------------

-- DATA CLEANING

--FIRST TABLE
INSERT INTO silver.crm_cust_info (
    cst_id,
    cst_key,
    cst_firstname,
    cst_lastname,
    cst_gndr,
    cst_marital_status,
    cst_create_date
)
SELECT 
    cst_id,
    cst_key,
    TRIM(cst_firstname),
    TRIM(cst_lastname),
    CASE 
        WHEN TRIM(UPPER(cst_gndr)) = 'F' THEN 'FEMALE'
        WHEN TRIM(UPPER(cst_gndr)) = 'M' THEN 'MALE'
        ELSE 'n/a'
    END,
    CASE 
        WHEN TRIM(UPPER(cst_marital_status)) = 'M' THEN 'MARRIED'
        WHEN TRIM(UPPER(cst_marital_status)) = 'S' THEN 'SINGLE'
        ELSE 'n/a'
    END,
    cst_create_date
FROM (
    SELECT *, ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
    FROM dbo.crm_cust_info
    WHERE cst_id IS NOT NULL
) AS t
WHERE flag_last = 1;

-- Verify the Table after Cleaning
Select * From silver.crm_cust_info;


-- Second Table
WITH prd_cte AS (
    SELECT 
        prd_id,
        REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
        SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
        prd_nm,
        ISNULL(prd_cost, 0) AS prd_cost,
        CASE 
            WHEN TRIM(UPPER(prd_line)) = 'M' THEN 'Mountain'
            WHEN TRIM(UPPER(prd_line)) = 'R' THEN 'Road'
            WHEN TRIM(UPPER(prd_line)) = 'S' THEN 'Other Sales'
            WHEN TRIM(UPPER(prd_line)) = 'T' THEN 'Touring'
            ELSE 'n.a'
        END AS prd_line,
        CAST(prd_start_date AS DATE) AS prd_start_date,
        CAST(DATEADD(DAY, -1, LEAD(prd_start_date) OVER (
            PARTITION BY prd_key 
            ORDER BY prd_start_date
        )) AS DATE) AS prd_end_date
    FROM dbo.crm_prd_info
)
INSERT INTO silver.crm_prd_info (
    prd_id,
    cat_id,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_date,
    prd_end_date
)
SELECT 
    prd_id,
    cat_id,
    prd_key,
    prd_nm,
    prd_cost,
    prd_line,
    prd_start_date,
    prd_end_date
FROM prd_cte;

-- Verify the Table after Cleaning
Select * From silver.crm_prd_info;

-- Third Table
Insert Into  silver.crm_sales_details (
	sls_ord_num,
	sls_prd_key,
	sls_cust_id,
	sls_order_dt,
	sls_ship_dt,
	sls_due_dt,
	sls_quantity,
	sls_sales,
	sls_price
)
Select
sls_ord_num,
sls_prd_key,
sls_cust_id,
sls_order_dt,
sls_ship_dt,
sls_due_dt,
sls_quantity,
Case When sls_sales is Null OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price)
        THEN sls_quantity * ABS(sls_price)
    Else sls_sales
End as sls_sales,

Case When sls_price is Null OR sls_price <= 0 OR sls_price != sls_sales / sls_quantity
        THEN sls_sales / NULLIF(sls_quantity,0)
    Else sls_price
End as sls_price
From dbo.crm_sales_details;

-- Verify the Table after Cleaning
Select * From silver.crm_sales_details;

-- Fourth Table
INSERT INTO silver.erp_cust (
			erp_cid,
			erp_b_date,
			erp_gender
		)
		SELECT
			CASE
				WHEN erp_cid LIKE 'NAS%' THEN SUBSTRING(erp_cid, 4, LEN(erp_cid)) 
				ELSE erp_cid
			END AS cid, 
			CASE
				WHEN erp_b_date > GETDATE() THEN NULL
				ELSE erp_b_date
			END AS erp_b_date, -- Set future birthdates to NULL
			CASE
				WHEN UPPER(TRIM(erp_gender)) IN ('F', 'FEMALE') THEN 'Female'
				WHEN UPPER(TRIM(erp_gender)) IN ('M', 'MALE') THEN 'Male'
				ELSE 'n/a'
			END AS erp_gender 
		FROM dbo.erp_cust;


-- Verify the Table after Cleaning
Select * From silver.erp_cust;

-- Fifth Table

INSERT INTO silver.erp_loc (
			erp_cid,
			erp_country
		)
		SELECT
			REPLACE(erp_cid, '-', '') AS erp_cid, 
			CASE
				WHEN TRIM(erp_country) = 'DE' THEN 'Germany'
				WHEN TRIM(erp_country) IN ('US', 'USA') THEN 'United States'
				WHEN TRIM(erp_country) = '' OR erp_country IS NULL THEN 'n/a'
				ELSE TRIM(erp_country)
			END AS erp_country
		FROM dbo.erp_loc;

-- Verify the Table after Cleaning
Select * From silver.erp_loc;

-- Sixth Table

INSERT INTO silver.erp_px_cat (
		erp_id,
		erp_cat,
		erp_subcat,
		erp_maintenance
)
SELECT
	erp_id,
	erp_cat,
	erp_subcat,
	erp_maintenance
FROM dbo.erp_px_cat;

-- Verify the Table after Cleaning
Select * From silver.erp_px_cat;


-- Creating stored Procedure
CREATE OR ALTER PROCEDURE silver.sp_DataCleaningTiming
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE 
        @StartTime DATETIME,
        @EndTime DATETIME,
        @ElapsedTime VARCHAR(50);

    PRINT 'Starting Data Cleaning Process...';
    PRINT '------------------------------------';

    -- =======================================================
    -- 1. FIRST TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    INSERT INTO silver.crm_cust_info (
        cst_id,
        cst_key,
        cst_firstname,
        cst_lastname,
        cst_gndr,
        cst_marital_status,
        cst_create_date
    )
    SELECT 
        cst_id,
        cst_key,
        TRIM(cst_firstname),
        TRIM(cst_lastname),
        CASE 
            WHEN TRIM(UPPER(cst_gndr)) = 'F' THEN 'FEMALE'
            WHEN TRIM(UPPER(cst_gndr)) = 'M' THEN 'MALE'
            ELSE 'n/a'
        END,
        CASE 
            WHEN TRIM(UPPER(cst_marital_status)) = 'M' THEN 'MARRIED'
            WHEN TRIM(UPPER(cst_marital_status)) = 'S' THEN 'SINGLE'
            ELSE 'n/a'
        END,
        cst_create_date
    FROM (
        SELECT *, ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last
        FROM dbo.crm_cust_info
        WHERE cst_id IS NOT NULL
    ) AS t
    WHERE flag_last = 1;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '1️⃣ crm_cust_info inserted in ' + @ElapsedTime;

    -- =======================================================
    -- 2. SECOND TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    WITH prd_cte AS (
        SELECT 
            prd_id,
            REPLACE(SUBSTRING(prd_key, 1, 5), '-', '_') AS cat_id,
            SUBSTRING(prd_key, 7, LEN(prd_key)) AS prd_key,
            prd_nm,
            ISNULL(prd_cost, 0) AS prd_cost,
            CASE 
                WHEN TRIM(UPPER(prd_line)) = 'M' THEN 'Mountain'
                WHEN TRIM(UPPER(prd_line)) = 'R' THEN 'Road'
                WHEN TRIM(UPPER(prd_line)) = 'S' THEN 'Other Sales'
                WHEN TRIM(UPPER(prd_line)) = 'T' THEN 'Touring'
                ELSE 'n.a'
            END AS prd_line,
            CAST(prd_start_date AS DATE) AS prd_start_date,
            CAST(DATEADD(DAY, -1, LEAD(prd_start_date) OVER (
                PARTITION BY prd_key 
                ORDER BY prd_start_date
            )) AS DATE) AS prd_end_date
        FROM dbo.crm_prd_info
    )
    INSERT INTO silver.crm_prd_info (
        prd_id,
        cat_id,
        prd_key,
        prd_nm,
        prd_cost,
        prd_line,
        prd_start_date,
        prd_end_date
    )
    SELECT * FROM prd_cte;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '2️⃣ crm_prd_info inserted in ' + @ElapsedTime;

    -- =======================================================
    -- 3. THIRD TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    INSERT INTO silver.crm_sales_details (
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_quantity,
        sls_sales,
        sls_price
    )
    SELECT
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        sls_order_dt,
        sls_ship_dt,
        sls_due_dt,
        sls_quantity,
        CASE 
            WHEN sls_sales IS NULL OR sls_sales <= 0 OR sls_sales != sls_quantity * ABS(sls_price)
                THEN sls_quantity * ABS(sls_price)
            ELSE sls_sales
        END,
        CASE 
            WHEN sls_price IS NULL OR sls_price <= 0 OR sls_price != sls_sales / sls_quantity
                THEN sls_sales / NULLIF(sls_quantity, 0)
            ELSE sls_price
        END
    FROM dbo.crm_sales_details;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '3️⃣ crm_sales_details inserted in ' + @ElapsedTime;

    -- =======================================================
    -- 4. FOURTH TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    INSERT INTO silver.erp_cust (
        erp_cid,
        erp_b_date,
        erp_gender
    )
    SELECT
        CASE
            WHEN erp_cid LIKE 'NAS%' THEN SUBSTRING(erp_cid, 4, LEN(erp_cid)) 
            ELSE erp_cid
        END, 
        CASE
            WHEN erp_b_date > GETDATE() THEN NULL
            ELSE erp_b_date
        END,
        CASE
            WHEN UPPER(TRIM(erp_gender)) IN ('F', 'FEMALE') THEN 'Female'
            WHEN UPPER(TRIM(erp_gender)) IN ('M', 'MALE') THEN 'Male'
            ELSE 'n/a'
        END
    FROM dbo.erp_cust;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '4️⃣ erp_cust inserted in ' + @ElapsedTime;

    -- =======================================================
    -- 5. FIFTH TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    INSERT INTO silver.erp_loc (
        erp_cid,
        erp_country
    )
    SELECT
        REPLACE(erp_cid, '-', ''),
        CASE
            WHEN TRIM(erp_country) = 'DE' THEN 'Germany'
            WHEN TRIM(erp_country) IN ('US', 'USA') THEN 'United States'
            WHEN TRIM(erp_country) = '' OR erp_country IS NULL THEN 'n/a'
            ELSE TRIM(erp_country)
        END
    FROM dbo.erp_loc;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '5️⃣ erp_loc inserted in ' + @ElapsedTime;

    -- =======================================================
    -- 6. SIXTH TABLE
    -- =======================================================
    SET @StartTime = GETDATE();

    INSERT INTO silver.erp_px_cat (
        erp_id,
        erp_cat,
        erp_subcat,
        erp_maintenance
    )
    SELECT
        erp_id,
        erp_cat,
        erp_subcat,
        erp_maintenance
    FROM dbo.erp_px_cat;

    SET @EndTime = GETDATE();
    SET @ElapsedTime = CAST(DATEDIFF(SECOND, @StartTime, @EndTime) AS VARCHAR(10)) + ' seconds';
    PRINT '6️⃣ erp_px_cat inserted in ' + @ElapsedTime;

    PRINT '------------------------------------';
    PRINT '✅ Data Cleaning Completed Successfully!';
END;
GO


----------------------------------------------------------------------------------------------
-- Gold Layer
-----------------------------------------------------------------------------------------------

-- star schema 
-- Distinct to remove the duplicates -> THis query checks for duplicates

Select customer_id, COUNT(*) FROM(
    )tSelect Distinct
    ci.cst_id as customer_id,
    ci.cst_key as customer_number,
    ci.cst_firstname as firstname,
    ci.cst_lastname as lastname,
    ci.cst_marital_status as marital_status,
    ci.cst_create_date as create_date,
    ca.erp_b_date as birth_date,
    la.erp_country as country,
    CASE When ci.cst_gndr != 'n/a' Then ci.cst_gndr
        Else COALESCE(ca.erp_gender, 'n/a')
    End as gender
    From silver.crm_cust_info as ci
    LEFT JOIN silver.erp_cust as ca
    ON ci.cst_key = ca.erp_cid
    LEFT JOIN silver.erp_loc as la
    ON ci.cst_key = la.erp_cid
GROUP BY customer_id  Having COUNT(*) > 1;
-- ---------------------------------------------

-- CREATE A VIEW FOR THE GOLD LAYER--> first new dimension

Create View gold.dim_customers AS
SELECT 
    ROW_NUMBER() OVER (ORDER BY customer_id) AS customer_key,
    *
FROM (
    SELECT DISTINCT
        ci.cst_id as customer_id,
        ci.cst_key as customer_number,
        ci.cst_firstname as firstname,
        ci.cst_lastname as lastname,
        la.erp_country as country,
        ci.cst_marital_status as marital_status,
        ci.cst_create_date as create_date,
        ca.erp_b_date as birth_date,
        CASE 
            WHEN ci.cst_gndr != 'n/a' THEN ci.cst_gndr
            ELSE COALESCE(ca.erp_gender, 'n/a')
        END AS gender
    FROM silver.crm_cust_info AS ci
    LEFT JOIN silver.erp_cust AS ca
        ON ci.cst_key = ca.erp_cid
    LEFT JOIN silver.erp_loc AS la
        ON ci.cst_key = la.erp_cid
) AS t;

-- Building dimension Products

Create View gold.dim_products AS
SELECT 
    ROW_NUMBER() OVER (ORDER BY t.product_id) AS product_key,
    *
FROM (
    SELECT DISTINCT
        pn.prd_id AS product_id,
        pn.prd_key AS product_number,
        pn.prd_nm AS product_name,
        pn.cat_id AS category_id,
        pc.erp_cat AS category,
        pc.erp_subcat AS sub_category,
        pc.erp_maintenance,
        pn.prd_cost,
        pn.prd_line,
        pn.prd_start_date AS start_date
    FROM silver.crm_prd_info pn
    LEFT JOIN silver.erp_px_cat pc
        ON pn.cat_id = pc.erp_id
    WHERE pn.prd_end_date IS NULL
) AS t;


-- Creating a Fact Sales
CREATE VIEW gold.fact_sales AS
Select 
sd.sls_ord_num as order_number,
pr.product_key,
cu.customer_id,
sd.sls_order_dt as order_date,
sd.sls_ship_dt as shipping_date,
sd.sls_due_dt as due_date,
sd.sls_sales as sales_amount,
sd.sls_quantity as quantity,
sd.sls_price as price
From silver.crm_sales_details sd
LEFT JOIN gold.dim_products pr
ON sd.sls_prd_key = pr.product_number
LEFT JOIN gold.dim_customers cu
ON sd.sls_cust_id = cu.customer_id;