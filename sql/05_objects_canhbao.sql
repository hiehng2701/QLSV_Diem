
-- =====================================================================
-- 05_objects_canhbao.sql
-- TV5: vw_DanhSachCanhBao, vw_LichHocSinhVien,
--      sp_XetCanhBaoHocVu, vw_SV_BangDiem, vw_SV_GPA
--
-- Chay SAU:
-- 01_tables_hoso
-- 03_tables_dangky
-- 04_tables_diem (kem function fn_GPAHocKy, fn_GPATichLuy cua TV4)
-- 05_tables_canhbao
--
-- Chay lai nhieu lan duoc (CREATE OR ALTER).
-- =====================================================================

USE QLSV_Diem;
GO

-- ---------------------------------------------------------------------
-- 1. VIEW DANH SACH CANH BAO
--    Kem ho ten, lop, nganh.
--    Lop.MaNganh cho phep NULL => LEFT JOIN Nganh.
--    View tra ve ca muc 0.
-- ---------------------------------------------------------------------

CREATE OR ALTER VIEW dbo.vw_DanhSachCanhBao
AS
SELECT
    cb.MaCB,
    cb.MaSV,
    sv.HoTen,
    sv.MaLop,
    l.TenLop,
    n.MaNganh,
    n.TenNganh,
    cb.MaHK,
    hk.TenHK,
    cb.GPAHocKy,
    cb.GPATichLuy,
    cb.SoTCNo,
    cb.MucCanhBao,
    CASE cb.MucCanhBao
        WHEN 0 THEN N'Không cảnh báo'
        WHEN 1 THEN N'Cảnh báo mức 1'
        WHEN 2 THEN N'Cảnh báo mức 2'
        WHEN 3 THEN N'Mức 3 - đề nghị buộc thôi học'
    END AS TenMucCanhBao,
    cb.LyDo
FROM dbo.CanhBaoHocVu cb
INNER JOIN dbo.SinhVien sv
    ON sv.MaSV = cb.MaSV
INNER JOIN dbo.HocKy hk
    ON hk.MaHK = cb.MaHK
LEFT JOIN dbo.Lop l
    ON l.MaLop = sv.MaLop
LEFT JOIN dbo.Nganh n
    ON n.MaNganh = l.MaNganh;
GO

-- ---------------------------------------------------------------------
-- 2. VIEW LICH HOC SINH VIEN
--    Chuyen tu TV3.
--    Chi hien thi dang ky chua huy.
-- ---------------------------------------------------------------------

CREATE OR ALTER VIEW dbo.vw_LichHocSinhVien
AS
SELECT
    dk.MaSV,
    sv.HoTen,
    hk.MaHK,
    hk.TenHK,
    lhp.MaLHP,
    mh.MaMon,
    mh.TenMon,
    mh.SoTinChi,
    lhp.Thu,
    CASE
        WHEN lhp.Thu = 8 THEN N'Chủ nhật'
        ELSE N'Thứ ' + CAST(lhp.Thu AS NVARCHAR(1))
    END AS TenThu,
    lhp.TietBatDau,
    lhp.TietBatDau + lhp.SoTiet - 1 AS TietKetThuc,
    lhp.Phong,
    gv.MaGV,
    gv.HoTen AS TenGiangVien
FROM dbo.DangKy dk
INNER JOIN dbo.SinhVien sv
    ON sv.MaSV = dk.MaSV
INNER JOIN dbo.LopHocPhan lhp
    ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc mh
    ON mh.MaMon = lhp.MaMon
INNER JOIN dbo.HocKy hk
    ON hk.MaHK = lhp.MaHK
LEFT JOIN dbo.GiangVien gv
    ON gv.MaGV = lhp.MaGV
WHERE dk.TrangThai = 'DaDangKy';
GO

-- ---------------------------------------------------------------------
-- 3. PROCEDURE XET CANH BAO HOC VU CHO 1 HOC KY
--
-- GPA: Goi fn_GPAHocKy va fn_GPATichLuy cua TV4.
-- So TC no: Tong tin chi cac mon truot chua hoc lai dat.
-- Muc canh bao: 0 / 1 / 2 / 3.
-- Hoc ky lien truoc duoc xac dinh theo NgayBatDau.
--
-- LUU Y:
-- Phai chay theo thu tu thoi gian cac hoc ky.
-- ---------------------------------------------------------------------

