USE QLSV_Diem;
GO

GO

USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.vw_BangDiemSinhVien', N'V') IS NOT NULL
    DROP VIEW dbo.vw_BangDiemSinhVien;
IF OBJECT_ID(N'dbo.vw_GPASinhVien', N'V') IS NOT NULL
    DROP VIEW dbo.vw_GPASinhVien;
IF OBJECT_ID(N'dbo.vw_XepLoai', N'V') IS NOT NULL
    DROP VIEW dbo.vw_XepLoai;
GO

IF OBJECT_ID(N'dbo.sp_NhapDiem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_NhapDiem;
GO

IF OBJECT_ID(N'dbo.trg_Diem_TuDongTinh', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Diem_TuDongTinh;
GO

IF OBJECT_ID(N'dbo.fn_GPAHocKy', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_GPAHocKy;
IF OBJECT_ID(N'dbo.fn_GPATichLuy', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_GPATichLuy;
IF OBJECT_ID(N'dbo.fn_TinhDiemTongKet', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_TinhDiemTongKet;
IF OBJECT_ID(N'dbo.fn_QuyDoiDiemChu', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_QuyDoiDiemChu;
IF OBJECT_ID(N'dbo.fn_QuyDoiDiem4', N'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_QuyDoiDiem4;
GO

CREATE FUNCTION dbo.fn_TinhDiemTongKet
(
    @MaDK INT
)
RETURNS DECIMAL(4,2)
AS
BEGIN
    DECLARE @DiemTongKet DECIMAL(4,2);

    SELECT @DiemTongKet =
        CASE
            WHEN d.DiemCC IS NULL OR d.DiemGK IS NULL OR d.DiemCK IS NULL
                THEN NULL
            ELSE CONVERT(DECIMAL(4,2),
                ROUND(
                    d.DiemCC * mh.TrongSoCC
                  + d.DiemGK * mh.TrongSoGK
                  + d.DiemCK * mh.TrongSoCK, 2
                )
            )
        END
    FROM dbo.Diem AS d
    INNER JOIN dbo.DangKy AS dk ON dk.MaDK = d.MaDK
    INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
    INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
    WHERE d.MaDK = @MaDK;

    RETURN @DiemTongKet;
END;
GO

CREATE FUNCTION dbo.fn_QuyDoiDiemChu
(
    @Diem10 DECIMAL(4,2)
)
RETURNS VARCHAR(2)
AS
BEGIN
    DECLARE @DiemChu VARCHAR(2);

    IF @Diem10 IS NULL OR @Diem10 < 0 OR @Diem10 > 10
        RETURN NULL;

    SELECT TOP (1) @DiemChu = DiemChu
    FROM dbo.ThangDiem
    WHERE @Diem10 >= DiemTu
      AND (@Diem10 < DiemDen OR (DiemChu = 'A' AND @Diem10 <= DiemDen))
    ORDER BY DiemTu DESC;

    RETURN @DiemChu;
END;
GO

CREATE FUNCTION dbo.fn_QuyDoiDiem4
(
    @Diem10 DECIMAL(4,2)
)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @Diem4 DECIMAL(3,2);

    IF @Diem10 IS NULL OR @Diem10 < 0 OR @Diem10 > 10
        RETURN NULL;

    SELECT TOP (1) @Diem4 = Diem4
    FROM dbo.ThangDiem
    WHERE @Diem10 >= DiemTu
      AND (@Diem10 < DiemDen OR (DiemChu = 'A' AND @Diem10 <= DiemDen))
    ORDER BY DiemTu DESC;

    RETURN @Diem4;
END;
GO

SELECT
    dbo.fn_QuyDoiDiemChu(9.00) AS DiemChu_9,
    dbo.fn_QuyDoiDiem4(9.00) AS Diem4_9,
    dbo.fn_QuyDoiDiemChu(7.50) AS DiemChu_75,
    dbo.fn_QuyDoiDiem4(7.50) AS Diem4_75,
    dbo.fn_QuyDoiDiemChu(3.00) AS DiemChu_3,
    dbo.fn_QuyDoiDiem4(3.00) AS Diem4_3;
GO

USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.trg_Diem_TuDongTinh', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Diem_TuDongTinh;
GO

CREATE TRIGGER dbo.trg_Diem_TuDongTinh
ON dbo.Diem
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT (UPDATE(DiemCC) OR UPDATE(DiemGK) OR UPDATE(DiemCK))
        RETURN;

    UPDATE d
    SET
        DiemTongKet10 = kq.Diem10,
        DiemChu = dbo.fn_QuyDoiDiemChu(kq.Diem10),
        Diem4 = dbo.fn_QuyDoiDiem4(kq.Diem10),
        KetQua = CASE
                    WHEN kq.Diem10 IS NULL THEN NULL
                    WHEN kq.Diem10 >= 4.00 THEN 'Dat'
                    ELSE 'Truot'
                 END
    FROM dbo.Diem AS d
    INNER JOIN inserted AS i ON i.MaDK = d.MaDK
    CROSS APPLY
    (
        SELECT dbo.fn_TinhDiemTongKet(i.MaDK) AS Diem10
    ) AS kq;
END;
GO

SELECT name, is_disabled
FROM sys.triggers
WHERE name = N'trg_Diem_TuDongTinh';
GO

USE QLSV_Diem;
GO

CREATE FUNCTION dbo.fn_GPAHocKy
(
    @MaSV VARCHAR(10),
    @MaHK VARCHAR(10)
)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @GPA DECIMAL(3,2);

    ;WITH DiemTheoMon AS
    (
        SELECT
            lhp.MaMon,
            MAX(d.Diem4) AS Diem4CaoNhat,
            MAX(mh.SoTinChi) AS SoTinChi
        FROM dbo.DangKy AS dk
        INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
        INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
        INNER JOIN dbo.Diem AS d ON d.MaDK = dk.MaDK
        WHERE dk.MaSV = @MaSV
          AND lhp.MaHK = @MaHK
          AND dk.TrangThai = 'DaDangKy'
          AND d.KetQua IN ('Dat', 'Truot')
          AND d.Diem4 IS NOT NULL
        GROUP BY lhp.MaMon
    )
    SELECT @GPA =
        CASE
            WHEN SUM(SoTinChi) IS NULL OR SUM(SoTinChi) = 0 THEN NULL
            ELSE CONVERT(DECIMAL(3,2),
                ROUND(SUM(Diem4CaoNhat * SoTinChi) * 1.0 / SUM(SoTinChi), 2))
        END
    FROM DiemTheoMon;

    RETURN @GPA;
END;
GO

CREATE FUNCTION dbo.fn_GPATichLuy
(
    @MaSV VARCHAR(10)
)
RETURNS DECIMAL(3,2)
AS
BEGIN
    DECLARE @GPA DECIMAL(3,2);

    ;WITH DiemTheoMon AS
    (
        SELECT
            lhp.MaMon,
            MAX(d.Diem4) AS Diem4CaoNhat,
            MAX(mh.SoTinChi) AS SoTinChi
        FROM dbo.DangKy AS dk
        INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
        INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
        INNER JOIN dbo.Diem AS d ON d.MaDK = dk.MaDK
        WHERE dk.MaSV = @MaSV
          AND dk.TrangThai = 'DaDangKy'
          AND d.KetQua IN ('Dat', 'Truot')
          AND d.Diem4 IS NOT NULL
        GROUP BY lhp.MaMon
    )
    SELECT @GPA =
        CASE
            WHEN SUM(SoTinChi) IS NULL OR SUM(SoTinChi) = 0 THEN NULL
            ELSE CONVERT(DECIMAL(3,2),
                ROUND(SUM(Diem4CaoNhat * SoTinChi) * 1.0 / SUM(SoTinChi), 2))
        END
    FROM DiemTheoMon;

    RETURN @GPA;
END;
GO

USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.vw_BangDiemSinhVien', N'V') IS NOT NULL
    DROP VIEW dbo.vw_BangDiemSinhVien;
IF OBJECT_ID(N'dbo.vw_GPASinhVien', N'V') IS NOT NULL
    DROP VIEW dbo.vw_GPASinhVien;
IF OBJECT_ID(N'dbo.vw_XepLoai', N'V') IS NOT NULL
    DROP VIEW dbo.vw_XepLoai;
GO

CREATE VIEW dbo.vw_BangDiemSinhVien
AS
SELECT
    sv.MaSV,
    sv.HoTen,
    dk.MaDK,
    lhp.MaLHP,
    mh.MaMon,
    mh.TenMon,
    mh.SoTinChi,
    hk.MaHK,
    hk.TenHK,
    d.DiemCC,
    d.DiemGK,
    d.DiemCK,
    d.DiemTongKet10,
    d.DiemChu,
    d.Diem4,
    d.KetQua,
    dk.TrangThai AS TrangThaiDangKy
FROM dbo.Diem AS d
INNER JOIN dbo.DangKy AS dk ON dk.MaDK = d.MaDK
INNER JOIN dbo.SinhVien AS sv ON sv.MaSV = dk.MaSV
INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
INNER JOIN dbo.HocKy AS hk ON hk.MaHK = lhp.MaHK;
GO

CREATE VIEW dbo.vw_GPASinhVien
AS
SELECT DISTINCT
    sv.MaSV,
    sv.HoTen,
    hk.MaHK,
    hk.TenHK,
    dbo.fn_GPAHocKy(sv.MaSV, hk.MaHK) AS GPAHocKy,
    dbo.fn_GPATichLuy(sv.MaSV) AS GPATichLuy
FROM dbo.SinhVien AS sv
INNER JOIN dbo.DangKy AS dk ON dk.MaSV = sv.MaSV
INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.HocKy AS hk ON hk.MaHK = lhp.MaHK
WHERE dk.TrangThai = 'DaDangKy';
GO

CREATE VIEW dbo.vw_XepLoai
AS
SELECT
    sv.MaSV,
    sv.HoTen,
    g.GPATichLuy,
    CASE
        WHEN g.GPATichLuy IS NULL THEN N'Chưa có dữ liệu'
        WHEN g.GPATichLuy >= 3.60 THEN N'Xuất sắc'
        WHEN g.GPATichLuy >= 3.20 THEN N'Giỏi'
        WHEN g.GPATichLuy >= 2.50 THEN N'Khá'
        WHEN g.GPATichLuy >= 2.00 THEN N'Trung bình'
        ELSE N'Yếu'
    END AS XepLoai
FROM dbo.SinhVien AS sv
CROSS APPLY
(
    SELECT dbo.fn_GPATichLuy(sv.MaSV) AS GPATichLuy
) AS g;
GO

USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.sp_NhapDiem', N'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_NhapDiem;
GO

CREATE PROCEDURE dbo.sp_NhapDiem
    @MaDK INT,
    @CC DECIMAL(4,2),
    @GK DECIMAL(4,2),
    @CK DECIMAL(4,2)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        IF NOT EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaDK = @MaDK)
            THROW 50001, N'MaDK khong ton tai trong bang DangKy.', 1;

        IF (@CC IS NOT NULL AND (@CC < 0 OR @CC > 10))
           OR (@GK IS NOT NULL AND (@GK < 0 OR @GK > 10))
           OR (@CK IS NOT NULL AND (@CK < 0 OR @CK > 10))
            THROW 50002, N'Diem thanh phan phai nam trong khoang 0 den 10.', 1;

        BEGIN TRANSACTION;

        IF EXISTS (SELECT 1 FROM dbo.Diem WHERE MaDK = @MaDK)
        BEGIN
            UPDATE dbo.Diem
            SET DiemCC = @CC,
                DiemGK = @GK,
                DiemCK = @CK
            WHERE MaDK = @MaDK;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
            VALUES (@MaDK, @CC, @GK, @CK);
        END;

        COMMIT TRANSACTION;

        SELECT *
        FROM dbo.Diem
        WHERE MaDK = @MaDK;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO
