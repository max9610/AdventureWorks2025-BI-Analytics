/* AdventureWorks2025 | Advanced SQL practice
   Read-only exercises. Run individual sections in SSMS.
   Expected results refer to our AdventureWorks2025 sample snapshot.
   Some exercises reconstruct earlier practice rather than reproduce exact original text.
*/
USE AdventureWorks2025;
GO
-- 01. Order grain: one row per order. SubTotal excludes tax and freight.
SELECT COUNT(*) AS Orders, COUNT(DISTINCT CustomerID) AS Customers,
 MIN(OrderDate) AS FirstOrder, MAX(OrderDate) AS LastOrder, SUM(SubTotal) AS Sales
FROM Sales.SalesOrderHeader;
-- Expected: 31465 orders, 19119 customers, approximately 109.85M sales.

-- 02. Detail grain: one row per order line.
SELECT COUNT(*) AS Lines, COUNT(DISTINCT SalesOrderID) AS Orders,
 COUNT(DISTINCT ProductID) AS Products, SUM(OrderQty) AS Units, SUM(LineTotal) AS Sales
FROM Sales.SalesOrderDetail;
-- Expected: 121317 lines, 266 products, 274914 units.

-- 03. INNER JOIN: enrich sales lines without changing their grain.
SELECT TOP (100) h.SalesOrderID,h.OrderDate,h.CustomerID,p.Name AS ProductName,
 d.OrderQty,d.LineTotal
FROM Sales.SalesOrderHeader h
JOIN Sales.SalesOrderDetail d ON h.SalesOrderID=d.SalesOrderID
JOIN Production.Product p ON d.ProductID=p.ProductID
ORDER BY h.SalesOrderID,d.SalesOrderDetailID;

-- 04. GROUP BY and HAVING: aggregate by product and filter aggregates.
SELECT p.ProductID,p.Name,SUM(d.LineTotal) AS TotalSales
FROM Production.Product p JOIN Sales.SalesOrderDetail d ON p.ProductID=d.ProductID
GROUP BY p.ProductID,p.Name HAVING SUM(d.LineTotal)>100000
ORDER BY TotalSales DESC;

-- 05. Scalar subquery: compare each product's price with the overall average.
SELECT ProductID,Name,ListPrice FROM Production.Product
WHERE ListPrice>(SELECT AVG(ListPrice) FROM Production.Product)
ORDER BY ListPrice DESC,ProductID;

-- 06. LEFT JOIN: preserve products without matching sales.
-- COUNT(column) ignores NULL; COALESCE converts missing sums to zero.
SELECT p.ProductID,p.Name AS ProductName,COUNT(d.SalesOrderDetailID) AS TotalSalesLines,
 COALESCE(SUM(d.OrderQty),0) AS TotalUnits,COALESCE(SUM(d.LineTotal),0) AS TotalSales
FROM Production.Product p LEFT JOIN Sales.SalesOrderDetail d ON p.ProductID=d.ProductID
GROUP BY p.ProductID,p.Name HAVING COUNT(d.SalesOrderDetailID)=0 ORDER BY p.ProductID;
-- Expected: 238 unsold products out of 504.

-- 07. CTE: aggregate first, then calculate global ranking and sales share.
-- OVER() uses all aggregated rows without collapsing them.
WITH ProductSales AS (
 SELECT ProductID,SUM(NetSales) AS TotalSales FROM BI.FactSales GROUP BY ProductID
)
SELECT ProductID,TotalSales,RANK() OVER(ORDER BY TotalSales DESC) AS SalesRank,
 CAST(100.0*TotalSales/NULLIF(SUM(TotalSales) OVER(),0) AS DECIMAL(12,4)) AS SalesSharePct
FROM ProductSales ORDER BY SalesRank,ProductID;
-- Expected: 266 rows; shares sum to approximately 100% after rounding.

-- 08. PARTITION BY: restart rank and denominator within each category.
WITH ProductSales AS (
 SELECT p.Category,p.ProductID,p.ProductName,SUM(f.NetSales) AS TotalSales
 FROM BI.FactSales f JOIN BI.DimProduct p ON f.ProductID=p.ProductID
 GROUP BY p.Category,p.ProductID,p.ProductName
)
SELECT *,RANK() OVER(PARTITION BY Category ORDER BY TotalSales DESC) AS CategoryRank,
 SUM(TotalSales) OVER(PARTITION BY Category) AS CategorySales,
 CAST(100.0*TotalSales/NULLIF(SUM(TotalSales) OVER(PARTITION BY Category),0) AS DECIMAL(12,6)) AS CategorySharePct
FROM ProductSales ORDER BY Category,CategoryRank,ProductID;
-- Expected: Accessories leader Hitch Rack - 4-Bike, approximately 18.638566%.

-- 09. LAG: access previous observed month; NULLIF prevents division by zero.
-- First month has no prior observation; first and last months are partial.
WITH MonthlySales AS (
 SELECT YEAR(OrderDate) AS SalesYear,MONTH(OrderDate) AS SalesMonth,SUM(SubTotal) AS TotalSales
 FROM Sales.SalesOrderHeader GROUP BY YEAR(OrderDate),MONTH(OrderDate)
), MonthlyComparison AS (
 SELECT *,LAG(TotalSales) OVER(ORDER BY SalesYear,SalesMonth) AS PreviousMonthSales FROM MonthlySales
)
SELECT *,TotalSales-PreviousMonthSales AS SalesVariation,
 ROUND((TotalSales-PreviousMonthSales)*100.0/NULLIF(PreviousMonthSales,0),2) AS MoMPercentage
