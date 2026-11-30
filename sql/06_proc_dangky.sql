-- =====================================================================
-- 06_proc_dangky.sql  |  TV3: trigger + sp_DangKyMonHoc + sp_HuyDangKy
-- Chay SAU function cua TV4/TV5 (fn_TongTinChiDangKy) va bang Diem.
-- Ma loi: 50001..50010 (de nhom bat loi theo so neu can)
-- =====================================================================
USE QLSV_Diem;
GO

-- ---------------------------------------------------------------------
-- Trigger 1: tu cap nhat SiSoHienTai = so dong DaDangKy (dem lai => khong lech so)
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DangKy_CapNhatSiSo
ON dbo.DangKy
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE l
    SET SiSoHienTai = (SELECT COUNT(*) FROM dbo.DangKy d
                       WHERE d.MaLHP = l.MaLHP AND d.TrangThai = 'DaDangKy')
    FROM dbo.LopHocPhan l
    WHERE l.MaLHP IN (SELECT MaLHP FROM inserted UNION SELECT MaLHP FROM deleted);
END;
GO

-- ---------------------------------------------------------------------
-- Trigger 2: chan dang ky ngoai thoi gian hoc ky
-- Bo qua khi script sinh du lieu mau chay:
--   EXEC sp_set_session_context N'BoQuaThoiGian', 1;
-- ---------------------------------------------------------------------
CREATE OR ALTER TRIGGER dbo.trg_DangKy_ChanNgoaiThoiGian
ON dbo.DangKy
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF TRY_CAST(SESSION_CONTEXT(N'BoQuaThoiGian') AS INT) = 1 RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        LEFT JOIN deleted d ON d.MaDK = i.MaDK
        JOIN dbo.LopHocPhan l ON l.MaLHP = i.MaLHP
        JOIN dbo.HocKy h      ON h.MaHK  = l.MaHK
        WHERE i.TrangThai = 'DaDangKy'
          AND (d.MaDK IS NULL OR d.TrangThai <> 'DaDangKy')          -- dang ky moi / dang ky lai
          AND CAST(GETDATE() AS DATE) NOT BETWEEN h.NgayBatDau AND h.NgayKetThuc)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW 50010, N'Ngoài thời gian học kỳ, không được đăng ký.', 1;
    END
END;
GO

