
USE QLSV_Diem;
GO

-- TV5: Tao Index cho bang CanhBaoHocVu
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_CanhBaoHocVu_MucCanhBao_MaHK'
      AND object_id = OBJECT_ID('dbo.CanhBaoHocVu')
)
BEGIN
    CREATE NONCLUSTERED INDEX
    IX_CanhBaoHocVu_MucCanhBao_MaHK
    ON dbo.CanhBaoHocVu (MucCanhBao, MaHK)
    INCLUDE (MaSV, GPAHocKy, GPATichLuy, SoTCNo);
END;
GO


-- =============================================
-- TV5: CAC INDEX HO TRO TRUY VAN
-- =============================================

-- 1. Index tim sinh vien trong bang DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaSV'
    AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaSV
    ON dbo.DangKy(MaSV);
END;
GO

-- 2. Index tim lop hoc phan trong DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaLHP'
    AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaLHP
    ON dbo.DangKy(MaLHP);
END;
GO

-- 3. Index tim sinh vien theo lop
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_SinhVien_MaLop'
    AND object_id = OBJECT_ID('dbo.SinhVien')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_SinhVien_MaLop
    ON dbo.SinhVien(MaLop);
END;
GO

-- 4. Index tim lop hoc phan theo mon va hoc ky
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_LopHocPhan_MaMon_MaHK'
    AND object_id = OBJECT_ID('dbo.LopHocPhan')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_LopHocPhan_MaMon_MaHK
    ON dbo.LopHocPhan(MaMon, MaHK);
END;
GO



-- =============================================
-- TV5: PHAN QUYEN NGUOI DUNG
-- =============================================

USE QLSV_Diem;
GO

-- 1. Tao cac ROLE
IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_Admin'
)
    CREATE ROLE role_Admin;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_GiaoVu'
)
    CREATE ROLE role_GiaoVu;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_SinhVien'
)
    CREATE ROLE role_SinhVien;
GO

-- 2. Tao LOGIN mau
USE master;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.server_principals
    WHERE name = 'login_AdminDemo'
)
    CREATE LOGIN login_AdminDemo
    WITH PASSWORD = 'AdminDemo@2026';
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.server_principals
    WHERE name = 'login_GiaoVuDemo'
)
    CREATE LOGIN login_GiaoVuDemo
    WITH PASSWORD = 'GiaoVuDemo@2026';
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.server_principals
    WHERE name = 'login_SinhVienDemo'
)
    CREATE LOGIN login_SinhVienDemo
    WITH PASSWORD = 'SinhVienDemo@2026';
GO

-- 3. Tao USER trong database
USE QLSV_Diem;
GO

IF DATABASE_PRINCIPAL_ID('user_AdminDemo') IS NULL
    CREATE USER user_AdminDemo
    FOR LOGIN login_AdminDemo;
GO

IF DATABASE_PRINCIPAL_ID('user_GiaoVuDemo') IS NULL
    CREATE USER user_GiaoVuDemo
    FOR LOGIN login_GiaoVuDemo;
GO

IF DATABASE_PRINCIPAL_ID('user_SinhVienDemo') IS NULL
    CREATE USER user_SinhVienDemo
    FOR LOGIN login_SinhVienDemo;
GO

-- 4. Gan USER vao ROLE
ALTER ROLE role_Admin ADD MEMBER user_AdminDemo;
ALTER ROLE role_GiaoVu ADD MEMBER user_GiaoVuDemo;
ALTER ROLE role_SinhVien ADD MEMBER user_SinhVienDemo;
GO

-- 5. ROLE ADMIN: Toan quyen
ALTER ROLE db_owner ADD MEMBER role_Admin;
GO

-- 6. ROLE GIAO VU: Doc, them, sua, xoa du lieu
GRANT SELECT, INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_GiaoVu;
GO

-- Khong cho phep xoa Khoa va Nganh
DENY DELETE ON dbo.Khoa TO role_GiaoVu;
DENY DELETE ON dbo.Nganh TO role_GiaoVu;
GO

-- 7. ROLE SINH VIEN: Khong duoc sua du lieu
DENY INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_SinhVien;
GO

-- Chi cap quyen doc tren cac VIEW neu da ton tai
IF OBJECT_ID('dbo.vw_ThongTinSinhVien', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_ThongTinSinhVien TO role_SinhVien;
GO

IF OBJECT_ID('dbo.vw_BangDiemSinhVien', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_BangDiemSinhVien TO role_SinhVien;
GO

IF OBJECT_ID('dbo.vw_GPASinhVien', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_GPASinhVien TO role_SinhVien;
GO

IF OBJECT_ID('dbo.vw_XepLoai', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_XepLoai TO role_SinhVien;
GO

IF OBJECT_ID('dbo.vw_DanhSachCanhBao', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_DanhSachCanhBao TO role_SinhVien;
GO

IF OBJECT_ID('dbo.vw_LichHocSinhVien', 'V') IS NOT NULL
    GRANT SELECT ON dbo.vw_LichHocSinhVien TO role_SinhVien;
GO



-- =============================================
-- TV5: BACKUP DATABASE
-- =============================================

    
USE master;
GO

-- 1. BACKUP FULL
BACKUP DATABASE QLSV_Diem
TO DISK = 'C:\SQLBackup\QLSV_Diem_FULL.bak'
WITH
    INIT,
    CHECKSUM,
    NAME = 'QLSV_Diem Full Backup',
    STATS = 10;
GO

-- 2. BACKUP DIFFERENTIAL
BACKUP DATABASE QLSV_Diem
TO DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH
    DIFFERENTIAL,
    INIT,
    CHECKSUM,
    NAME = 'QLSV_Diem Differential Backup',
    STATS = 10;
GO

-- 3. KIEM TRA FILE BACKUP
RESTORE VERIFYONLY
FROM DISK = 'C:\SQLBackup\QLSV_Diem_FULL.bak'
WITH CHECKSUM;
GO

RESTORE VERIFYONLY
FROM DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH CHECKSUM;
GO




/*
-- =============================================
-- TV5: RESTORE DATABASE
-- =============================================

USE master;
GO

-- Restore FULL
RESTORE DATABASE QLSV_Diem
FROM DISK = 'C:\SQLBackup\QLSV_Diem_FULL.bak'
WITH NORECOVERY, REPLACE, CHECKSUM;
GO

-- Restore DIFFERENTIAL
RESTORE DATABASE QLSV_Diem
FROM DISK = 'C:\SQLBackup\QLSV_Diem_DIFF.bak'
WITH RECOVERY, CHECKSUM, STATS = 10;
GO
*/

