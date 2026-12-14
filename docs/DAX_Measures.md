# DAX Measure Catalog

AdventureWorks2025 — Import semantic model. **34 measures** in 6 display folders. Formulas are extracted from the supplied `_Measures.tmdl` snapshot; no model changes are made.

## Overview

| Display folder | Measures |
| --- | ---: |
| 01 - Sales | 5 |
| 02 - Orders & Units | 4 |
| 03 - Customers & Products | 2 |
| 04 - Time Intelligence | 10 |
| 05 - Product Analytics | 11 |
| 06 - Date Analysis | 2 |

## Technical notes

- Base measures aggregate the sales fact table; distinct counts represent customers and products with sales.
- Time intelligence uses the calendar date context, not necessarily the last transaction date. MoM and YoY round ratios to four decimal places to align with two-decimal percentage display.
- Product rank and share preserve category/subcategory context while removing selected product identity filters. Global cumulative measures use the selected product population; category cumulative measures reapply the current category.
- The two cumulative-sales source descriptions mention alphabetical tie-breaking, but their formulas actually use ascending ProductID. This catalog documents the implemented behavior.
- ABC thresholds classify by cumulative share: A through 80%, B through 95%, C thereafter.
- Position-based Pareto measures use the disconnected ParetoPosition table; WINDOW selects a single position and TOPN calculates the cumulative share.
- USERELATIONSHIP activates alternate date relationships for ship and due date analysis; compatibility with RLS must be tested in the intended security context.
- The two position-based Pareto measures have no source description; descriptions below are inferred from their formulas.
- This catalog documents the Import snapshot; DirectQuery parity is not independently verified here.

## 01 - Sales

### Total Sales

Total net sales amount after discounts.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Total Sales = SUM ( FactSales[NetSales] )
```

### Gross Sales

Total sales amount before discounts.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Gross Sales = SUM ( FactSales[GrossSales] )
```

### Total Discount

Total monetary amount of discounts applied.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Total Discount = SUM ( FactSales[DiscountAmount] )
```

### Discount %

Discount percentage relative to gross sales.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Discount % = DIVIDE ( [Total Discount], [Gross Sales] )
```

### Average Selling Price

Average net selling price per unit.

**Format:** `$#,##0.00`

```dax
Average Selling Price = DIVIDE ([Total Sales],[Total Units])
```

## 02 - Orders & Units

### Total Units

Total quantity of units sold.

**Format:** `#,0`

```dax
Total Units = SUM ( FactSales[OrderQty] )
```

### Total Orders

Number of unique orders placed.

**Format:** `#,0`

```dax
Total Orders = DISTINCTCOUNT ( FactSales[SalesOrderID] )
```

### Average Order Value

Average net sales amount per order.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Average Order Value = DIVIDE ( [Total Sales], [Total Orders] )
```

### Units Per Order

Average units sold per order.

**Format:** `#,0.00`

```dax
Units Per Order = DIVIDE ( [Total Units], [Total Orders] )
```

## 03 - Customers & Products

### Total Customers

Number of unique customers who made purchases.

**Format:** `#,0`

```dax
Total Customers = DISTINCTCOUNT ( FactSales[CustomerID] )
```

### Products Sold

Number of distinct products with recorded sales.

**Format:** `#,0`

```dax
Products Sold = DISTINCTCOUNT ( FactSales[ProductID] )
```

## 04 - Time Intelligence

### Sales MTD

Net sales accumulated from the start of the month to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales MTD = TOTALMTD([Total Sales],DimDate[Date])
```

### Sales QTD

Net sales accumulated from the start of the quarter to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales QTD = TOTALQTD([Total Sales],DimDate[Date])
```

### Sales YTD

Net sales accumulated from the start of the calendar year to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales YTD = TOTALYTD([Total Sales],DimDate[Date])
```

### Sales Previous Year

Net sales for the equivalent period of the previous year.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales Previous Year =
VAR _PreviousYearSales =
    CALCULATE (
        [Total Sales],
        SAMEPERIODLASTYEAR ( DimDate[Date] )
    )
RETURN
    _PreviousYearSales
```

### Sales MoM %