-- ---------------------------------------------------------------------
-- sp_DangKyMonHoc: 6 kiem tra theo dung thu tu de bai
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_DangKyMonHoc
    @MaSV  VARCHAR(10),
    @MaLHP VARCHAR(15)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @MaHK VARCHAR(10), @MaMon VARCHAR(10), @Thu INT, @Tiet INT, @SoTiet INT,
            @SiSoToiDa INT, @SiSoHT INT, @TinChi INT, @MaDK INT,
            @Hien INT, @Khac NVARCHAR(50), @Msg NVARCHAR(400);

    BEGIN TRY
        BEGIN TRAN;

        -- (1) Sinh vien ton tai va dang hoc
        IF NOT EXISTS (SELECT 1 FROM dbo.SinhVien WHERE MaSV = @MaSV)
            THROW 50001, N'Sinh viên không tồn tại.', 1;
        IF NOT EXISTS (SELECT 1 FROM dbo.SinhVien WHERE MaSV = @MaSV AND TrangThai = 'DangHoc')
            THROW 50002, N'Sinh viên không ở trạng thái đang học.', 1;

        -- Khoa dong lop hoc phan de 2 nguoi dang ky cung luc khong vuot si so
        SELECT @MaHK = l.MaHK, @MaMon = l.MaMon, @Thu = l.Thu, @Tiet = l.TietBatDau, @SoTiet = l.SoTiet,
               @SiSoToiDa = l.SiSoToiDa, @SiSoHT = l.SiSoHienTai, @TinChi = m.SoTinChi
        FROM dbo.LopHocPhan l WITH (UPDLOCK, HOLDLOCK)
        JOIN dbo.MonHoc m ON m.MaMon = l.MaMon
        WHERE l.MaLHP = @MaLHP;
        IF @@ROWCOUNT = 0
            THROW 50003, N'Lớp học phần không tồn tại.', 1;

        -- (2) Con cho
        IF @SiSoHT >= @SiSoToiDa
            THROW 50004, N'Lớp học phần đã đủ sĩ số.', 1;

        -- (3) Chua dang ky lop nay / mon nay trong ky
        IF EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaSV = @MaSV AND MaLHP = @MaLHP AND TrangThai = 'DaDangKy')
            THROW 50005, N'Sinh viên đã đăng ký lớp học phần này.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DangKy dk JOIN dbo.LopHocPhan l ON l.MaLHP = dk.MaLHP
                   WHERE dk.MaSV = @MaSV AND dk.TrangThai = 'DaDangKy'
                     AND l.MaMon = @MaMon AND l.MaHK = @MaHK)
            THROW 50006, N'Sinh viên đã đăng ký môn này (lớp khác) trong học kỳ.', 1;

        -- (4) Mon tien quyet phai Dat
        SELECT TOP 1 @Khac = mt.MaMonTienQuyet
        FROM dbo.MonTienQuyet mt
        WHERE mt.MaMon = @MaMon
          AND NOT EXISTS (SELECT 1
                          FROM dbo.DangKy dk
                          JOIN dbo.LopHocPhan lp ON lp.MaLHP = dk.MaLHP
                          JOIN dbo.Diem d        ON d.MaDK   = dk.MaDK
                          WHERE dk.MaSV = @MaSV AND dk.TrangThai = 'DaDangKy'
                            AND lp.MaMon = mt.MaMonTienQuyet AND d.KetQua = 'Dat');
        IF @Khac IS NOT NULL
        BEGIN
            SET @Msg = CONCAT(N'Chưa đạt môn tiên quyết: ', @Khac, N'.');
            THROW 50007, @Msg, 1;
        END

        -- (5) Khong trung lich (cung ky, cung thu, hai khoang tiet giao nhau)
        SET @Khac = NULL;
        SELECT TOP 1 @Khac = l2.MaLHP
        FROM dbo.DangKy dk
        JOIN dbo.LopHocPhan l2 ON l2.MaLHP = dk.MaLHP
        WHERE dk.MaSV = @MaSV AND dk.TrangThai = 'DaDangKy'
          AND l2.MaHK = @MaHK AND l2.Thu = @Thu
          AND @Tiet < l2.TietBatDau + l2.SoTiet
          AND l2.TietBatDau < @Tiet + @SoTiet;
        IF @Khac IS NOT NULL
        BEGIN
            SET @Msg = CONCAT(N'Trùng lịch với lớp học phần ', @Khac, N'.');
            THROW 50008, @Msg, 1;
        END

        -- (6) Tong tin chi trong ky <= 25 (ham cua TV5)
        SET @Hien = ISNULL(dbo.fn_TongTinChiDangKy(@MaSV, @MaHK), 0);
        IF @Hien + @TinChi > 25
        BEGIN
            SET @Msg = CONCAT(N'Vượt 25 tín chỉ/kỳ (đang có ', @Hien, N', môn này ', @TinChi, N').');
            THROW 50009, @Msg, 1;
        END

        -- Ghi nhan: dang ky lai neu truoc do da huy (UNIQUE MaSV+MaLHP nen khong INSERT trung)
        IF EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaSV = @MaSV AND MaLHP = @MaLHP AND TrangThai = 'DaHuy')
        BEGIN
            UPDATE dbo.DangKy SET TrangThai = 'DaDangKy', NgayDangKy = GETDATE()
            WHERE MaSV = @MaSV AND MaLHP = @MaLHP;
            SELECT @MaDK = MaDK FROM dbo.DangKy WHERE MaSV = @MaSV AND MaLHP = @MaLHP;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.DangKy (MaSV, MaLHP) VALUES (@MaSV, @MaLHP);
            SET @MaDK = SCOPE_IDENTITY();
        END

        COMMIT TRAN;
        SELECT @MaDK AS MaDK, N'Đăng ký thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO

-- ---------------------------------------------------------------------
-- sp_HuyDangKy: doi TrangThai = DaHuy; si so do trigger tu giam
-- ---------------------------------------------------------------------
CREATE OR ALTER PROCEDURE dbo.sp_HuyDangKy
    @MaDK INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    BEGIN TRY
        BEGIN TRAN;

        IF NOT EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaDK = @MaDK)
            THROW 50011, N'Mã đăng ký không tồn tại.', 1;
        IF EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaDK = @MaDK AND TrangThai = 'DaHuy')
            THROW 50012, N'Đăng ký này đã được hủy trước đó.', 1;
        IF EXISTS (SELECT 1 FROM dbo.Diem WHERE MaDK = @MaDK
                   AND (DiemCC IS NOT NULL OR DiemGK IS NOT NULL OR DiemCK IS NOT NULL))
            THROW 50013, N'Đã có điểm, không thể hủy đăng ký.', 1;

        UPDATE dbo.DangKy SET TrangThai = 'DaHuy' WHERE MaDK = @MaDK;

        COMMIT TRAN;
        SELECT N'Hủy đăng ký thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRAN;
        THROW;
    END CATCH
END;
GO
