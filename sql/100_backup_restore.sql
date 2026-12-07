
/* =============================================
   100_BACKUP_RESTORE.SQL
   TV5: Sao luu va phuc hoi database QLSV_Diem
   ============================================= */


/* =============================================
   PHAN 1. BACKUP FULL
   ============================================= */

USE master;
GO

-- Tao thu muc backup neu chua ton tai
EXEC master.sys.xp_create_subdir 'C:\SQLBackup';
GO

BACKUP DATABASE QLSV_Diem
TO DISK = 'C:\SQLBackup\QLSV_Diem_FULL.bak'
WITH
    INIT,
    CHECKSUM,
    NAME = 'QLSV_Diem Full Backup',
    STATS = 10;
GO


/* =============================================
   PHAN 2. BACKUP DIFFERENTIAL
   ============================================= */

BACKUP DATABASE QLSV_Diem
TO DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH
    DIFFERENTIAL,
    INIT,
    CHECKSUM,
    NAME = 'QLSV_Diem Differential Backup',
    STATS = 10;
GO


/* =============================================
   PHAN 3. KIEM TRA FILE BACKUP
   ============================================= */

RESTORE VERIFYONLY
FROM DISK = 'C:\SQLBackup\QLSV_Diem_FULL.bak'
WITH CHECKSUM;
GO

RESTORE VERIFYONLY
FROM DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH CHECKSUM;
GO


/* =============================================
   PHAN 4. RESTORE THU SANG DATABASE KHAC

   Chi chay khi can kiem thu phuc hoi.
   Khong ghi de database QLSV_Diem goc.
   ============================================= */

/*
USE master;
GO

-- Neu database kiem thu da ton tai thi dua ve SINGLE_USER
IF DB_ID('QLSV_Diem_Restore') IS NOT NULL
BEGIN
    ALTER DATABASE QLSV_Diem_Restore
    SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
END;
GO

-- Lay ten logical file cua database goc
DECLARE @DataLogicalName SYSNAME;
DECLARE @LogLogicalName SYSNAME;
DECLARE @SQL NVARCHAR(MAX);

SELECT @DataLogicalName = name
FROM sys.master_files
WHERE database_id = DB_ID('QLSV_Diem')
  AND type = 0;

SELECT @LogLogicalName = name
FROM sys.master_files
WHERE database_id = DB_ID('QLSV_Diem')
  AND type = 1;

-- Restore ban FULL
SET @SQL =
    N'RESTORE DATABASE QLSV_Diem_Restore
      FROM DISK = ''C:\SQLBackup\QLSV_Diem_FULL.bak''
      WITH
        MOVE ''' + REPLACE(@DataLogicalName, '''', '''''') + N'''
        TO ''C:\SQLBackup\QLSV_Diem_Restore.mdf'',
        MOVE ''' + REPLACE(@LogLogicalName, '''', '''''') + N'''
        TO ''C:\SQLBackup\QLSV_Diem_Restore_log.ldf'',
        NORECOVERY,
        REPLACE,
        CHECKSUM,
        STATS = 10;';

EXEC sp_executesql @SQL;
GO

-- Ap dung ban DIFFERENTIAL va ket thuc qua trinh restore
RESTORE DATABASE QLSV_Diem_Restore
FROM DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH RECOVERY, CHECKSUM, STATS = 10;
GO

-- Doi chieu so luong du lieu
SELECT
    (SELECT COUNT(*) FROM QLSV_Diem.dbo.SinhVien)
        AS SoSinhVien_Goc,
    (SELECT COUNT(*) FROM QLSV_Diem_Restore.dbo.SinhVien)
        AS SoSinhVien_Restore,
    (SELECT COUNT(*) FROM QLSV_Diem.dbo.DangKy)
        AS SoDangKy_Goc,
    (SELECT COUNT(*) FROM QLSV_Diem_Restore.dbo.DangKy)
        AS SoDangKy_Restore;
GO
*/
