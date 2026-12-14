/* AdventureWorks2025 | BI schema setup
   Requires restored AdventureWorks2025, compatibility level >= 160
   (GENERATE_SERIES). Existing UserSecurity data is preserved. */
USE AdventureWorks2025;
GO
IF SCHEMA_ID('BI') IS NULL EXEC('CREATE SCHEMA BI AUTHORIZATION dbo;');
GO
-- Grain: one sales order line. Expected: 121317 rows.
CREATE OR ALTER VIEW BI.FactSales AS
SELECT d.SalesOrderDetailID, h.SalesOrderID,
    CAST(h.OrderDate AS DATE) AS OrderDate,
    CAST(h.DueDate AS DATE) AS DueDate,
    CAST(h.ShipDate AS DATE) AS ShipDate,
    h.CustomerID, d.ProductID, h.TerritoryID,
    -- Replace missing salesperson keys with the Online Sales member.
    COALESCE(h.SalesPersonID,-1) AS SalesPersonID,
    h.OnlineOrderFlag, d.OrderQty, d.UnitPrice, d.UnitPriceDiscount,
    d.OrderQty*d.UnitPrice AS GrossSales,
    d.OrderQty*d.UnitPrice*d.UnitPriceDiscount AS DiscountAmount,
    d.LineTotal AS NetSales
FROM Sales.SalesOrderDetail AS d
INNER JOIN Sales.SalesOrderHeader AS h ON d.SalesOrderID=h.SalesOrderID;
GO
-- Grain: one customer. LEFT JOIN preserves stores and individuals.
CREATE OR ALTER VIEW BI.DimCustomer AS
SELECT c.CustomerID,c.AccountNumber,c.PersonID,c.StoreID,c.TerritoryID,
    CASE WHEN c.StoreID IS NOT NULL THEN 'Store'
         WHEN c.PersonID IS NOT NULL THEN 'Individual' ELSE 'Unknown' END AS CustomerType,
    CASE WHEN c.StoreID IS NOT NULL THEN s.Name
         WHEN c.PersonID IS NOT NULL THEN CONCAT(p.FirstName,' ',p.LastName)
         ELSE 'Unknown' END AS CustomerName
FROM Sales.Customer AS c
LEFT JOIN Person.Person AS p ON c.PersonID=p.BusinessEntityID
LEFT JOIN Sales.Store AS s ON c.StoreID=s.BusinessEntityID;
GO
-- Calendar: 2022-2026, Monday-based weeks (not ISO), English labels.
CREATE OR ALTER VIEW BI.DimDate AS
WITH DateSeries AS (
    -- Generate one row for every calendar day, including both endpoints.
    SELECT DATEADD(DAY,value,CAST('20220101' AS DATE)) AS [Date]
    FROM GENERATE_SERIES(0,DATEDIFF(DAY,'20220101','20261231'))
), DateAttributes AS (
    SELECT [Date],YEAR([Date]) AS [Year],MONTH([Date]) AS MonthNumber,
        DATEPART(QUARTER,[Date]) AS QuarterNumber,DAY([Date]) AS [Day],
        DATEDIFF(DAY,'19000101',[Date]) % 7 + 1 AS DayOfWeekNumber
    FROM DateSeries
)
SELECT [Date],[Year],MonthNumber,
    FORMAT([Date],'MMMM','en-US') AS MonthName,
    FORMAT([Date],'MMM','en-US') AS MonthShort,
    QuarterNumber,CONCAT('Q',QuarterNumber) AS Quarter,
    CONVERT(CHAR(7),[Date],120) AS YearMonth,
    [Year]*100+MonthNumber AS YearMonthSort,
    (DATEDIFF(DAY,DATEFROMPARTS([Year],1,1),[Date])
      + DATEDIFF(DAY,'19000101',DATEFROMPARTS([Year],1,1)) % 7)/7+1 AS WeekNumber,
    [Day],DayOfWeekNumber,FORMAT([Date],'dddd','en-US') AS DayName,
    CAST(CASE WHEN DayOfWeekNumber>=6 THEN 1 ELSE 0 END AS BIT) AS IsWeekend