FROM MonthlyComparison ORDER BY SalesYear,SalesMonth;
-- Expected: 38 consecutive months; first comparison NULL.

-- 10. Pareto: explicit ROWS frame and ProductID tie-breaker ensure deterministic accumulation.
WITH ProductSales AS (
 SELECT p.ProductID,p.Name AS ProductName,SUM(d.LineTotal) AS TotalSales
 FROM Sales.SalesOrderDetail d JOIN Production.Product p ON d.ProductID=p.ProductID
 GROUP BY p.ProductID,p.Name
), CumulativeSales AS (
 SELECT *,SUM(TotalSales) OVER() AS GlobalSales,
 SUM(TotalSales) OVER(ORDER BY TotalSales DESC,ProductID ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS RunningTotal
 FROM ProductSales
)
SELECT *,CAST(RunningTotal*100.0/NULLIF(GlobalSales,0) AS DECIMAL(10,2)) AS CumulativePercentage
FROM CumulativeSales ORDER BY TotalSales DESC,ProductID;
-- Expected: 266 rows; final cumulative percentage 100.00.

-- 11. KPI reconciliation: DISTINCTCOUNT equivalent and weighted ratios.
SELECT SUM(NetSales) AS TotalSales,SUM(GrossSales) AS GrossSales,SUM(DiscountAmount) AS TotalDiscount,
 CAST(SUM(DiscountAmount) AS DECIMAL(28,8))/NULLIF(SUM(GrossSales),0) AS DiscountRatio,
 SUM(OrderQty) AS TotalUnits,COUNT(DISTINCT SalesOrderID) AS TotalOrders,
 SUM(NetSales)/NULLIF(COUNT(DISTINCT SalesOrderID),0) AS AverageOrderValue,
 SUM(OrderQty)*1.0/NULLIF(COUNT(DISTINCT SalesOrderID),0) AS UnitsPerOrder,
 COUNT(DISTINCT CustomerID) AS TotalCustomers,COUNT(DISTINCT ProductID) AS ProductsSold
FROM BI.FactSales;
-- Expected: 109846381.399888 sales; AOV 3491.07; 8.737 units/order.

-- 12. RLS validation: customer dimension counts by assigned territory.
SELECT t.CountryName,COUNT(*) AS TotalCustomers FROM BI.DimCustomer c
LEFT JOIN BI.DimTerritory t ON c.TerritoryID=t.TerritoryID GROUP BY t.CountryName ORDER BY t.CountryName;
SELECT COUNT(*) AS AuthorizedCustomers FROM BI.DimCustomer c
JOIN BI.DimTerritory t ON c.TerritoryID=t.TerritoryID WHERE t.CountryRegionCode IN ('FR','DE');
-- Expected: 3736 customers for France and Germany combined.

-- 13. RLS diagnostic: salespeople whose assigned territory differs from authorized sales.
SELECT sp.SalesPersonName,sp.TerritoryID AS AssignedTerritory,t.CountryName AS SalesCountry,
 COUNT(DISTINCT f.SalesOrderID) AS TotalOrders,SUM(f.NetSales) AS TotalSales
FROM BI.FactSales f JOIN BI.DimSalesPerson sp ON f.SalesPersonID=sp.SalesPersonID
JOIN BI.DimTerritory t ON f.TerritoryID=t.TerritoryID
WHERE YEAR(f.OrderDate)=2024 AND t.CountryRegionCode IN ('FR','DE') AND sp.SalesPersonID<>-1
AND (sp.TerritoryID IS NULL OR sp.TerritoryID NOT IN
 (SELECT TerritoryID FROM BI.DimTerritory WHERE CountryRegionCode IN ('FR','DE')))
GROUP BY sp.SalesPersonName,sp.TerritoryID,t.CountryName;
-- Expected: Amy Alberts, 16 orders, approximately 197273.27 sales.
-- These SQL diagnostics do not enforce Power BI RLS or replace role testing.

-- 14. Performance exercise: inspect IO, CPU and elapsed time; enable actual plan in SSMS.
SET STATISTICS IO ON;
SET STATISTICS TIME ON;
SELECT d.[Year],p.Category,t.CountryName,SUM(f.NetSales) AS TotalSales,
 COUNT(DISTINCT f.SalesOrderID) AS TotalOrders,SUM(f.OrderQty) AS TotalUnits
FROM BI.FactSales f LEFT JOIN BI.DimDate d ON f.OrderDate=d.[Date]
LEFT JOIN BI.DimProduct p ON f.ProductID=p.ProductID
LEFT JOIN BI.DimTerritory t ON f.TerritoryID=t.TerritoryID
GROUP BY d.[Year],p.Category,t.CountryName;
SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
-- Inspect scans, joins, aggregates and spools; timings depend on cache and hardware.
