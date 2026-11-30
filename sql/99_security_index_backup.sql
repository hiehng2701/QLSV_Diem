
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
