--  02_data_hoso.sql
-- Ho so & Chuong trinh dao tao
-- Noi dung: Nap du lieu mau theo thu tu phu thuoc (cha -> con)
-- Chay lai an toan: xoa du lieu theo thu tu con -> cha truoc khi nap

USE QLSV_Diem;
GO

-- Xoa du lieu cu theo thu tu con -> cha (tranh loi FK khi nap lai)
DELETE FROM dbo.SinhVien;
DELETE FROM dbo.GiangVien;
DELETE FROM dbo.Lop;
DELETE FROM dbo.MonTienQuyet;
DELETE FROM dbo.CTDT_MonHoc;
DELETE FROM dbo.MonHoc;
DELETE FROM dbo.CTDT;
DELETE FROM dbo.Nganh;
DELETE FROM dbo.Khoa;
GO

-- 1. Bang Khoa (toi thieu 3 dong)
INSERT INTO dbo.Khoa (MaKhoa, TenKhoa) VALUES
('K01', N'Công nghệ thông tin'),
('K02', N'Kinh tế'),
('K03', N'Ngôn ngữ');
GO

-- 2. Bang Nganh (toi thieu 5 dong, MaKhoa phai ton tai)
INSERT INTO dbo.Nganh (MaNganh, TenNganh, MaKhoa) VALUES
('N01', N'Công nghệ thông tin', 'K01'),
('N02', N'Trí tuệ nhân tạo', 'K01'),
('N03', N'Kế toán', 'K02'),
('N04', N'Quản trị kinh doanh', 'K02'),
('N05', N'Ngôn ngữ Anh', 'K03');
GO

-- 3. Bang CTDT (toi thieu 5 dong, MaNganh phai ton tai)
INSERT INTO dbo.CTDT
(MaCTDT, TenCTDT, MaNganh, KhoaTuyen, TongTinChi) VALUES
('CT01', N'CTĐT CNTT 2022', 'N01', 2022, 130),
('CT02', N'CTĐT AI 2022', 'N02', 2022, 130),
('CT03', N'CTĐT Kế toán 2022', 'N03', 2022, 125),
('CT04', N'CTĐT QTKD 2022', 'N04', 2022, 125),
('CT05', N'CTĐT Ngôn ngữ Anh 2022', 'N05', 2022, 125);
GO

-- 4. Bang MonHoc (toi thieu 20 dong, MaKhoa phai ton tai neu khong NULL)
-- Trong so mac dinh 0.10 + 0.30 + 0.60 = 1.00
INSERT INTO dbo.MonHoc (MaMon, TenMon, SoTinChi, MaKhoa) VALUES
('MH01', N'Nhập môn lập trình', 3, 'K01'),
('MH02', N'Cơ sở dữ liệu', 3, 'K01'),
('MH03', N'Cấu trúc dữ liệu và giải thuật', 4, 'K01'),
('MH04', N'Lập trình hướng đối tượng', 3, 'K01'),
('MH05', N'Mạng máy tính', 3, 'K01'),
('MH06', N'Hệ điều hành', 3, 'K01'),
('MH07', N'Trí tuệ nhân tạo', 3, 'K01'),
('MH08', N'Học máy', 3, 'K01'),
('MH09', N'Khai phá dữ liệu', 3, 'K01'),
('MH10', N'Phát triển ứng dụng web', 3, 'K01'),
('MH11', N'Kinh tế vi mô', 3, 'K02'),
('MH12', N'Kinh tế vĩ mô', 3, 'K02'),
('MH13', N'Nguyên lý kế toán', 3, 'K02'),
('MH14', N'Kế toán tài chính', 3, 'K02'),
('MH15', N'Quản trị học', 3, 'K02'),
('MH16', N'Marketing căn bản', 3, 'K02'),
('MH17', N'Ngữ pháp tiếng Anh', 3, 'K03'),
('MH18', N'Nghe nói tiếng Anh', 3, 'K03'),
('MH19', N'Đọc hiểu tiếng Anh', 3, 'K03'),
('MH20', N'Viết luận tiếng Anh', 3, 'K03');
GO

-- 5. Bang CTDT_MonHoc (gan mon vao chuong trinh dao tao)
INSERT INTO dbo.CTDT_MonHoc (MaCTDT, MaMon, HocKyDuKien, BatBuoc) VALUES
('CT01', 'MH01', 1, 1),
('CT01', 'MH02', 2, 1),
('CT01', 'MH03', 2, 1),
('CT01', 'MH04', 3, 1),
('CT01', 'MH05', 4, 1),
('CT01', 'MH06', 4, 1),
('CT01', 'MH10', 5, 1),
('CT02', 'MH01', 1, 1),
('CT02', 'MH02', 2, 1),
('CT02', 'MH07', 3, 1),
('CT02', 'MH08', 4, 1),
('CT02', 'MH09', 5, 1),
('CT03', 'MH13', 1, 1),
('CT03', 'MH14', 2, 1),
('CT03', 'MH11', 3, 1),
('CT04', 'MH15', 1, 1),
('CT04', 'MH16', 2, 1),
('CT04', 'MH12', 3, 1),
('CT05', 'MH17', 1, 1),
('CT05', 'MH18', 2, 1),
('CT05', 'MH19', 3, 1),
('CT05', 'MH20', 4, 1);
GO