FROM DateAttributes;
GO
-- Grain: one product. Preserve unclassified products with LEFT JOIN.
CREATE OR ALTER VIEW BI.DimProduct AS
SELECT p.ProductID,p.Name AS ProductName,p.ProductNumber,
    COALESCE(c.Name,'Uncategorized') AS Category,
    COALESCE(s.Name,'Uncategorized') AS Subcategory,
    p.Color,p.Size,p.Weight,p.Class,p.Style,p.StandardCost,p.ListPrice,
    CAST(p.SellStartDate AS DATE) AS SellStartDate,
    CAST(p.SellEndDate AS DATE) AS SellEndDate,
    CAST(p.DiscontinuedDate AS DATE) AS DiscontinuedDate
FROM Production.Product AS p
LEFT JOIN Production.ProductSubcategory AS s ON p.ProductSubcategoryID=s.ProductSubcategoryID
LEFT JOIN Production.ProductCategory AS c ON s.ProductCategoryID=c.ProductCategoryID;
GO
-- 17 real salespeople plus the synthetic Online Sales member.
CREATE OR ALTER VIEW BI.DimSalesPerson AS
SELECT sp.BusinessEntityID AS SalesPersonID,CONCAT(p.FirstName,' ',p.LastName) AS SalesPersonName,
    e.JobTitle,CAST(e.HireDate AS DATE) AS HireDate,sp.TerritoryID,
    sp.SalesQuota,sp.Bonus,sp.CommissionPct
FROM Sales.SalesPerson AS sp
LEFT JOIN Person.Person AS p ON sp.BusinessEntityID=p.BusinessEntityID
LEFT JOIN HumanResources.Employee AS e ON sp.BusinessEntityID=e.BusinessEntityID
-- UNION ALL appends the synthetic member without deduplication.
UNION ALL
SELECT -1,'Online Sales','Not Applicable',NULL,NULL,NULL,NULL,NULL;
GO
-- Grain: one territory; country and commercial region attributes.
CREATE OR ALTER VIEW BI.DimTerritory AS
SELECT t.TerritoryID,t.Name AS TerritoryName,t.CountryRegionCode,
    c.Name AS CountryName,t.[Group] AS TerritoryGroup
FROM Sales.SalesTerritory AS t
LEFT JOIN Person.CountryRegion AS c ON t.CountryRegionCode=c.CountryRegionCode;
GO
-- Dynamic RLS mapping. Composite key allows multiple countries per user.
IF OBJECT_ID('BI.UserSecurity','U') IS NULL
BEGIN
    CREATE TABLE BI.UserSecurity (
        UserEmail NVARCHAR(255) NOT NULL,
        CountryRegionCode NVARCHAR(3) NOT NULL,
        CONSTRAINT PK_UserSecurity PRIMARY KEY CLUSTERED (UserEmail,CountryRegionCode)
    );
    -- Fictional examples only. Replace with authorized UPNs for real use.
    INSERT INTO BI.UserSecurity (UserEmail,CountryRegionCode) VALUES
        ('manager.usa@example.com','US'),
        ('manager.canada@example.com','CA'),
        ('manager.europe@example.com','FR'),
        ('manager.europe@example.com','DE');
END;
GO
-- Read-only validation: expected counts 121317,19820,1826,504,18,10.
SELECT 'FactSales' AS ObjectName,COUNT_BIG(*) AS ActualRows,121317 AS ExpectedRows FROM BI.FactSales
UNION ALL SELECT 'DimCustomer',COUNT_BIG(*),19820 FROM BI.DimCustomer
UNION ALL SELECT 'DimDate',COUNT_BIG(*),1826 FROM BI.DimDate
UNION ALL SELECT 'DimProduct',COUNT_BIG(*),504 FROM BI.DimProduct
UNION ALL SELECT 'DimSalesPerson',COUNT_BIG(*),18 FROM BI.DimSalesPerson
UNION ALL SELECT 'DimTerritory',COUNT_BIG(*),10 FROM BI.DimTerritory;
GO
