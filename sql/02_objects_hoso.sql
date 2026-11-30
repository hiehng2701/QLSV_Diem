--  03_view_procedures_hoso.sql
--  Ho so & Chuong trinh dao tao
-- Noi dung: View + 2 stored procedure + test case
-- Chay lai an toan: dung CREATE OR ALTER

USE QLSV_Diem;
GO

-- PHAN 1: VIEW vw_ThongTinSinhVien
-- Muc tieu: xem thong tin sinh vien kem lop, nganh va khoa
-- Quan he noi: SinhVien -> Lop -> Nganh -> Khoa

CREATE OR ALTER VIEW dbo.vw_ThongTinSinhVien
AS
SELECT
    sv.MaSV,
    sv.HoTen,
    sv.NgaySinh,
    sv.GioiTinh,
    sv.Email,
    sv.SoDienThoai,
    sv.DiaChi,
    sv.TrangThai,
    l.MaLop,
    l.TenLop,
    n.MaNganh,
    n.TenNganh,
    k.MaKhoa,
    k.TenKhoa
FROM dbo.SinhVien AS sv
INNER JOIN dbo.Lop AS l
    ON sv.MaLop = l.MaLop
LEFT JOIN dbo.Nganh AS n
    ON l.MaNganh = n.MaNganh
LEFT JOIN dbo.Khoa AS k
    ON n.MaKhoa = k.MaKhoa;
GO

-- Kiem tra view: xem 20 dong dau
SELECT TOP (20) *
FROM dbo.vw_ThongTinSinhVien
ORDER BY MaSV;
GO

-- PHAN 2: PROCEDURE sp_ThemSinhVien
-- Muc tieu: them 1 sinh vien moi, kiem tra du lieu dau vao
-- Tham so: ma SV, ho ten, ngay sinh, gioi tinh, email, sdt, dia chi, ma lop
-- Kiem tra: MaSV chua ton tai, MaLop phai ton tai, email khong trung

CREATE OR ALTER PROCEDURE dbo.sp_ThemSinhVien
    @MaSV       VARCHAR(10),
    @HoTen      NVARCHAR(100),
    @NgaySinh   DATE,
    @GioiTinh   NVARCHAR(3)  = NULL,
    @Email      VARCHAR(100) = NULL,
    @SoDienThoai VARCHAR(15) = NULL,
    @DiaChi     NVARCHAR(200) = NULL,
    @MaLop      VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiem tra MaSV da ton tai chua
    IF EXISTS (SELECT 1 FROM dbo.SinhVien WHERE MaSV = @MaSV)
    BEGIN
        RAISERROR(N'Mã sinh viên đã tồn tại', 16, 1);
        RETURN;
    END;

    -- Kiem tra MaLop co ton tai khong
    IF NOT EXISTS (SELECT 1 FROM dbo.Lop WHERE MaLop = @MaLop)
    BEGIN
        RAISERROR(N'Mã lớp không tồn tại', 16, 1);
        RETURN;
    END;

    -- Kiem tra Email trung (neu co nhap)
    IF @Email IS NOT NULL
       AND EXISTS (SELECT 1 FROM dbo.SinhVien WHERE Email = @Email)
    BEGIN
        RAISERROR(N'Email đã được sử dụng', 16, 1);
        RETURN;
    END;

    -- Them sinh vien moi
    INSERT INTO dbo.SinhVien
    (MaSV, HoTen, NgaySinh, GioiTinh, Email, SoDienThoai, DiaChi, MaLop)
    VALUES
    (@MaSV, @HoTen, @NgaySinh, @GioiTinh, @Email, @SoDienThoai, @DiaChi, @MaLop);

    PRINT N'Thêm sinh viên thành công';
END;
GO

-- PHAN 3: PROCEDURE sp_CapNhatTrangThaiSV
-- Muc tieu: cap nhat trang thai sinh vien
-- Trang thai hop le: DangHoc, BaoLuu, ThoiHoc, TotNghiep
-- Kiem tra: MaSV phai ton tai, trang thai phai hop le

CREATE OR ALTER PROCEDURE dbo.sp_CapNhatTrangThaiSV
    @MaSV       VARCHAR(10),
    @TrangThai  VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;

    -- Kiem tra MaSV co ton tai khong
    IF NOT EXISTS (SELECT 1 FROM dbo.SinhVien WHERE MaSV = @MaSV)
    BEGIN
        RAISERROR(N'Không tìm thấy sinh viên', 16, 1);
        RETURN;
    END;

    -- Kiem tra trang thai hop le
    IF @TrangThai NOT IN ('DangHoc', 'BaoLuu', 'ThoiHoc', 'TotNghiep')
    BEGIN
        RAISERROR(N'Trạng thái không hợp lệ', 16, 1);
        RETURN;
    END;

    -- Cap nhat trang thai
    UPDATE dbo.SinhVien
    SET TrangThai = @TrangThai
    WHERE MaSV = @MaSV;

    PRINT N'Cập nhật trạng thái thành công';
END;
GO

-- PHAN 4: TEST CASE THANH CONG

-- Test 1: Them sinh vien hop le
EXEC dbo.sp_ThemSinhVien
    @MaSV       = 'SV999',
    @HoTen      = N'Nguyễn Văn Test',
    @NgaySinh   = '2004-01-01',
    @GioiTinh   = N'Nam',
    @Email      = 'sv999@student.example.edu.vn',
    @SoDienThoai = '0912345678',
    @DiaChi     = N'Hà Nội',
    @MaLop      = 'L01';
GO

-- Kiem tra ket qua them
SELECT * FROM dbo.SinhVien WHERE MaSV = 'SV999';
GO

-- Test 2: Cap nhat trang thai hop le
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV999',
    @TrangThai = 'BaoLuu';
GO

-- Kiem tra ket qua cap nhat
SELECT MaSV, HoTen, TrangThai FROM dbo.SinhVien WHERE MaSV = 'SV999';
GO

-- PHAN 5: TEST CASE THAT BAI (bi chan)

-- Test 3: Them sinh vien trung MaSV (phai bao loi)
EXEC dbo.sp_ThemSinhVien
    @MaSV       = 'SV999',
    @HoTen      = N'Nguyễn Văn Trùng',
    @NgaySinh   = '2004-02-02',
    @GioiTinh   = N'Nam',
    @Email      = 'sv999b@student.example.edu.vn',
    @SoDienThoai = '0912345679',
    @DiaChi     = N'Hà Nội',
    @MaLop      = 'L01';
GO

-- Test 4: Them sinh vien voi MaLop khong ton tai (phai bao loi)
EXEC dbo.sp_ThemSinhVien
    @MaSV       = 'SV998',
    @HoTen      = N'Nguyễn Văn Sai Lớp',
    @NgaySinh   = '2004-03-03',
    @GioiTinh   = N'Nam',
    @Email      = 'sv998@student.example.edu.vn',
    @SoDienThoai = '0912345680',
    @DiaChi     = N'Hà Nội',
    @MaLop      = 'L99';
GO

-- Test 5: Cap nhat trang thai khong hop le (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV999',
    @TrangThai = 'NghiHoc';
GO

-- Test 6: Cap nhat trang thai cho MaSV khong ton tai (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV000',
    @TrangThai = 'BaoLuu';
GO

-- PHAN 6: DON DEP DU LIEU TEST (tuy chon)
-- Xoa sinh vien test de khong anh huong du lieu that
DELETE FROM dbo.SinhVien WHERE MaSV IN ('SV999', 'SV998');
GO