CREATE OR ALTER PROCEDURE dbo.sp_XetCanhBaoHocVu
    @MaHK VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.HocKy
            WHERE MaHK = @MaHK
        )
            THROW 50001, N'Học kỳ không tồn tại.', 1;

        DECLARE @NgayBD DATE =
        (
            SELECT NgayBatDau
            FROM dbo.HocKy
            WHERE MaHK = @MaHK
        );

        DECLARE @MaHKTruoc VARCHAR(10) =
        (
            SELECT TOP 1 MaHK
            FROM dbo.HocKy
            WHERE NgayBatDau < @NgayBD
            ORDER BY NgayBatDau DESC
        );

        IF @MaHKTruoc IS NOT NULL
           AND NOT EXISTS (
                SELECT 1
                FROM dbo.CanhBaoHocVu
                WHERE MaHK = @MaHKTruoc
           )
        BEGIN
            PRINT N'Lưu ý: chưa có kết quả xét cảnh báo của học kỳ liền trước ('
                  + @MaHKTruoc
                  + N'), mức cảnh báo kỳ trước được coi là 0.';
        END;

        CREATE TABLE #KQ
        (
            MaSV VARCHAR(10) PRIMARY KEY,
            GPAHK DECIMAL(3,2) NULL,
            GPATL DECIMAL(3,2) NULL,
            SoTCNo INT NOT NULL,
            MucTruoc TINYINT NOT NULL,
            ViPham BIT NULL
        );

        INSERT INTO #KQ
        (
            MaSV,
            GPAHK,
            GPATL,
            SoTCNo,
            MucTruoc
        )
        SELECT
            sv.MaSV,

            CASE
                WHEN g.CoDiemHK > 0
                THEN dbo.fn_GPAHocKy(sv.MaSV, @MaHK)
            END,

            CASE
                WHEN g.CoDiemTL > 0
                THEN dbo.fn_GPATichLuy(sv.MaSV)
            END,

            ISNULL(n.TongNo, 0),

            ISNULL(cbt.MucCanhBao, 0)

        FROM dbo.SinhVien sv

        OUTER APPLY
        (
            SELECT SUM(t.SoTinChi) AS TongNo
            FROM
            (
                SELECT DISTINCT
                    mh.MaMon,
                    mh.SoTinChi
                FROM dbo.DangKy dk
                INNER JOIN dbo.LopHocPhan l
                    ON l.MaLHP = dk.MaLHP
                INNER JOIN dbo.HocKy h
                    ON h.MaHK = l.MaHK
                INNER JOIN dbo.Diem d
                    ON d.MaDK = dk.MaDK
                INNER JOIN dbo.MonHoc mh
                    ON mh.MaMon = l.MaMon

                WHERE dk.MaSV = sv.MaSV
                  AND dk.TrangThai = 'DaDangKy'
                  AND h.NgayBatDau <= @NgayBD
                  AND d.KetQua = 'Truot'

                  AND NOT EXISTS
                  (
                      SELECT 1
                      FROM dbo.DangKy dk2
                      INNER JOIN dbo.LopHocPhan l2
                          ON l2.MaLHP = dk2.MaLHP
                      INNER JOIN dbo.HocKy h2
                          ON h2.MaHK = l2.MaHK
                      INNER JOIN dbo.Diem d2
                          ON d2.MaDK = dk2.MaDK

                      WHERE dk2.MaSV = sv.MaSV
                        AND dk2.TrangThai = 'DaDangKy'
                        AND l2.MaMon = mh.MaMon
                        AND h2.NgayBatDau <= @NgayBD
                        AND d2.KetQua = 'Dat'
                  )
            ) t
        ) n

        OUTER APPLY
        (
            SELECT
                SUM(
                    CASE
                        WHEN l.MaHK = @MaHK THEN 1
                        ELSE 0
                    END
                ) AS CoDiemHK,
                COUNT(*) AS CoDiemTL

            FROM dbo.DangKy dk
            INNER JOIN dbo.LopHocPhan l
                ON l.MaLHP = dk.MaLHP
            INNER JOIN dbo.Diem d
                ON d.MaDK = dk.MaDK

            WHERE dk.MaSV = sv.MaSV
              AND dk.TrangThai = 'DaDangKy'
              AND d.KetQua IS NOT NULL
        ) g

        OUTER APPLY
        (
            SELECT MucCanhBao
            FROM dbo.CanhBaoHocVu
            WHERE MaSV = sv.MaSV
              AND MaHK = @MaHKTruoc
        ) cbt

        WHERE sv.TrangThai = 'DangHoc';

        -- XAC DINH VI PHAM MUC 1
        -- GPA NULL = chua co du lieu.

        UPDATE #KQ
        SET ViPham =
            CASE
                WHEN GPAHK < 1.0
                  OR GPATL < 2.0
                  OR SoTCNo > 10
                THEN 1
                ELSE 0
            END;

        BEGIN TRANSACTION;

            -- Cho phep xet lai hoc ky
            DELETE FROM dbo.CanhBaoHocVu
            WHERE MaHK = @MaHK;

            INSERT INTO dbo.CanhBaoHocVu
            (
                MaSV,
                MaHK,
                GPAHocKy,
                GPATichLuy,
                SoTCNo,
                MucCanhBao,
                LyDo
            )
            SELECT
                k.MaSV,
                @MaHK,
                k.GPAHK,
                k.GPATL,
                k.SoTCNo,

                CASE
                    WHEN k.ViPham = 0 THEN 0
                    WHEN k.MucTruoc = 0 THEN 1
                    WHEN k.MucTruoc = 1 THEN 2
                    ELSE 3
                END,

                CASE
                    WHEN k.ViPham = 0
                    THEN N'Không vi phạm điều kiện cảnh báo'

                    ELSE CONCAT(
                        N'Vi phạm: ',

                        CASE
                            WHEN k.GPAHK < 1.0
                            THEN N'GPA học kỳ '
                                 + CONVERT(NVARCHAR(10), k.GPAHK)
                                 + N' < 1.0; '
                            ELSE N''
                        END,

                        CASE
                            WHEN k.GPATL < 2.0
                            THEN N'GPA tích lũy '
                                 + CONVERT(NVARCHAR(10), k.GPATL)
                                 + N' < 2.0; '
                            ELSE N''
                        END,

                        CASE
                            WHEN k.SoTCNo > 10
                            THEN N'tín chỉ nợ '
                                 + CONVERT(NVARCHAR(10), k.SoTCNo)
                                 + N' > 10; '
                            ELSE N''
                        END,

                        N'mức kỳ trước = ',
                        k.MucTruoc
                    )
                END

            FROM #KQ k;

        COMMIT TRANSACTION;

        -- THONG KE KET QUA
        SELECT
            MucCanhBao,
            COUNT(*) AS SoSinhVien
        FROM dbo.CanhBaoHocVu
        WHERE MaHK = @MaHK
        GROUP BY MucCanhBao
        ORDER BY MucCanhBao;

    END TRY

    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END;
