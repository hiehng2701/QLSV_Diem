USE master;
GO

IF DB_ID(N'QLSV_Diem') IS NULL
BEGIN
    CREATE DATABASE QLSV_Diem;
END
GO

USE QLSV_Diem;
GO

PRINT N'Database QLSV_Diem da san sang!';
GO