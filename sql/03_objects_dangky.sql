USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.trg_DangKy_ChanNgoaiThoiGian', N'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_DangKy_ChanNgoaiThoiGian;
GO

CREATE OR ALTER TRIGGER dbo.trg_DangKy_CapNhatSiSo
ON dbo.DangKy
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH LopBiAnhHuong AS (
        SELECT MaLHP FROM inserted
        UNION
        SELECT MaLHP FROM deleted
    )
    UPDATE l
    SET SiSoHienTai = (
        SELECT COUNT(*)
        FROM dbo.DangKy d
        WHERE d.MaLHP = l.MaLHP
          AND d.TrangThai = 'DaDangKy'
    )
    FROM dbo.LopHocPhan l
    INNER JOIN LopBiAnhHuong a ON a.MaLHP = l.MaLHP;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DangKyMonHoc
    @MaSV VARCHAR(10),
    @MaLHP VARCHAR(15)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE
        @MaHK VARCHAR(10),
        @MaMon VARCHAR(10),
        @Thu INT,
        @Tiet INT,
        @SoTiet INT,
        @SiSoToiDa INT,
        @SiSoHT INT,
        @TinChi INT,
        @MaDK INT,
        @Hien INT,
        @Khac NVARCHAR(50),
        @Msg NVARCHAR(400);

    BEGIN TRY
        BEGIN TRAN;

        -- 1. Sinh vien phai ton tai va dang hoc.
        IF NOT EXISTS (
            SELECT 1 FROM dbo.SinhVien WHERE MaSV = @MaSV
        )
            THROW 50001, N'Sinh viên không tồn tại.', 1;

        IF NOT EXISTS (
            SELECT 1
            FROM dbo.SinhVien
            WHERE MaSV = @MaSV AND TrangThai = 'DangHoc'
        )
            THROW 50002, N'Sinh viên không ở trạng thái đang học.', 1;

        -- Khoa dong lop hoc phan khi doc si so de tranh vuot suc chua.
        SELECT
            @MaHK = l.MaHK,
            @MaMon = l.MaMon,
            @Thu = l.Thu,
            @Tiet = l.TietBatDau,
            @SoTiet = l.SoTiet,
            @SiSoToiDa = l.SiSoToiDa,
            @SiSoHT = l.SiSoHienTai,
            @TinChi = m.SoTinChi
        FROM dbo.LopHocPhan l WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.MonHoc m ON m.MaMon = l.MaMon
        WHERE l.MaLHP = @MaLHP;

        IF @@ROWCOUNT = 0
            THROW 50003, N'Lớp học phần không tồn tại.', 1;

        -- 2. Lop phai con cho.
        IF @SiSoHT >= @SiSoToiDa
            THROW 50004, N'Lớp học phần đã đủ sĩ số.', 1;

        -- 3. Khong duoc dang ky trung lop hoac trung mon trong cung hoc ky.
        IF EXISTS (
            SELECT 1
            FROM dbo.DangKy
            WHERE MaSV = @MaSV
              AND MaLHP = @MaLHP
              AND TrangThai = 'DaDangKy'
        )
            THROW 50005, N'Sinh viên đã đăng ký lớp học phần này.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.DangKy dk
            INNER JOIN dbo.LopHocPhan l ON l.MaLHP = dk.MaLHP
            WHERE dk.MaSV = @MaSV
              AND dk.TrangThai = 'DaDangKy'
              AND l.MaMon = @MaMon
              AND l.MaHK = @MaHK
        )
            THROW 50006, N'Sinh viên đã đăng ký môn này ở lớp khác trong học kỳ.', 1;

        -- 4. Phai dat tat ca mon tien quyet.
        SET @Khac = NULL;

        SELECT TOP (1) @Khac = mt.MaMonTienQuyet
        FROM dbo.MonTienQuyet mt
        WHERE mt.MaMon = @MaMon
          AND NOT EXISTS (
              SELECT 1
              FROM dbo.DangKy dk
              INNER JOIN dbo.LopHocPhan lp ON lp.MaLHP = dk.MaLHP
              INNER JOIN dbo.Diem d ON d.MaDK = dk.MaDK
              WHERE dk.MaSV = @MaSV
                AND dk.TrangThai = 'DaDangKy'
                AND lp.MaMon = mt.MaMonTienQuyet
                AND d.KetQua = 'Dat'
          );

        IF @Khac IS NOT NULL
        BEGIN
            SET @Msg = CONCAT(N'Chưa đạt môn tiên quyết: ', @Khac, N'.');
            THROW 50007, @Msg, 1;
        END;

        -- 5. Khong duoc trung lich trong cung hoc ky.
        SET @Khac = NULL;

        SELECT TOP (1) @Khac = l2.MaLHP
        FROM dbo.DangKy dk
        INNER JOIN dbo.LopHocPhan l2 ON l2.MaLHP = dk.MaLHP
        WHERE dk.MaSV = @MaSV
          AND dk.TrangThai = 'DaDangKy'
          AND l2.MaHK = @MaHK
          AND l2.Thu = @Thu
          AND @Tiet < l2.TietBatDau + l2.SoTiet
          AND l2.TietBatDau < @Tiet + @SoTiet;

        IF @Khac IS NOT NULL
        BEGIN
            SET @Msg = CONCAT(N'Trùng lịch với lớp học phần ', @Khac, N'.');
            THROW 50008, @Msg, 1;
        END;

        -- 6. Tong tin chi sau dang ky khong duoc vuot 25.
        SET @Hien = ISNULL(dbo.fn_TongTinChiDangKy(@MaSV, @MaHK), 0);

        IF @Hien + @TinChi > 25
        BEGIN
            SET @Msg = CONCAT(
                N'Vượt 25 tín chỉ/kỳ (đang có ',
                @Hien,
                N', môn này ',
                @TinChi,
                N').'
            );
            THROW 50009, @Msg, 1;
        END;

        -- Neu da huy truoc do thi kich hoat lai dong cu; UNIQUE (MaSV, MaLHP) duoc giu.
        IF EXISTS (
            SELECT 1
            FROM dbo.DangKy
            WHERE MaSV = @MaSV
              AND MaLHP = @MaLHP
              AND TrangThai = 'DaHuy'
        )
        BEGIN
            UPDATE dbo.DangKy
            SET TrangThai = 'DaDangKy',
                NgayDangKy = GETDATE()
            WHERE MaSV = @MaSV
              AND MaLHP = @MaLHP;

            SELECT @MaDK = MaDK
            FROM dbo.DangKy
            WHERE MaSV = @MaSV AND MaLHP = @MaLHP;
        END
        ELSE
        BEGIN
            INSERT INTO dbo.DangKy (MaSV, MaLHP)
            VALUES (@MaSV, @MaLHP);

            SET @MaDK = CONVERT(INT, SCOPE_IDENTITY());
        END;

        -- SiSoHienTai chi do trigger trg_DangKy_CapNhatSiSo cap nhat.
        COMMIT TRAN;

        SELECT @MaDK AS MaDK, N'Đăng ký thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_HuyDangKy
    @MaDK INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRAN;

        IF NOT EXISTS (
            SELECT 1 FROM dbo.DangKy WHERE MaDK = @MaDK
        )
            THROW 50011, N'Mã đăng ký không tồn tại.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.DangKy
            WHERE MaDK = @MaDK AND TrangThai = 'DaHuy'
        )
            THROW 50012, N'Đăng ký này đã được hủy trước đó.', 1;

        IF EXISTS (
            SELECT 1
            FROM dbo.Diem
            WHERE MaDK = @MaDK
              AND (DiemCC IS NOT NULL OR DiemGK IS NOT NULL OR DiemCK IS NOT NULL)
        )
            THROW 50013, N'Đã có điểm, không thể hủy đăng ký.', 1;

        UPDATE dbo.DangKy
        SET TrangThai = 'DaHuy'
        WHERE MaDK = @MaDK;

        -- Khong tu giam si so; trigger tu cap nhat sau UPDATE.
        COMMIT TRAN;

        SELECT N'Hủy đăng ký thành công.' AS ThongBao;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRAN;
        THROW;
    END CATCH;
END;
GO