GO

-- ---------------------------------------------------------------------
-- 4. VIEW BANG DIEM RIENG CUA SINH VIEN
--    Chi hien thi du lieu cua database user dang dang nhap.
--    Ten database user phai trung voi MaSV.
-- ---------------------------------------------------------------------

CREATE OR ALTER VIEW dbo.vw_SV_BangDiem
AS
SELECT
    MaSV,
    HoTen,
    MaDK,
    MaLHP,
    MaMon,
    TenMon,
    SoTinChi,
    MaHK,
    TenHK,
    DiemCC,
    DiemGK,
    DiemCK,
    DiemTongKet10,
    DiemChu,
    Diem4,
    KetQua,
    TrangThaiDangKy
FROM dbo.vw_BangDiemSinhVien
WHERE MaSV = USER_NAME();
GO

-- ---------------------------------------------------------------------
-- 5. VIEW GPA RIENG CUA SINH VIEN
--    Chi hien thi GPA cua database user dang dang nhap.
-- ---------------------------------------------------------------------

CREATE OR ALTER VIEW dbo.vw_SV_GPA
AS
SELECT
    MaSV,
    HoTen,
    MaHK,
    TenHK,
    GPAHocKy,
    GPATichLuy
FROM dbo.vw_GPASinhVien
WHERE MaSV = USER_NAME();
GO

-- ---------------------------------------------------------------------
-- 6. CAP QUYEN CHO ROLE SINH VIEN
--    Chi cap quyen xem hai View rieng.
--    Khong cap quyen tren cac View goc tai day.
-- ---------------------------------------------------------------------

IF DATABASE_PRINCIPAL_ID('role_SinhVien') IS NOT NULL
BEGIN
    GRANT SELECT ON dbo.vw_SV_BangDiem
    TO role_SinhVien;

    GRANT SELECT ON dbo.vw_SV_GPA
    TO role_SinhVien;
END;
GO
