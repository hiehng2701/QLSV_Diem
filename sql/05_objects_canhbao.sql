
-- =====================================================================
-- 05_objects_canhbao.sql
-- TV5: View canh bao, lich hoc, procedure xet canh bao,
--      view bang diem rieng va GPA rieng cho sinh vien.
--
-- Chay SAU:
-- 01_tables_hoso.sql
-- 02_data_hoso.sql
-- 03_tables_dangky.sql
-- 04_tables_diem.sql (kem function GPA cua TV4)
-- 05_tables_canhbao.sql
--
-- Co the chay lai nhieu lan.
-- =====================================================================

USE QLSV_Diem;
GO

-- =====================================================================
-- 1. VIEW DANH SACH CANH BAO
-- Hien thi ho ten, lop, nganh va thong tin canh bao.
-- =====================================================================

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
        ELSE N'Chưa xác định'
    END AS TenMucCanhBao,
    cb.LyDo
FROM dbo.CanhBaoHocVu AS cb
INNER JOIN dbo.SinhVien AS sv
    ON sv.MaSV = cb.MaSV
INNER JOIN dbo.HocKy AS hk
    ON hk.MaHK = cb.MaHK
LEFT JOIN dbo.Lop AS l
    ON l.MaLop = sv.MaLop
LEFT JOIN dbo.Nganh AS n
    ON n.MaNganh = l.MaNganh;
GO


-- =====================================================================
-- 2. VIEW LICH HOC SINH VIEN
-- Chi hien thi cac dang ky chua huy.
-- =====================================================================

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
FROM dbo.DangKy AS dk
INNER JOIN dbo.SinhVien AS sv
    ON sv.MaSV = dk.MaSV
INNER JOIN dbo.LopHocPhan AS lhp
    ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc AS mh
    ON mh.MaMon = lhp.MaMon
INNER JOIN dbo.HocKy AS hk
    ON hk.MaHK = lhp.MaHK
LEFT JOIN dbo.GiangVien AS gv
    ON gv.MaGV = lhp.MaGV
WHERE dk.TrangThai = 'DaDangKy';
GO


-- =====================================================================
-- 3. PROCEDURE XET CANH BAO HOC VU CHO MOT HOC KY
--
-- Dieu kien vi pham muc 1:
--   GPA hoc ky < 1.0
--   HOAC GPA tich luy < 2.0
--   HOAC so tin chi no > 10
--
-- Muc canh bao:
--   Khong vi pham: muc 0
--   Vi pham, ky truoc muc 0: muc 1
--   Vi pham, ky truoc muc 1: muc 2
--   Vi pham, ky truoc muc 2 hoac 3: muc 3
--
-- Hoc ky truoc duoc xac dinh theo NgayBatDau.
-- Can chay procedure theo thu tu hoc ky.
-- =====================================================================