Percentage change in net sales versus the equivalent period of the previous month. Blank if the current or previous period is missing.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Sales MoM % =
VAR _CurrentSales = [Total Sales]
VAR _PreviousMonthSales = [Sales Previous Month]
VAR _Variation =
    DIVIDE (
        _CurrentSales - _PreviousMonthSales,
        _PreviousMonthSales
    )
RETURN
    IF (
        NOT ISBLANK ( _CurrentSales )
            && NOT ISBLANK ( _PreviousMonthSales ),
        ROUND ( _Variation, 4 )
    )
```

### Sales YoY %

Percentage change in net sales versus the equivalent period of the previous year. Blank if the current or previous-year period is missing.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Sales YoY % =
VAR _CurrentSales = [Total Sales]
VAR _PreviousYearSales = [Sales Previous Year]
VAR _Variation =
    DIVIDE (
        _CurrentSales - _PreviousYearSales,
        _PreviousYearSales
    )
RETURN
    IF (
        NOT ISBLANK ( _CurrentSales )
            && NOT ISBLANK ( _PreviousYearSales ),
        ROUND ( _Variation, 4 )
    )
```

### Sales Rolling 12M

Net sales accumulated over the last 12 months up to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales Rolling 12M =
VAR _LastDate = MAX ( DimDate[Date] )
VAR _Rolling12MSales =
    CALCULATE (
        [Total Sales],
        DATESINPERIOD ( DimDate[Date], _LastDate, -12, MONTH )
    )
RETURN
    _Rolling12MSales
```

### Sales Rolling 6M

Net sales accumulated over the last 6 months up to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales Rolling 6M =
VAR _LastDate = MAX ( DimDate[Date] )
VAR _Rolling6MSales =
    CALCULATE (
        [Total Sales],
        DATESINPERIOD ( DimDate[Date], _LastDate, -6, MONTH )
    )
RETURN
    _Rolling6MSales
```

### Sales Rolling 3M

Net sales accumulated over the last 3 months up to the last date in the filter context.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales Rolling 3M =
VAR _LastDate = MAX ( DimDate[Date] )
VAR _Rolling3MSales =
    CALCULATE (
        [Total Sales],
        DATESINPERIOD ( DimDate[Date], _LastDate, -3, MONTH )
    )
RETURN
    _Rolling3MSales
```

### Sales Previous Month

Net sales for the equivalent period of the previous month (date context shifted back one month).

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Sales Previous Month =
VAR _PreviousMonthSales =
    CALCULATE (
        [Total Sales],
        DATEADD ( DimDate[Date], -1, MONTH )
    )
RETURN
    _PreviousMonthSales
```

## 05 - Product Analytics

### Product Sales Rank

Product position by net sales (1 = highest sales) among the selected products in the current context (respects the row category and slicers). Dense ranking: ties share the same position. Works with ProductName, ProductNumber or ProductID. Blank in subtotals, totals and products without sales.

**Format:** `#,0`

```dax
Product Sales Rank =
VAR _IsProductLevel =
    ISINSCOPE ( DimProduct[ProductName] )
        || ISINSCOPE ( DimProduct[ProductNumber] )
        || ISINSCOPE ( DimProduct[ProductID] )
VAR _CurrentProductID = SELECTEDVALUE ( DimProduct[ProductID] )
RETURN
    IF (
        _IsProductLevel,
        VAR _ProductSales =
            CALCULATETABLE (
                ADDCOLUMNS (
                    VALUES ( DimProduct[ProductID] ),
                    "@Sales", [Total Sales]
                ),
                ALLSELECTED ( DimProduct[ProductID], DimProduct[ProductName], DimProduct[ProductNumber] )
            )
        VAR _CurrentSales =
            MAXX (
                FILTER ( _ProductSales, DimProduct[ProductID] = _CurrentProductID ),
                [@Sales]
            )
        RETURN
            IF (
                NOT ISBLANK ( _CurrentSales ),
                RANKX ( _ProductSales, [@Sales], _CurrentSales, DESC, DENSE )
            )
    )
```

### Product Sales Share %

Share of the product's net sales over the total of the selected products in the current context (respects the row category and slicers). Works with ProductName, ProductNumber or ProductID. Blank in subtotals and totals.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Product Sales Share % =
VAR _IsProductLevel =
    ISINSCOPE ( DimProduct[ProductName] )
        || ISINSCOPE ( DimProduct[ProductNumber] )
        || ISINSCOPE ( DimProduct[ProductID] )
