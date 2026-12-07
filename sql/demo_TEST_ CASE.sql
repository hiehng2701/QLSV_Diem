-- DEMO: TEST CASE THAT BAI (bi chan)

-- Test 1: Them sinh vien trung MaSV (phai bao loi)
EXEC dbo.sp_ThemSinhVien
    @MaSV        = 'SV999',
    @HoTen       = N'Nguyễn Văn Trùng',
    @NgaySinh    = '2004-02-02',
    @GioiTinh    = N'Nam',
    @Email       = 'sv999b@student.example.edu.vn',
    @SoDienThoai = '0912345679',
    @DiaChi      = N'Hà Nội',
    @MaLop       = 'L01';
GO

-- Test 2: Them sinh vien voi MaLop khong ton tai (phai bao loi)
EXEC dbo.sp_ThemSinhVien
    @MaSV        = 'SV998',
    @HoTen       = N'Nguyễn Văn Sai Lớp',
    @NgaySinh    = '2004-03-03',
    @GioiTinh    = N'Nam',
    @Email       = 'sv998@student.example.edu.vn',
    @SoDienThoai = '0912345680',
    @DiaChi      = N'Hà Nội',
    @MaLop       = 'L99';
GO

-- Test 3: Cap nhat trang thai DangHoc cho MaSV khong ton tai (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV000',
    @TrangThai = 'DangHoc';
GO

-- Test 4: Cap nhat trang thai BaoLuu cho MaSV khong ton tai (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV000',
    @TrangThai = 'BaoLuu';
GO

-- Test 5: Cap nhat trang thai ThoiHoc cho MaSV khong ton tai (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV000',
    @TrangThai = 'ThoiHoc';
GO

-- Test 6: Cap nhat trang thai TotNghiep cho MaSV khong ton tai (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV000',
    @TrangThai = 'TotNghiep';
GO

-- Test 7: Cap nhat trang thai khong hop le (phai bao loi)
EXEC dbo.sp_CapNhatTrangThaiSV
    @MaSV      = 'SV999',
    @TrangThai = 'NghiHoc';
GO