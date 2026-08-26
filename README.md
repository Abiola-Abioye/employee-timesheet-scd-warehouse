# Employee Timesheet Data Warehouse — SCD Type 1 & 2

A SQL Server data warehousing project (Data 445) that models how employee records change over time while keeping timesheet reporting historically accurate.

## Overview

Employee attributes like department, job title, email, and phone number change over time. A naive design that just overwrites employee records loses the ability to answer questions like *"which department was this person in when they logged these hours?"*. This project solves that with a proper **Slowly Changing Dimension (SCD)** design.

## Schema

- **`DimEmployee`** — dimension table holding employee attributes, with `StartDate`, `EndDate`, and `IsCurrent` columns to track historical versions of each employee record
- **`FactTimesheet`** — fact table of hours worked per employee per day, linked to the correct historical version of the employee via `EmployeeKey`
- **`StagingEmployeeTimesheet`** — staging table that new/updated employee and timesheet data lands in before being processed into the warehouse

## SCD Logic

- **Type 1 (overwrite in place):** Email and phone number changes overwrite the existing current record — no history needed for these.
- **Type 2 (versioned history):** Department and job title changes expire the old record (`IsCurrent = 0`, `EndDate` set) and insert a new row with a fresh `StartDate` and `IsCurrent = 1`. This preserves a full history of role and department changes.
- **Fact mapping:** Timesheet entries are joined to `DimEmployee` on the employee's business key *and* the work date falling between that record's `StartDate` and `EndDate` — ensuring hours are always attributed to the correct historical profile, not just whoever the employee is today.

## Files

| File | Purpose |
|---|---|
| `SQLQuery0 - database creations.sql` | Creates the `SCDAssignment` database |
| `SQLQuery1 - Table creations.sql` | Creates `DimEmployee`, `FactTimesheet`, and `StagingEmployeeTimesheet` |
| `SQLQuery2 - Initial Data loading.sql` | Seeds the warehouse with sample employees and timesheet entries |
| `SQLQuery4 - Staging.sql` | Master processing script — applies SCD Type 1/2 logic, populates the fact table, and clears staging |

## Example Insight

Using this model, it's possible to accurately answer questions such as:

- What percentage of an employee's hours were worked before vs. after a department transfer (e.g. 28.57% Operations / 71.43% Sales for one employee)
- Total hours worked broken down by job title, correctly attributed even across role changes
- Headcount growth by hire year across the organization

## Tech

SQL Server (T-SQL) — dimensional modeling, staging/ETL patterns, SCD Type 1 & Type 2 implementation.
