# AdventureWorks2025 | Business Intelligence Analytics

## Project Overview

End-to-end Business Intelligence portfolio project designed to simulate an enterprise BI solution, covering data preparation, semantic modeling, advanced analytics, security, performance optimization, deployment and version control.

## Technology Stack

- SQL Server 2025 and T-SQL
- Power BI Desktop and Power BI Service
- Power Query and M Language
- Advanced DAX
- DAX Studio
- Tabular Editor
- PBIP, TMDL and PBIR
- Visual Studio Code
- Claude Code and Power BI Modeling MCP
- Git and GitHub

## Solution Architecture

SQL Server -> BI Schema -> Power Query -> Semantic Model -> Power BI Reports -> Power BI Service

The repository contains two independent implementations:

- Import model
- DirectQuery composite model with Dual dimensions

## Data Model

Star schema designed at sales order line granularity.

| Object | Records |
|---|---:|
| FactSales | 121,317 |
| DimCustomer | 19,820 |
| DimProduct | 504 |
| DimDate | 1,826 |
| DimTerritory | 10 |
| DimSalesPerson | 18 |

Additional tables support channel analysis, dynamic security, measures and Pareto analysis.

## Advanced Analytics

- Sales, orders, customers and product KPIs
- Year-over-Year and Month-over-Month analysis
- Dynamic product ranking
- Sales contribution percentages
- Pareto analysis and ABC classification
- Alternative date analysis using inactive relationships
- Dynamic filter context management

## Report Pages

1. Executive Overview
2. Sales Performance
3. Product Analytics
4. Customer Analytics
5. Territory Performance

## Security

Dynamic Row-Level Security implemented using USERPRINCIPALNAME and a SQL-based user-to-country mapping table.

Security scenarios tested:

- United States manager
- Canada manager
- European manager with multiple authorized countries
- Unauthorized guest with no data access

## Performance Optimization

Performance analysis conducted using DAX Studio, VertiPaq Analyzer, SQL Server execution plans and Server Timings.

| Storage configuration | Average execution time |
|---|---:|
| Import | 54 ms |
| Optimized DirectQuery | 693 ms |

The initial DirectQuery execution took 3,353 ms.

Moving the calendar dimension to SQL Server and implementing Dual storage reduced observed execution time by approximately 79%.

Results are indicative and depend on query complexity, hardware and caching conditions. The optimized configurations were tested three times each.

## Data Quality

SQL validation scripts verify:

- Expected record counts
- Primary key uniqueness
- Referential integrity
- Business KPI reconciliation
- Sales channel distribution
- Security mapping integrity

All tested dimension keys and fact relationships passed validation.

## Power BI Service

- On-premises data gateway
- Scheduled semantic model refresh
- Dynamic RLS validation with individual accounts
- Power BI Apps and audience management
- Development, Test and Production environments
- Deployment Pipelines
- XMLA endpoint connectivity
- Remote semantic model management

## Version Control

Git and GitHub workflows include:

- Feature branches
- Commits and remote synchronization
- Pull requests
- Merge conflict resolution
- Patch-based synchronization between models
- Git subtree integration
- TMDL and PBIR source control

## Repository Structure

    AdventureWorks2025-BI-Analytics/
    |-- Import model files (PBIP, Report, SemanticModel)
    |-- DirectQuery/
    |-- SQL/
    |-- README.md

## Getting Started

1. Restore the AdventureWorks2025 database in SQL Server.
2. Ensure database compatibility level 160 or higher.
3. Execute SQL/01_Create_BI_Schema.sql.
4. Open the desired PBIP project in Power BI Desktop.
5. Configure the server and database parameters.
6. Configure data source credentials and refresh the model.
7. Replace fictional security mappings with authorized user identities.
8. Configure Power BI Service infrastructure if deployment is required.

## Project Purpose

Demonstrate practical Business Intelligence development skills across the complete analytics lifecycle, from SQL data preparation to enterprise reporting, security, performance optimization and deployment.

## Dataset

Microsoft AdventureWorks sample database. No proprietary business data is included.

## Dashboard Screenshots

### Executive Overview
![Executive Overview](docs/screenshots/01_Executive_Overview.png)

### Sales Performance
![Sales Performance](docs/screenshots/02_Sales_Performance.png)

### Product Analytics
![Product Analytics](docs/screenshots/03_Product_Analytics.png)

### Customer Analytics
![Customer Analytics](docs/screenshots/04_Customer_Analytics.png)

### Territory Performance
![Territory Performance](docs/screenshots/05_Territory_Performance.png)
