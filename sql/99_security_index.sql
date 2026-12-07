
USE QLSV_Diem;
GO

/* =============================================
   99_SECURITY_INDEX.SQL
   TV5: Tao Index va phan quyen nguoi dung
   ============================================= */


/* =============================================
   PHAN 1. TAO INDEX
   ============================================= */

-- 1. Index cho bang CanhBaoHocVu
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_CanhBaoHocVu_MucCanhBao_MaHK'
      AND object_id = OBJECT_ID('dbo.CanhBaoHocVu')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_CanhBaoHocVu_MucCanhBao_MaHK
    ON dbo.CanhBaoHocVu (MucCanhBao, MaHK)
    INCLUDE (MaSV, GPAHocKy, GPATichLuy, SoTCNo);
END;
GO


-- 2. Index tim sinh vien trong bang DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaSV'
      AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaSV
    ON dbo.DangKy (MaSV);
END;
GO


-- 3. Index tim lop hoc phan trong DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaLHP'
      AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaLHP
    ON dbo.DangKy (MaLHP);
END;
GO


-- 4. Index tim sinh vien theo lop
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_SinhVien_MaLop'
      AND object_id = OBJECT_ID('dbo.SinhVien')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_SinhVien_MaLop
    ON dbo.SinhVien (MaLop);
END;
GO


-- 5. Index tim lop hoc phan theo mon va hoc ky
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_LopHocPhan_MaMon_MaHK'
      AND object_id = OBJECT_ID('dbo.LopHocPhan')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_LopHocPhan_MaMon_MaHK
    ON dbo.LopHocPhan (MaMon, MaHK);
END;
GO


/* =============================================
   PHAN 2. TAO ROLE
   ============================================= */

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


/* =============================================
   PHAN 3. TAO LOGIN TAI SERVER
   ============================================= */

USE master;
GO

IF SUSER_ID('login_AdminDemo') IS NULL
BEGIN
    CREATE LOGIN login_AdminDemo
    WITH PASSWORD = 'AdminDemo@2026',
         CHECK_POLICY = OFF;
END;
GO

IF SUSER_ID('login_GiaoVuDemo') IS NULL
BEGIN
    CREATE LOGIN login_GiaoVuDemo
    WITH PASSWORD = 'GiaoVuDemo@2026',
         CHECK_POLICY = OFF;
END;
GO

-- Tai khoan mau cua sinh vien SV001
IF SUSER_ID('login_SV001Demo') IS NULL
BEGIN
    CREATE LOGIN login_SV001Demo
    WITH PASSWORD = 'SV001Demo@2026',
         CHECK_POLICY = OFF;
END;
GO


/* =============================================
   PHAN 4. TAO USER TRONG DATABASE
   ============================================= */

USE QLSV_Diem;
GO

IF DATABASE_PRINCIPAL_ID('user_AdminDemo') IS NULL
BEGIN
    CREATE USER user_AdminDemo
    FOR LOGIN login_AdminDemo;
END;
GO

IF DATABASE_PRINCIPAL_ID('user_GiaoVuDemo') IS NULL
BEGIN
    CREATE USER user_GiaoVuDemo
    FOR LOGIN login_GiaoVuDemo;
END;
GO

-- USER sinh vien phai co ten trung voi MaSV
-- De USER_NAME() loc dung du lieu cua sinh vien
IF NOT EXISTS (
    SELECT 1
    FROM dbo.SinhVien
    WHERE MaSV = 'SV001'
)
BEGIN
    THROW 50001, 'Khong tim thay MaSV SV001 trong bang SinhVien.', 1;
END;
GO

IF DATABASE_PRINCIPAL_ID('SV001') IS NULL
BEGIN
    CREATE USER [SV001]
    FOR LOGIN login_SV001Demo;
END;
GO


/* =============================================
   PHAN 5. GAN USER VAO ROLE
   ============================================= */

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_Admin'
      AND u.name = 'user_AdminDemo'
)
    ALTER ROLE role_Admin ADD MEMBER user_AdminDemo;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_GiaoVu'
      AND u.name = 'user_GiaoVuDemo'
)
    ALTER ROLE role_GiaoVu ADD MEMBER user_GiaoVuDemo;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_SinhVien'
      AND u.name = 'SV001'
)
    ALTER ROLE role_SinhVien ADD MEMBER [SV001];
GO


/* =============================================
   PHAN 6. PHAN QUYEN ADMIN
   ============================================= */

ALTER ROLE db_owner ADD MEMBER role_Admin;
GO


/* =============================================
   PHAN 7. PHAN QUYEN GIAO VU
   ============================================= */

GRANT SELECT, INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_GiaoVu;
GO

-- Khong cho phep xoa Khoa va Nganh
DENY DELETE ON dbo.Khoa TO role_GiaoVu;
DENY DELETE ON dbo.Nganh TO role_GiaoVu;
GO

-- Cho phep giao vu thuc thi procedure va function
GRANT EXECUTE ON SCHEMA::dbo TO role_GiaoVu;
GO


/* =============================================
   PHAN 8. PHAN QUYEN SINH VIEN
   ============================================= */

-- Sinh vien khong duoc them, sua, xoa du lieu
DENY INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_SinhVien;
GO

-- Thu hoi quyen doc cac view goc neu da tung cap
REVOKE SELECT ON OBJECT::dbo.vw_ThongTinSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_BangDiemSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_GPASinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_XepLoai
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_LichHocSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_DanhSachCanhBao
FROM role_SinhVien;
GO

-- Chi cap quyen xem bang diem va GPA cua chinh sinh vien
GRANT SELECT ON OBJECT::dbo.vw_SV_BangDiem
TO role_SinhVien;
GO

GRANT SELECT ON OBJECT::dbo.vw_SV_GPA
TO role_SinhVien;
GO


/* =============================================
   PHAN 9. KIEM TRA ROLE VA USER
   ============================================= */

SELECT
    dp.name AS TenUser,
    rp.name AS TenRole
FROM sys.database_role_members drm
JOIN sys.database_principals dp
    ON drm.member_principal_id = dp.principal_id
JOIN sys.database_principals rp
    ON drm.role_principal_id = rp.principal_id
WHERE rp.name IN (
    'role_Admin',
    'role_GiaoVu',
    'role_SinhVien'
)
ORDER BY rp.name, dp.name;
GO


-- Kiem tra cac index da tao
SELECT
    OBJECT_NAME(object_id) AS TenBang,
    name AS TenIndex
FROM sys.indexes
WHERE name IN (
    'IX_CanhBaoHocVu_MucCanhBao_MaHK',
    'IX_DangKy_MaSV',
    'IX_DangKy_MaLHP',
    'IX_SinhVien_MaLop',
    'IX_LopHocPhan_MaMon_MaHK'
)
ORDER BY TenBang, TenIndex;
GO