CREATE OR ALTER PROCEDURE dbo.sp_XetCanhBaoHocVu
    @MaHK VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY

        -- Kiem tra hoc ky co ton tai hay khong.
        IF NOT EXISTS
        (
            SELECT 1
            FROM dbo.HocKy
            WHERE MaHK = @MaHK
        )
        BEGIN
            THROW 50001, N'Học kỳ không tồn tại.', 1;
        END;

        -- Lay ngay bat dau cua hoc ky can xet.
        DECLARE @NgayBD DATE;

        SELECT @NgayBD = NgayBatDau
        FROM dbo.HocKy
        WHERE MaHK = @MaHK;

        -- Tim hoc ky lien truoc theo NgayBatDau.
        DECLARE @MaHKTruoc VARCHAR(10);

        SELECT TOP 1
            @MaHKTruoc = MaHK
        FROM dbo.HocKy
        WHERE NgayBatDau < @NgayBD
        ORDER BY NgayBatDau DESC;

        -- Thong bao neu chua xet hoc ky truoc.
        IF @MaHKTruoc IS NOT NULL
           AND NOT EXISTS
           (
               SELECT 1
               FROM dbo.CanhBaoHocVu
               WHERE MaHK = @MaHKTruoc
           )
        BEGIN
            PRINT N'Lưu ý: chưa có kết quả xét cảnh báo của học kỳ liền trước ('
                  + @MaHKTruoc
                  + N'). Mức cảnh báo kỳ trước được coi là 0.';
        END;

        -- Bang tam luu ket qua tinh toan.
        CREATE TABLE #KQ
        (
            MaSV VARCHAR(10) PRIMARY KEY,
            GPAHK DECIMAL(3,2) NULL,
            GPATL DECIMAL(3,2) NULL,
            SoTCNo INT NOT NULL,
            MucTruoc TINYINT NOT NULL,
            ViPham BIT NULL
        );

        -- Tinh GPA, tin chi no va muc canh bao ky truoc.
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

            -- GPA hoc ky: chi tinh khi sinh vien co diem trong hoc ky.
            CASE
                WHEN g.CoDiemHK > 0
                THEN dbo.fn_GPAHocKy(sv.MaSV, @MaHK)
                ELSE NULL
            END AS GPAHK,

            -- GPA tich luy: chi tinh khi sinh vien co diem.
            CASE
                WHEN g.CoDiemTL > 0
                THEN dbo.fn_GPATichLuy(sv.MaSV)
                ELSE NULL
            END AS GPATL,

            ISNULL(no.TongNo, 0) AS SoTCNo,

            ISNULL(cbt.MucCanhBao, 0) AS MucTruoc

        FROM dbo.SinhVien AS sv

        -- Tinh tong tin chi cua cac mon truot chua hoc lai dat.
        OUTER APPLY
        (
            SELECT SUM(t.SoTinChi) AS TongNo
            FROM
            (
                SELECT DISTINCT
                    mh.MaMon,
                    mh.SoTinChi
                FROM dbo.DangKy AS dk
                INNER JOIN dbo.LopHocPhan AS lhp
                    ON lhp.MaLHP = dk.MaLHP
                INNER JOIN dbo.HocKy AS hk
                    ON hk.MaHK = lhp.MaHK
                INNER JOIN dbo.Diem AS d
                    ON d.MaDK = dk.MaDK
                INNER JOIN dbo.MonHoc AS mh
                    ON mh.MaMon = lhp.MaMon
                WHERE dk.MaSV = sv.MaSV
                  AND dk.TrangThai = 'DaDangKy'
                  AND hk.NgayBatDau <= @NgayBD
                  AND d.KetQua = 'Truot'

                  -- Neu da co lan hoc dat truoc hoac trong hoc ky dang xet,
                  -- mon hoc do khong con duoc tinh la tin chi no.
                  AND NOT EXISTS
                  (
                      SELECT 1
                      FROM dbo.DangKy AS dk2
                      INNER JOIN dbo.LopHocPhan AS lhp2
                          ON lhp2.MaLHP = dk2.MaLHP
                      INNER JOIN dbo.HocKy AS hk2
                          ON hk2.MaHK = lhp2.MaHK
                      INNER JOIN dbo.Diem AS d2
                          ON d2.MaDK = dk2.MaDK
                      WHERE dk2.MaSV = sv.MaSV
                        AND dk2.TrangThai = 'DaDangKy'
                        AND lhp2.MaMon = mh.MaMon
                        AND hk2.NgayBatDau <= @NgayBD
                        AND d2.KetQua = 'Dat'
                  )
            ) AS t
        ) AS no

        -- Kiem tra sinh vien co diem trong hoc ky va toan bo qua trinh.
        OUTER APPLY
        (
            SELECT
                SUM
                (
                    CASE
                        WHEN lhp.MaHK = @MaHK THEN 1
                        ELSE 0
                    END
                ) AS CoDiemHK,
                COUNT(*) AS CoDiemTL
            FROM dbo.DangKy AS dk
            INNER JOIN dbo.LopHocPhan AS lhp
                ON lhp.MaLHP = dk.MaLHP
            INNER JOIN dbo.Diem AS d
                ON d.MaDK = dk.MaDK
            WHERE dk.MaSV = sv.MaSV
              AND dk.TrangThai = 'DaDangKy'
              AND d.KetQua IS NOT NULL
        ) AS g

        -- Lay muc canh bao cua hoc ky lien truoc.
        OUTER APPLY
        (
            SELECT MucCanhBao
            FROM dbo.CanhBaoHocVu
            WHERE MaSV = sv.MaSV
              AND MaHK = @MaHKTruoc
        ) AS cbt

        WHERE sv.TrangThai = 'DangHoc';


        -- Xac dinh sinh vien co vi pham dieu kien canh bao muc 1 hay khong.
        -- GPA NULL duoc hieu la chua co du lieu de danh gia GPA.
        UPDATE #KQ
        SET ViPham =
            CASE
                WHEN (GPAHK IS NOT NULL AND GPAHK < 1.0)
                  OR (GPATL IS NOT NULL AND GPATL < 2.0)
                  OR SoTCNo > 10
                THEN 1
                ELSE 0
            END;


        -- Luu ket qua vao bang CanhBaoHocVu.
        BEGIN TRANSACTION;

            -- Xoa ket qua cu de co the xet lai hoc ky.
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

                -- Xac dinh muc canh bao theo hoc ky lien truoc.
                CASE
                    WHEN k.ViPham = 0 THEN 0
                    WHEN k.MucTruoc = 0 THEN 1
                    WHEN k.MucTruoc = 1 THEN 2
                    ELSE 3
                END AS MucCanhBao,

                -- Ghi ro ly do canh bao.
                CASE
                    WHEN k.ViPham = 0
                    THEN N'Không vi phạm điều kiện cảnh báo'

                    ELSE CONCAT
                    (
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
                            THEN N'Tín chỉ nợ '
                                 + CONVERT(NVARCHAR(10), k.SoTCNo)
                                 + N' > 10; '
                            ELSE N''
                        END,

                        N'Mức kỳ trước = ',
                        k.MucTruoc
                    )
                END AS LyDo

            FROM #KQ AS k;

        COMMIT TRANSACTION;

        -- Thong ke so sinh vien theo tung muc canh bao.
        SELECT
            MucCanhBao,
            COUNT(*) AS SoSinhVien
        FROM dbo.CanhBaoHocVu
        WHERE MaHK = @MaHK
        GROUP BY MucCanhBao
        ORDER BY MucCanhBao;

    END TRY

    BEGIN CATCH

        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH;
