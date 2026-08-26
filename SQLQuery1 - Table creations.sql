-- Database to use
USE SCDAssignment;
GO

-- 1. Create Tables Script
-- Description: Sets up DimEmployee, FactTimesheet, and StagingEmployeeTimesheet

-- Create Dimension Table
CREATE TABLE DimEmployee (
    EmployeeKey INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeAlternateKey INT NOT NULL, -- Business Key
    FirstName NVARCHAR(50) NOT NULL,
    LastName NVARCHAR(50) NOT NULL,
    DateOfHire DATE NOT NULL,
    EmailAddress NVARCHAR(100) NULL,
    PhoneNumber NVARCHAR(20) NULL,
    Department NVARCHAR(50) NULL,
    JobTitle NVARCHAR(50) NULL,
    StartDate DATE NOT NULL,
    EndDate DATE NOT NULL,
    IsCurrent BIT NOT NULL
);

-- Create Fact Table
CREATE TABLE FactTimesheet (
    TimesheetKey INT IDENTITY(1,1) PRIMARY KEY,
    EmployeeKey INT NOT NULL REFERENCES DimEmployee(EmployeeKey),
    WorkDate DATE NOT NULL,
    ProjectCode NVARCHAR(20) NULL,
    HoursWorked DECIMAL(5,2) NULL
);

-- Create Staging Table (nullable except for dates/hours to facilitate easy loading)
CREATE TABLE StagingEmployeeTimesheet (
    EmployeeID INT NULL,
    FirstName NVARCHAR(50) NULL,
    LastName NVARCHAR(50) NULL,
    DateOfHire DATE NULL,
    EmailAddress NVARCHAR(100) NULL,
    PhoneNumber NVARCHAR(20) NULL,
    Department NVARCHAR(50) NULL,
    JobTitle NVARCHAR(50) NULL,
    WorkDate DATE NOT NULL,
    ProjectCode NVARCHAR(20) NULL,
    HoursWorked DECIMAL(5,2) NOT NULL
);