-- 6. Bang MonTienQuyet (chi dung ma mon da co; khong tu tien quyet chinh no)
INSERT INTO dbo.MonTienQuyet (MaMon, MaMonTienQuyet) VALUES
('MH02', 'MH01'),
('MH03', 'MH01'),
('MH04', 'MH01'),
('MH08', 'MH07'),
('MH09', 'MH08'),
('MH14', 'MH13');
GO

-- 7. Bang Lop (toi thieu 8 dong, MaNganh va MaCTDT phai hop le)
INSERT INTO dbo.Lop (MaLop, TenLop, MaNganh, MaCTDT, NienKhoa) VALUES
('L01', N'CNTT K22A', 'N01', 'CT01', '2022-2026'),
('L02', N'CNTT K22B', 'N01', 'CT01', '2022-2026'),
('L03', N'AI K22A', 'N02', 'CT02', '2022-2026'),
('L04', N'KT K22A', 'N03', 'CT03', '2022-2026'),
('L05', N'QTKD K22A', 'N04', 'CT04', '2022-2026'),
('L06', N'NNA K22A', 'N05', 'CT05', '2022-2026'),
('L07', N'CNTT K23A', 'N01', 'CT01', '2023-2027'),
('L08', N'AI K23A', 'N02', 'CT02', '2023-2027');
GO

-- 8. Bang SinhVien (toi thieu 50 dong, MaLop phai ton tai)
-- Sinh tu dong ma SV001..SV050, chia deu vao 8 lop L01..L08
WITH N AS (
    SELECT 1 AS n
    UNION ALL
    SELECT n + 1 FROM N WHERE n < 50
)
INSERT INTO dbo.SinhVien
(MaSV, HoTen, NgaySinh, GioiTinh, Email, SoDienThoai, DiaChi, MaLop)
SELECT
    'SV' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3),
    N'Sinh viên ' + CAST(n AS NVARCHAR(3)),
    DATEADD(DAY, n, CONVERT(DATE, '20040101')),
    CASE WHEN n % 2 = 0 THEN N'Nam' ELSE N'Nữ' END,
    'sv' + CAST(n AS VARCHAR(3)) + '@student.example.edu.vn',
    '09' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
    N'Hà Nội',
    'L' + RIGHT('0' + CAST(((n - 1) % 8) + 1 AS VARCHAR(2)), 2)
FROM N
OPTION (MAXRECURSION 100);
GO

-- 9. Bang GiangVien (toi thieu 8 dong, MaKhoa phai ton tai neu co)
INSERT INTO dbo.GiangVien (MaGV, HoTen, Email, MaKhoa) VALUES
('GV01', N'Nguyễn Văn An', 'gv01@university.example.edu.vn', 'K01'),
('GV02', N'Trần Thị Bình', 'gv02@university.example.edu.vn', 'K01'),
('GV03', N'Lê Văn Cường', 'gv03@university.example.edu.vn', 'K01'),
('GV04', N'Phạm Thị Dung', 'gv04@university.example.edu.vn', 'K02'),
('GV05', N'Hoàng Văn Nam', 'gv05@university.example.edu.vn', 'K02'),
('GV06', N'Đỗ Thị Mai', 'gv06@university.example.edu.vn', 'K02'),
('GV07', N'Vũ Văn Hùng', 'gv07@university.example.edu.vn', 'K03'),
('GV08', N'Bùi Thị Lan', 'gv08@university.example.edu.vn', 'K03');
GO

-- KIEM TRA SO LUONG VA TINH TOAN VEN

-- Dem so dong tung bang
SELECT 'Khoa' AS Bang, COUNT(*) AS SoDong FROM dbo.Khoa
UNION ALL SELECT 'Nganh', COUNT(*) FROM dbo.Nganh
UNION ALL SELECT 'CTDT', COUNT(*) FROM dbo.CTDT
UNION ALL SELECT 'MonHoc', COUNT(*) FROM dbo.MonHoc
UNION ALL SELECT 'CTDT_MonHoc', COUNT(*) FROM dbo.CTDT_MonHoc
UNION ALL SELECT 'MonTienQuyet', COUNT(*) FROM dbo.MonTienQuyet
UNION ALL SELECT 'Lop', COUNT(*) FROM dbo.Lop
UNION ALL SELECT 'SinhVien', COUNT(*) FROM dbo.SinhVien
UNION ALL SELECT 'GiangVien', COUNT(*) FROM dbo.GiangVien;
GO

-- Tim sinh vien co MaLop khong hop le (ket qua dung phai la 0 dong)
SELECT sv.*
FROM dbo.SinhVien sv
LEFT JOIN dbo.Lop l ON sv.MaLop = l.MaLop
WHERE l.MaLop IS NULL;
GO