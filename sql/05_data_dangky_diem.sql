USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.Diem', N'U') IS NULL
    THROW 50020, N'Chua co bang dbo.Diem. Hay chay 04_tables_diem.sql truoc.', 1;
GO

IF OBJECT_ID(N'dbo.trg_Diem_TuDongTinh', N'TR') IS NULL
    THROW 50021, N'Chua co trigger trg_Diem_TuDongTinh. Hay chay 04_objects_diem.sql truoc.', 1;
GO

;WITH DangKyMau AS
(
    SELECT
        dk.MaDK,
        ROW_NUMBER() OVER (ORDER BY dk.MaDK) AS STT
    FROM dbo.DangKy AS dk
    WHERE dk.TrangThai = 'DaDangKy'
),
DiemMau AS
(
    SELECT
        MaDK,
        CONVERT(DECIMAL(4,2),
            CASE STT % 10
                WHEN 0 THEN 9.00
                WHEN 1 THEN 8.50
                WHEN 2 THEN 7.50
                WHEN 3 THEN 6.50
                WHEN 4 THEN 5.50
                WHEN 5 THEN 4.50
                WHEN 6 THEN 3.50
                WHEN 7 THEN 8.00
                WHEN 8 THEN 6.00
                ELSE 5.00
            END) AS DiemCC,
        CONVERT(DECIMAL(4,2),
            CASE STT % 10
                WHEN 0 THEN 8.50
                WHEN 1 THEN 9.00
                WHEN 2 THEN 7.00
                WHEN 3 THEN 6.00
                WHEN 4 THEN 5.00
                WHEN 5 THEN 4.00
                WHEN 6 THEN 3.00
                WHEN 7 THEN 7.50
                WHEN 8 THEN 6.50
                ELSE 5.50
            END) AS DiemGK,
        CONVERT(DECIMAL(4,2),
            CASE STT % 10
                WHEN 0 THEN 9.50
                WHEN 1 THEN 8.00
                WHEN 2 THEN 7.50
                WHEN 3 THEN 6.50
                WHEN 4 THEN 5.50
                WHEN 5 THEN 3.50
                WHEN 6 THEN 2.50
                WHEN 7 THEN 8.50
                WHEN 8 THEN 6.00
                ELSE 4.50
            END) AS DiemCK
    FROM DangKyMau
)
INSERT INTO dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
SELECT
    dm.MaDK,
    dm.DiemCC,
    dm.DiemGK,
    dm.DiemCK
FROM DiemMau AS dm
WHERE NOT EXISTS
(
    SELECT 1
    FROM dbo.Diem AS d
    WHERE d.MaDK = dm.MaDK
);
GO

SELECT
    dk.MaDK,
    dk.MaSV,
    lhp.MaLHP,
    mh.MaMon,
    d.DiemCC,
    d.DiemGK,
    d.DiemCK,
    d.DiemTongKet10,
    d.DiemChu,
    d.Diem4,
    d.KetQua
FROM dbo.Diem AS d
INNER JOIN dbo.DangKy AS dk ON dk.MaDK = d.MaDK
INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
ORDER BY dk.MaDK;
GO

SELECT
    COUNT(*) AS TongSoDongDiem,
    SUM(CASE WHEN DiemTongKet10 IS NOT NULL THEN 1 ELSE 0 END) AS SoDongDaTinhDiem,
    SUM(CASE WHEN KetQua = 'Dat' THEN 1 ELSE 0 END) AS SoDongDat,
    SUM(CASE WHEN KetQua = 'Truot' THEN 1 ELSE 0 END) AS SoDongTruot
FROM dbo.Diem;
GO