END;
GO


-- =====================================================================
-- 4. VIEW BANG DIEM RIENG CUA SINH VIEN
-- Database user phai trung voi MaSV.
-- Vi du: user SV001 chi xem duoc bang diem cua SV001.
-- Nguon du lieu: vw_BangDiemSinhVien cua TV4.
-- =====================================================================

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


-- =====================================================================
-- 5. VIEW GPA RIENG CUA SINH VIEN
-- Database user phai trung voi MaSV.
-- Vi du: user SV001 chi xem duoc GPA cua SV001.
-- Nguon du lieu: vw_GPASinhVien cua TV4.
-- =====================================================================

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


-- =====================================================================
-- 6. PHAN QUYEN CHO ROLE SINH VIEN
--
-- Thu hoi quyen SELECT cu tren cac view goc neu da tung cap.
-- Chi cap SELECT tren hai view rieng:
--   dbo.vw_SV_BangDiem
--   dbo.vw_SV_GPA
--
-- Khong cap GRANT tren view goc.
-- =====================================================================

IF DATABASE_PRINCIPAL_ID(N'role_SinhVien') IS NOT NULL
BEGIN

    -- Thu hoi quyen cu tren view lich hoc goc.
    REVOKE SELECT ON OBJECT::dbo.vw_LichHocSinhVien
    FROM role_SinhVien;

    -- Thu hoi quyen cu tren cac view diem va GPA goc cua TV4.
    REVOKE SELECT ON OBJECT::dbo.vw_BangDiemSinhVien
    FROM role_SinhVien;

    REVOKE SELECT ON OBJECT::dbo.vw_GPASinhVien
    FROM role_SinhVien;

    -- Chi cap quyen xem hai view rieng cua sinh vien.
    GRANT SELECT ON OBJECT::dbo.vw_SV_BangDiem
    TO role_SinhVien;

    GRANT SELECT ON OBJECT::dbo.vw_SV_GPA
    TO role_SinhVien;

END;
GO


-- =====================================================================
-- KET THUC FILE 05_objects_canhbao.sql
-- =====================================================================