VAR _CurrentSales = [Total Sales]
VAR _SelectedProductsSales =
    CALCULATE (
        [Total Sales],
        ALLSELECTED ( DimProduct[ProductID], DimProduct[ProductName], DimProduct[ProductNumber] )
    )
RETURN
    IF ( _IsProductLevel, DIVIDE ( _CurrentSales, _SelectedProductsSales ) )
```

### Category Sales Share %

Share of net sales in the current context (category, subcategory or product) over the total of all products, ignoring any product filter.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Category Sales Share % =
DIVIDE(
    [Total Sales],
    CALCULATE(
        [Total Sales],
        REMOVEFILTERS(DimProduct)
    )
)
```

### Product Cumulative Sales

Global Pareto: cumulative net sales of the selected products sorted from highest to lowest sales (ascending ProductID tie-break) up to the current product, regardless of category. Works with ProductName, ProductNumber or ProductID. Blank in subtotals, totals and products without sales.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Product Cumulative Sales =
VAR _IsProductLevel =
    ISINSCOPE ( DimProduct[ProductName] )
        || ISINSCOPE ( DimProduct[ProductNumber] )
        || ISINSCOPE ( DimProduct[ProductID] )
VAR _CurrentProduct =
    SELECTEDVALUE ( DimProduct[ProductID] )
VAR _ProductSales =
    CALCULATETABLE (
        FILTER (
            ADDCOLUMNS (
                VALUES ( DimProduct[ProductID] ),
                "@Sales", [Total Sales]
            ),
            NOT ISBLANK ( [@Sales] )
        ),
        ALLSELECTED ( DimProduct )
    )
RETURN
    IF (
        _IsProductLevel
            && NOT ISBLANK ( _CurrentProduct )
            && CONTAINS (
                _ProductSales,
                DimProduct[ProductID], _CurrentProduct
            ),
        VAR _CurrentSales = [Total Sales]
        RETURN
            SUMX (
                FILTER (
                    _ProductSales,
                    [@Sales] > _CurrentSales
                        || (
                            [@Sales] = _CurrentSales
                                && DimProduct[ProductID] <= _CurrentProduct
                        )
                ),
                [@Sales]
            )
    )
```

### Product Cumulative Sales %

Global Pareto: cumulative percentage of net sales of the current product over the total of the selected products, regardless of category. Blank in subtotals, totals and products without sales.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Product Cumulative Sales % =
VAR _CumulativeSales = [Product Cumulative Sales]
VAR _SelectedProductsSales =
    CALCULATE ( [Total Sales], ALLSELECTED ( DimProduct ) )
RETURN
    DIVIDE ( _CumulativeSales, _SelectedProductsSales )
```

### Product ABC Classification

Global ABC classification based on the cumulative sales percentage over all selected products: A up to 80%, B above 80% and up to 95%, C above 95%. Blank in subtotals, totals and products without sales.

**Format:** Text (no explicit format string).

```dax
Product ABC Classification =
VAR _CumulativePct = [Product Cumulative Sales %]
RETURN
    SWITCH (
        TRUE (),
        ISBLANK ( _CumulativePct ), BLANK (),
        _CumulativePct <= 0.80, "A",
        _CumulativePct <= 0.95, "B",
        "C"
    )
```

### Product Cumulative Sales by Category

Pareto by category: cumulative net sales of the selected products in the same category as the current product, sorted from highest to lowest sales (ascending ProductID tie-break). Respects slicers. Blank in subtotals, totals and products without sales.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Product Cumulative Sales by Category =
VAR _IsProductLevel =
    ISINSCOPE ( DimProduct[ProductName] )
        || ISINSCOPE ( DimProduct[ProductNumber] )
        || ISINSCOPE ( DimProduct[ProductID] )
VAR _CurrentProduct =
    SELECTEDVALUE ( DimProduct[ProductID] )
VAR _CurrentCategory =
    VALUES ( DimProduct[Category] )
VAR _CategoryProductSales =
    CALCULATETABLE (
        FILTER (
            ADDCOLUMNS (
                VALUES ( DimProduct[ProductID] ),
                "@Sales", [Total Sales]
            ),
            NOT ISBLANK ( [@Sales] )
        ),
        ALLSELECTED ( DimProduct ),
        _CurrentCategory
    )
