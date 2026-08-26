-- Master SCD Processing Script: Processes Staging data into DimEmployee and FactTimesheet

USE SCDAssignment;
GO

-- STEP 1: Handle SCD Type 1 Changes (Overwrite Email & Phone in place)
UPDATE emp
SET 
    emp.EmailAddress = stage.EmailAddress,
    emp.PhoneNumber = stage.PhoneNumber
FROM DimEmployee emp
INNER JOIN StagingEmployeeTimesheet stage 
    ON emp.EmployeeAlternateKey = stage.EmployeeID
WHERE emp.IsCurrent = 1 
  AND (emp.EmailAddress <> stage.EmailAddress OR emp.PhoneNumber <> stage.PhoneNumber);


-- STEP 2: Handle SCD Type 2 Changes (Department & JobTitle)
--  Part A: Expire the old historical records
-- Note: The Minimum WorkDate from staging for that specified employee minus 1 day was used.
UPDATE emp
SET 
    emp.EndDate = DATEADD(day, -1, stage_date.MinWorkDate),
    emp.IsCurrent = 0
FROM DimEmployee emp
INNER JOIN (
    SELECT EmployeeID, MIN(WorkDate) AS MinWorkDate
    FROM StagingEmployeeTimesheet
    GROUP BY EmployeeID
) stage_date ON emp.EmployeeAlternateKey = stage_date.EmployeeID
INNER JOIN StagingEmployeeTimesheet stage 
    ON emp.EmployeeAlternateKey = stage.EmployeeID AND emp.IsCurrent = 1
WHERE (emp.Department <> stage.Department OR emp.JobTitle <> stage.JobTitle);


-- STEP 3: Insert New Rows into DimEmployee, records for the SCD Type 2 changes.
-- This handles BOTH completely new employees AND the new active 

INSERT INTO DimEmployee (
    EmployeeAlternateKey, FirstName, LastName, DateOfHire, 
    EmailAddress, PhoneNumber, Department, JobTitle, 
    StartDate, EndDate, IsCurrent
)
SELECT DISTINCT
    stage.EmployeeID,
    stage.FirstName,
    stage.LastName,
    stage.DateOfHire, -- Type 0: Keeps original date from staging load
    stage.EmailAddress,
    stage.PhoneNumber,
    stage.Department,
    stage.JobTitle,
    -- If it's a Type 2 change, StartDate is Min(WorkDate). If a brand new employee, use DateOfHire.
    COALESCE(
        (SELECT MIN(WorkDate) FROM StagingEmployeeTimesheet WHERE EmployeeID = stage.EmployeeID), 
        stage.DateOfHire
    ) AS StartDate,
    '9999-12-31' AS EndDate,
    1 AS IsCurrent
FROM StagingEmployeeTimesheet stage
WHERE NOT EXISTS (
    -- Condition: Employee doesn't exist at all OR their current active profile has different details (SCD 2)
    SELECT 1 
    FROM DimEmployee emp 
    WHERE emp.EmployeeAlternateKey = stage.EmployeeID 
      AND emp.IsCurrent = 1
);

-- STEP 4: Populate the Fact Table (FactTimesheet), Maps transactions to the correct historical or current Surrogate Key

INSERT INTO FactTimesheet (EmployeeKey, WorkDate, ProjectCode, HoursWorked)
SELECT 
    emp.EmployeeKey, -- The correct historical surrogate key
    stage.WorkDate,
    stage.ProjectCode,
    stage.HoursWorked
FROM StagingEmployeeTimesheet stage
INNER JOIN DimEmployee emp 
    ON stage.EmployeeID = emp.EmployeeAlternateKey
    -- Maps the fact record to the version of the employee profile active on the day the work occurred
    AND stage.WorkDate >= emp.StartDate 
    AND stage.WorkDate <= emp.EndDate;


-- STEP 5: Clear Staging 

TRUNCATE TABLE StagingEmployeeTimesheet;

