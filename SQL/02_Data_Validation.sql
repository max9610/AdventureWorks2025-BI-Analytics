/* AdventureWorks2025 | Read-only data quality checks.
   Expected counts refer to the original project snapshot. */
USE AdventureWorks2025;
GO
-- 1. Grain: duplicate or NULL keys should return zero.
SELECT 'FactSales' AS ObjectName, COUNT_BIG(*)-COUNT_BIG(DISTINCT SalesOrderDetailID) AS InvalidKeys FROM BI.FactSales
UNION ALL SELECT 'DimCustomer',COUNT_BIG(*)-COUNT_BIG(DISTINCT CustomerID) FROM BI.DimCustomer
UNION ALL SELECT 'DimProduct',COUNT_BIG(*)-COUNT_BIG(DISTINCT ProductID) FROM BI.DimProduct
UNION ALL SELECT 'DimDate',COUNT_BIG(*)-COUNT_BIG(DISTINCT [Date]) FROM BI.DimDate
UNION ALL SELECT 'DimTerritory',COUNT_BIG(*)-COUNT_BIG(DISTINCT TerritoryID) FROM BI.DimTerritory
UNION ALL SELECT 'DimSalesPerson',COUNT_BIG(*)-COUNT_BIG(DISTINCT SalesPersonID) FROM BI.DimSalesPerson;
GO
-- 2. Referential integrity: LEFT JOIN exposes unmatched fact keys.
-- All counts should be zero. ShipDate may legitimately be NULL.
SELECT COUNT_BIG(CASE WHEN c.CustomerID IS NULL THEN 1 END) AS OrphanCustomers,
 COUNT_BIG(CASE WHEN p.ProductID IS NULL THEN 1 END) AS OrphanProducts,
 COUNT_BIG(CASE WHEN t.TerritoryID IS NULL THEN 1 END) AS OrphanTerritories,
 COUNT_BIG(CASE WHEN s.SalesPersonID IS NULL THEN 1 END) AS OrphanSalesPersons,
 COUNT_BIG(CASE WHEN od.[Date] IS NULL THEN 1 END) AS OrphanOrderDates,
 COUNT_BIG(CASE WHEN f.DueDate IS NOT NULL AND dd.[Date] IS NULL THEN 1 END) AS OrphanDueDates,
 COUNT_BIG(CASE WHEN f.ShipDate IS NOT NULL AND sd.[Date] IS NULL THEN 1 END) AS OrphanShipDates
FROM BI.FactSales f
LEFT JOIN BI.DimCustomer c ON f.CustomerID=c.CustomerID
LEFT JOIN BI.DimProduct p ON f.ProductID=p.ProductID
LEFT JOIN BI.DimTerritory t ON f.TerritoryID=t.TerritoryID
LEFT JOIN BI.DimSalesPerson s ON f.SalesPersonID=s.SalesPersonID
LEFT JOIN BI.DimDate od ON f.OrderDate=od.[Date]
LEFT JOIN BI.DimDate dd ON f.DueDate=dd.[Date]
LEFT JOIN BI.DimDate sd ON f.ShipDate=sd.[Date];
GO
-- 3. Reconcile core Power BI KPIs. DISTINCTCOUNT corresponds to COUNT(DISTINCT).
SELECT SUM(NetSales) AS TotalSales, SUM(GrossSales) AS GrossSales,
 SUM(DiscountAmount) AS TotalDiscount,
 CAST(SUM(DiscountAmount) AS decimal(28,8))/NULLIF(SUM(GrossSales),0) AS DiscountRatio,
 SUM(OrderQty) AS TotalUnits, COUNT(DISTINCT SalesOrderID) AS TotalOrders,
 SUM(NetSales)/NULLIF(COUNT(DISTINCT SalesOrderID),0) AS AverageOrderValue,
 SUM(OrderQty)*1.0/NULLIF(COUNT(DISTINCT SalesOrderID),0) AS UnitsPerOrder,
 COUNT(DISTINCT CustomerID) AS TotalCustomers,COUNT(DISTINCT ProductID) AS ProductsSold,
 SUM(NetSales)/NULLIF(SUM(OrderQty),0) AS AverageSellingPrice
FROM BI.FactSales;
GO
-- 4. Channel distribution: aggregate before calculating share with a window function.
WITH ChannelSales AS (
 SELECT CASE WHEN OnlineOrderFlag=1 THEN 'Online' ELSE 'Offline' END AS Channel,
 COUNT_BIG(*) AS SalesLines,COUNT(DISTINCT SalesOrderID) AS TotalOrders,SUM(NetSales) AS TotalSales
 FROM BI.FactSales GROUP BY OnlineOrderFlag
)
SELECT *, CAST(100.0*TotalSales/NULLIF(SUM(TotalSales) OVER(),0) AS decimal(10,2)) AS SalesSharePct
FROM ChannelSales ORDER BY TotalSales DESC;
GO
-- 5. RLS mapping checks without exposing actual user identities.
SELECT COUNT(*) AS SecurityMappings,COUNT(DISTINCT u.UserEmail) AS MappedUsers,
 COUNT(CASE WHEN LTRIM(RTRIM(UserEmail))='' THEN 1 END) AS EmptyUsers,
 COUNT(CASE WHEN t.CountryRegionCode IS NULL THEN 1 END) AS InvalidCountries
FROM BI.UserSecurity u
LEFT JOIN (SELECT DISTINCT CountryRegionCode FROM BI.DimTerritory) t ON u.CountryRegionCode=t.CountryRegionCode;
GO
-- 6. Expected authorized sales by country; compare with View As / Service tests.
-- SQL totals alone do not prove that Power BI RLS is enforced.
SELECT t.CountryRegionCode,t.CountryName,SUM(f.NetSales) AS TotalSales,
 COUNT(DISTINCT f.SalesOrderID) AS TotalOrders
FROM BI.FactSales f INNER JOIN BI.DimTerritory t ON f.TerritoryID=t.TerritoryID
GROUP BY t.CountryRegionCode,t.CountryName ORDER BY t.CountryRegionCode;
GO