RETURN
    IF (
        _IsProductLevel
            && NOT ISBLANK ( _CurrentProduct )
            && CONTAINS (
                _CategoryProductSales,
                DimProduct[ProductID], _CurrentProduct
            ),
        VAR _CurrentSales = [Total Sales]
        RETURN
            SUMX (
                FILTER (
                    _CategoryProductSales,
                    [@Sales] > _CurrentSales
                        || (
                            [@Sales] = _CurrentSales
                                && DimProduct[ProductID] <= _CurrentProduct
                        )
                ),
                [@Sales]
            )
    )
```

### Product Cumulative Sales by Category %

Pareto by category: cumulative percentage of net sales of the current product over the total of the selected products in its same category. Blank in subtotals, totals and products without sales.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Product Cumulative Sales by Category % =
VAR _CumulativeSales = [Product Cumulative Sales by Category]
VAR _CategorySelectedSales =
    CALCULATE (
        [Total Sales],
        ALLSELECTED ( DimProduct ),
        VALUES ( DimProduct[Category] )
    )
RETURN
    DIVIDE ( _CumulativeSales, _CategorySelectedSales )
```

### Product ABC Classification by Category

ABC classification within the product's category based on its cumulative sales percentage: A up to 80%, B above 80% and up to 95%, C above 95%. Blank in subtotals, totals and products without sales.

**Format:** Text (no explicit format string).

```dax
Product ABC Classification by Category =
VAR _CumulativePct = [Product Cumulative Sales by Category %]
RETURN
    SWITCH (
        TRUE (),
        ISBLANK ( _CumulativePct ), BLANK (),
        _CumulativePct <= 0.80, "A",
        _CumulativePct <= 0.95, "B",
        "C"
    )
```

### Pareto Product Sales

Net sales at the selected absolute product position, ordered by sales descending and ProductID ascending.

**Format:** `\$#,0.00;(\$#,0.00);\$#,0.00`

```dax
Pareto Product Sales =
VAR _Position =
    SELECTEDVALUE ( ParetoPosition[Position] )
VAR _Products =
    FILTER (
        ADDCOLUMNS (
            ALLSELECTED ( DimProduct[ProductID] ),
            "@Sales", [Total Sales]
        ),
        NOT ISBLANK ( [@Sales] )
    )
RETURN
    IF (
        _Position <= COUNTROWS ( _Products )
            && NOT ISBLANK ( _Position ),
        SUMX (
            WINDOW (
                _Position, ABS,
                _Position, ABS,
                _Products,
                ORDERBY (
                    [@Sales], DESC,
                    DimProduct[ProductID], ASC
                )
            ),
            [@Sales]
        )
    )
```

### Pareto Cumulative Sales %

Cumulative net sales share through the selected product position, using TOPN and a deterministic ProductID tie-break.

**Format:** `0.00%;-0.00%;0.00%`

```dax
Pareto Cumulative Sales % =
VAR _Position =
    SELECTEDVALUE ( ParetoPosition[Position] )
VAR _Products =
    FILTER (
        ADDCOLUMNS (
            ALLSELECTED ( DimProduct[ProductID] ),
            "@Sales", [Total Sales]
        ),
        NOT ISBLANK ( [@Sales] )
    )
VAR _CumulativeSales =
    SUMX (
        TOPN (
            _Position,
            _Products,
            [@Sales], DESC,
            DimProduct[ProductID], ASC
        ),
        [@Sales]
    )
RETURN
    IF (
        _Position <= COUNTROWS ( _Products )
            && NOT ISBLANK ( _Position ),
        DIVIDE (
            _CumulativeSales,
            SUMX ( _Products, [@Sales] )
        )
    )
```

## 06 - Date Analysis

### Sales by Ship Date

Net sales calculated by ship date.

**Format:** `$#,##0.00`

```dax
Sales by Ship Date =
CALCULATE(
    [Total Sales],
    USERELATIONSHIP(
        FactSales[ShipDate],
        DimDate[Date]
    ))
```

### Sales by Due Date

Net sales calculated by order due date.

**Format:** `$#,##0.00`

```dax
Sales by Due Date =
CALCULATE(
    [Total Sales],
    USERELATIONSHIP(
        FactSales[DueDate],
        DimDate[Date]
    )
)
```
