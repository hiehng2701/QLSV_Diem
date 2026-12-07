-- master_all.sql (tu sinh boi build_master.sh, khong sua tay)
USE master;
GO
IF DB_ID(N'QLSV_Diem') IS NULL CREATE DATABASE QLSV_Diem;
GO
USE QLSV_Diem;
GO
DROP TABLE IF EXISTS dbo.CanhBaoHocVu, dbo.Diem, dbo.DangKy, dbo.LopHocPhan, dbo.HocKy,
    dbo.ThangDiem, dbo.SinhVien, dbo.Lop, dbo.GiangVien, dbo.CTDT_MonHoc,
    dbo.MonTienQuyet, dbo.MonHoc, dbo.CTDT, dbo.Nganh, dbo.Khoa;
GO

-- ===== 00_create_database.sql =====
USE master;
GO

IF DB_ID(N'QLSV_Diem') IS NULL
BEGIN
    CREATE DATABASE QLSV_Diem;
END
GO

USE QLSV_Diem;
GO

PRINT N'Database QLSV_Diem da san sang!';
GO
GO

-- ===== 01_tables_hoso.sql =====
-- FILE: 01_tables_hoso.sql
--  Ho so & Chuong trinh dao tao
-- Mon: He quan tri CSDL - SQL Server
-- Database: QLSV_Diem

-- PHAN 1: Khoi tao database
IF DB_ID(N'QLSV_Diem') IS NULL
BEGIN
    CREATE DATABASE QLSV_Diem;
END
GO

USE QLSV_Diem;
GO

-- PHAN 2: DROP theo thu tu nguoc (con -> cha)
-- Ly do: bang con tham chieu bang cha; DROP cha truoc se loi FK
-- Kiem tra ton tai bang OBJECT_ID de tranh loi khi chay lan dau

IF OBJECT_ID('dbo.SinhVien', 'U')      IS NOT NULL DROP TABLE dbo.SinhVien;
IF OBJECT_ID('dbo.GiangVien', 'U')     IS NOT NULL DROP TABLE dbo.GiangVien;
IF OBJECT_ID('dbo.Lop', 'U')           IS NOT NULL DROP TABLE dbo.Lop;
IF OBJECT_ID('dbo.MonTienQuyet', 'U')  IS NOT NULL DROP TABLE dbo.MonTienQuyet;
IF OBJECT_ID('dbo.CTDT_MonHoc', 'U')   IS NOT NULL DROP TABLE dbo.CTDT_MonHoc;
IF OBJECT_ID('dbo.MonHoc', 'U')        IS NOT NULL DROP TABLE dbo.MonHoc;
IF OBJECT_ID('dbo.CTDT', 'U')          IS NOT NULL DROP TABLE dbo.CTDT;
IF OBJECT_ID('dbo.Nganh', 'U')         IS NOT NULL DROP TABLE dbo.Nganh;
IF OBJECT_ID('dbo.Khoa', 'U')          IS NOT NULL DROP TABLE dbo.Khoa;
GO

-- PHAN 3: CREATE theo thu tu cha -> con

-- 1. Bang Khoa
-- PK (MaKhoa), UNIQUE (TenKhoa) - khong trung ten khoa

CREATE TABLE dbo.Khoa (
    MaKhoa   VARCHAR(10)  NOT NULL,
    TenKhoa  NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_Khoa PRIMARY KEY (MaKhoa),
    CONSTRAINT UQ_Khoa_TenKhoa UNIQUE (TenKhoa)
);
GO

-- 2. Bang Nganh
-- FK MaKhoa -> Khoa: moi nganh thuoc dung 1 khoa

CREATE TABLE dbo.Nganh (
    MaNganh  VARCHAR(10)  NOT NULL,
    TenNganh NVARCHAR(100) NOT NULL,
    MaKhoa   VARCHAR(10)  NOT NULL,
    CONSTRAINT PK_Nganh PRIMARY KEY (MaNganh),
    CONSTRAINT FK_Nganh_Khoa FOREIGN KEY (MaKhoa) REFERENCES dbo.Khoa(MaKhoa)
);
GO

-- 3. Bang CTDT
-- CHECK TongTinChi > 0: chuong trinh phai co tin chi duong

CREATE TABLE dbo.CTDT (
    MaCTDT     VARCHAR(10)  NOT NULL,
    TenCTDT    NVARCHAR(100) NOT NULL,
    MaNganh    VARCHAR(10)  NOT NULL,
    KhoaTuyen  INT          NOT NULL,
    TongTinChi INT          NOT NULL,
    CONSTRAINT PK_CTDT PRIMARY KEY (MaCTDT),
    CONSTRAINT FK_CTDT_Nganh FOREIGN KEY (MaNganh) REFERENCES dbo.Nganh(MaNganh),
    CONSTRAINT CK_CTDT_TongTinChi CHECK (TongTinChi > 0)
);
GO

-- 4. Bang MonHoc
-- DEFAULT trong so 0.10/0.30/0.60; CHECK tong = 1.00
-- CHECK SoTinChi BETWEEN 1 AND 6

CREATE TABLE dbo.MonHoc (
    MaMon     VARCHAR(10)  NOT NULL,
    TenMon    NVARCHAR(100) NOT NULL,
    SoTinChi  INT          NOT NULL,
    MaKhoa    VARCHAR(10)  NULL,
    TrongSoCC DECIMAL(3,2) NOT NULL CONSTRAINT DF_MonHoc_TrongSoCC DEFAULT 0.10,
    TrongSoGK DECIMAL(3,2) NOT NULL CONSTRAINT DF_MonHoc_TrongSoGK DEFAULT 0.30,
    TrongSoCK DECIMAL(3,2) NOT NULL CONSTRAINT DF_MonHoc_TrongSoCK DEFAULT 0.60,
    CONSTRAINT PK_MonHoc PRIMARY KEY (MaMon),
    CONSTRAINT FK_MonHoc_Khoa FOREIGN KEY (MaKhoa) REFERENCES dbo.Khoa(MaKhoa),
    CONSTRAINT CK_MonHoc_SoTinChi CHECK (SoTinChi BETWEEN 1 AND 6),
    CONSTRAINT CK_MonHoc_TrongSo CHECK (TrongSoCC + TrongSoGK + TrongSoCK = 1.00)
);
GO

-- 5. Bang CTDT_MonHoc
-- PK phuc hop (MaCTDT, MaMon); 2 FK; CHECK hoc ky 1..12

CREATE TABLE dbo.CTDT_MonHoc (
    MaCTDT      VARCHAR(10) NOT NULL,
    MaMon       VARCHAR(10) NOT NULL,
    HocKyDuKien INT         NULL,
    BatBuoc     BIT         NOT NULL CONSTRAINT DF_CTDT_MonHoc_BatBuoc DEFAULT 1,
    CONSTRAINT PK_CTDT_MonHoc PRIMARY KEY (MaCTDT, MaMon),
    CONSTRAINT FK_CTDT_MonHoc_CTDT  FOREIGN KEY (MaCTDT) REFERENCES dbo.CTDT(MaCTDT),
    CONSTRAINT FK_CTDT_MonHoc_MonHoc FOREIGN KEY (MaMon)  REFERENCES dbo.MonHoc(MaMon),
    CONSTRAINT CK_CTDT_MonHoc_HocKy CHECK (HocKyDuKien BETWEEN 1 AND 12)
);
GO

-- 6. Bang MonTienQuyet
-- Tu tham chieu MonHoc 2 lan; CHECK MaMon <> MaMonTienQuyet

CREATE TABLE dbo.MonTienQuyet (
    MaMon          VARCHAR(10) NOT NULL,
    MaMonTienQuyet VARCHAR(10) NOT NULL,
    CONSTRAINT PK_MonTienQuyet PRIMARY KEY (MaMon, MaMonTienQuyet),
    CONSTRAINT FK_MonTienQuyet_Mon          FOREIGN KEY (MaMon)          REFERENCES dbo.MonHoc(MaMon),
    CONSTRAINT FK_MonTienQuyet_MonTienQuyet FOREIGN KEY (MaMonTienQuyet) REFERENCES dbo.MonHoc(MaMon),
    CONSTRAINT CK_MonTienQuyet_KhacNhau CHECK (MaMon <> MaMonTienQuyet)
);
GO

-- 7. Bang Lop
-- FK Nganh + CTDT (cho phep NULL neu chua gan)

CREATE TABLE dbo.Lop (
    MaLop    VARCHAR(10) NOT NULL,
    TenLop   NVARCHAR(50) NOT NULL,
    MaNganh  VARCHAR(10) NULL,
    MaCTDT   VARCHAR(10) NULL,
    NienKhoa VARCHAR(9)  NULL,
    CONSTRAINT PK_Lop PRIMARY KEY (MaLop),
    CONSTRAINT FK_Lop_Nganh FOREIGN KEY (MaNganh) REFERENCES dbo.Nganh(MaNganh),
    CONSTRAINT FK_Lop_CTDT  FOREIGN KEY (MaCTDT)  REFERENCES dbo.CTDT(MaCTDT)
);
GO

-- 8. Bang SinhVien
-- UNIQUE Email; CHECK GioiTinh (Nam/Nu); CHECK TrangThai 4 gia tri

CREATE TABLE dbo.SinhVien (
    MaSV         VARCHAR(10)  NOT NULL,
    HoTen        NVARCHAR(100) NOT NULL,
    NgaySinh     DATE         NOT NULL,
    GioiTinh     NVARCHAR(3)  NULL,
    Email        VARCHAR(100) NULL,
    SoDienThoai  VARCHAR(15)  NULL,
    DiaChi       NVARCHAR(200) NULL,
    MaLop        VARCHAR(10)  NOT NULL,
    TrangThai    VARCHAR(20)  NOT NULL CONSTRAINT DF_SinhVien_TrangThai DEFAULT 'DangHoc',
    CONSTRAINT PK_SinhVien PRIMARY KEY (MaSV),
    CONSTRAINT FK_SinhVien_Lop FOREIGN KEY (MaLop) REFERENCES dbo.Lop(MaLop),
    CONSTRAINT UQ_SinhVien_Email UNIQUE (Email),
    CONSTRAINT CK_SinhVien_GioiTinh CHECK (GioiTinh IN (N'Nam', N'Nữ')),
    CONSTRAINT CK_SinhVien_TrangThai CHECK (TrangThai IN ('DangHoc', 'BaoLuu', 'ThoiHoc', 'TotNghiep'))
);
GO

-- 9. Bang GiangVien
-- UNIQUE Email; FK Khoa

CREATE TABLE dbo.GiangVien (
    MaGV   VARCHAR(10)  NOT NULL,
    HoTen  NVARCHAR(100) NOT NULL,
    Email  VARCHAR(100) NULL,
    MaKhoa VARCHAR(10)  NULL,
    CONSTRAINT PK_GiangVien PRIMARY KEY (MaGV),
    CONSTRAINT FK_GiangVien_Khoa FOREIGN KEY (MaKhoa) REFERENCES dbo.Khoa(MaKhoa),
    CONSTRAINT UQ_GiangVien_Email UNIQUE (Email)
);
GO

-- PHAN 4: KIEM TRA DU 9 BANG, COT, KHOA NGOAI

-- 4.1. Kiem tra du 9 bang

SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
  AND TABLE_NAME IN
      ('Khoa','Nganh','CTDT','MonHoc','CTDT_MonHoc',
       'MonTienQuyet','Lop','SinhVien','GiangVien')
ORDER BY TABLE_NAME;
GO

-- 4.2. Xem cot va kieu du lieu

SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE,
       CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN
      ('Khoa','Nganh','CTDT','MonHoc','CTDT_MonHoc',
       'MonTienQuyet','Lop','SinhVien','GiangVien')
ORDER BY TABLE_NAME, ORDINAL_POSITION;
GO

-- 4.3. Kiem tra khoa ngoai da tao dung

SELECT fk.name AS TenFK,
       tp.name AS BangCha,
       tr.name AS BangCon
FROM sys.foreign_keys fk
JOIN sys.tables tp ON fk.referenced_object_id = tp.object_id
JOIN sys.tables tr ON fk.parent_object_id     = tr.object_id
ORDER BY BangCon, TenFK;
GO

-- 4.4. Dem so bang da tao (ky vong = 9)

SELECT COUNT(*) AS SoBangDaTao
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
  AND TABLE_NAME IN
      ('Khoa','Nganh','CTDT','MonHoc','CTDT_MonHoc',
       'MonTienQuyet','Lop','SinhVien','GiangVien');
GO
GO

-- ===== 03_tables_dangky.sql =====
USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.HocKy', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.HocKy (
        MaHK VARCHAR(10) NOT NULL,
        TenHK NVARCHAR(50) NOT NULL,
        NamHoc VARCHAR(9) NULL,
        NgayBatDau DATE NOT NULL,
        NgayKetThuc DATE NOT NULL,
        CONSTRAINT PK_HocKy PRIMARY KEY (MaHK),
        CONSTRAINT CK_HocKy_NgayKetThuc CHECK (NgayKetThuc > NgayBatDau)
    );
END;
GO

IF OBJECT_ID(N'dbo.LopHocPhan', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.LopHocPhan (
        MaLHP VARCHAR(15) NOT NULL,
        MaMon VARCHAR(10) NOT NULL,
        MaHK VARCHAR(10) NOT NULL,
        MaGV VARCHAR(10) NULL,
        SiSoToiDa INT NOT NULL,
        SiSoHienTai INT NOT NULL
            CONSTRAINT DF_LopHocPhan_SiSoHienTai DEFAULT (0),
        Thu INT NULL,
        TietBatDau INT NULL,
        SoTiet INT NULL,
        Phong VARCHAR(20) NULL,
        CONSTRAINT PK_LopHocPhan PRIMARY KEY (MaLHP),
        CONSTRAINT FK_LopHocPhan_MonHoc
            FOREIGN KEY (MaMon) REFERENCES dbo.MonHoc(MaMon),
        CONSTRAINT FK_LopHocPhan_HocKy
            FOREIGN KEY (MaHK) REFERENCES dbo.HocKy(MaHK),
        CONSTRAINT FK_LopHocPhan_GiangVien
            FOREIGN KEY (MaGV) REFERENCES dbo.GiangVien(MaGV),
        CONSTRAINT CK_LopHocPhan_SiSoToiDa CHECK (SiSoToiDa > 0),
        CONSTRAINT CK_LopHocPhan_SiSoHienTai
            CHECK (SiSoHienTai >= 0 AND SiSoHienTai <= SiSoToiDa),
        CONSTRAINT CK_LopHocPhan_Thu CHECK (Thu IS NULL OR Thu BETWEEN 2 AND 8),
        CONSTRAINT CK_LopHocPhan_TietBatDau
            CHECK (TietBatDau IS NULL OR TietBatDau BETWEEN 1 AND 12),
        CONSTRAINT CK_LopHocPhan_SoTiet
            CHECK (SoTiet IS NULL OR SoTiet BETWEEN 1 AND 6)
    );
END;
GO

IF OBJECT_ID(N'dbo.DangKy', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.DangKy (
        MaDK INT IDENTITY(1,1) NOT NULL,
        MaSV VARCHAR(10) NOT NULL,
        MaLHP VARCHAR(15) NOT NULL,
        NgayDangKy DATETIME NOT NULL
            CONSTRAINT DF_DangKy_NgayDangKy DEFAULT (GETDATE()),
        TrangThai VARCHAR(20) NOT NULL
            CONSTRAINT DF_DangKy_TrangThai DEFAULT ('DaDangKy'),
        CONSTRAINT PK_DangKy PRIMARY KEY (MaDK),
        CONSTRAINT FK_DangKy_SinhVien
            FOREIGN KEY (MaSV) REFERENCES dbo.SinhVien(MaSV),
        CONSTRAINT FK_DangKy_LopHocPhan
            FOREIGN KEY (MaLHP) REFERENCES dbo.LopHocPhan(MaLHP),
        CONSTRAINT CK_DangKy_TrangThai
            CHECK (TrangThai IN ('DaDangKy', 'DaHuy')),
        CONSTRAINT UQ_DangKy_MaSV_MaLHP UNIQUE (MaSV, MaLHP)
    );
END;
GO

SELECT name AS TenBang
FROM sys.tables
WHERE name IN (N'HocKy', N'LopHocPhan', N'DangKy')
ORDER BY name;
GO

GO

-- ===== 04_tables_diem.sql =====
USE QLSV_Diem;
GO

USE QLSV_Diem;
GO

IF OBJECT_ID(N'dbo.ThangDiem', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.ThangDiem
    (
        DiemChu VARCHAR(2) NOT NULL,
        DiemTu  DECIMAL(4,2) NOT NULL,
        DiemDen DECIMAL(4,2) NOT NULL,
        Diem4   DECIMAL(3,2) NOT NULL,
        Dat     BIT NOT NULL,

        CONSTRAINT PK_ThangDiem PRIMARY KEY (DiemChu),
        CONSTRAINT CK_ThangDiem_KhoangDiem
            CHECK (DiemTu >= 0 AND DiemDen <= 10 AND DiemTu < DiemDen),
        CONSTRAINT CK_ThangDiem_Diem4
            CHECK (Diem4 BETWEEN 0 AND 4)
    );
END;
GO

IF OBJECT_ID(N'dbo.Diem', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Diem
    (
        MaDK INT NOT NULL,
        DiemCC DECIMAL(4,2) NULL,
        DiemGK DECIMAL(4,2) NULL,
        DiemCK DECIMAL(4,2) NULL,
        DiemTongKet10 DECIMAL(4,2) NULL,
        DiemChu VARCHAR(2) NULL,
        Diem4 DECIMAL(3,2) NULL,
        KetQua VARCHAR(10) NULL,

        CONSTRAINT PK_Diem PRIMARY KEY (MaDK),
        CONSTRAINT FK_Diem_DangKy
            FOREIGN KEY (MaDK) REFERENCES dbo.DangKy(MaDK),
        CONSTRAINT FK_Diem_ThangDiem
            FOREIGN KEY (DiemChu) REFERENCES dbo.ThangDiem(DiemChu),
        CONSTRAINT CK_Diem_DiemCC CHECK (DiemCC IS NULL OR DiemCC BETWEEN 0 AND 10),
        CONSTRAINT CK_Diem_DiemGK CHECK (DiemGK IS NULL OR DiemGK BETWEEN 0 AND 10),
        CONSTRAINT CK_Diem_DiemCK CHECK (DiemCK IS NULL OR DiemCK BETWEEN 0 AND 10),
        CONSTRAINT CK_Diem_DiemTongKet10
            CHECK (DiemTongKet10 IS NULL OR DiemTongKet10 BETWEEN 0 AND 10),
        CONSTRAINT CK_Diem_Diem4
            CHECK (Diem4 IS NULL OR Diem4 BETWEEN 0 AND 4),
        CONSTRAINT CK_Diem_KetQua
            CHECK (KetQua IS NULL OR KetQua IN ('Dat', 'Truot'))
    );
END;
GO
GO

SELECT OBJECT_ID(N'dbo.ThangDiem', N'U') AS ThangDiemTableObjectId,
       OBJECT_ID(N'dbo.Diem', N'U') AS DiemTableObjectId;
GO

GO

-- ===== 05_tables_canhbao.sql =====
-- =====================================================================
-- 05_tables_canhbao.sql  |  TV5: bang CanhBaoHocVu
-- Chay SAU 01_tables_hoso.sql va 03_tables_dangky.sql (can SinhVien, HocKy).
-- Khong co bang nao tham chieu CanhBaoHocVu nen DROP + CREATE an toan.
-- =====================================================================
USE QLSV_Diem;
GO

IF OBJECT_ID('dbo.CanhBaoHocVu', 'U') IS NOT NULL DROP TABLE dbo.CanhBaoHocVu;
GO

CREATE TABLE dbo.CanhBaoHocVu (
    MaCB        INT IDENTITY(1,1) NOT NULL,
    MaSV        VARCHAR(10)  NOT NULL,
    MaHK        VARCHAR(10)  NOT NULL,
    GPAHocKy    DECIMAL(3,2) NULL,
    GPATichLuy  DECIMAL(3,2) NULL,
    SoTCNo      INT          NULL CONSTRAINT DF_CanhBaoHocVu_SoTCNo DEFAULT 0,
    MucCanhBao  TINYINT      NULL,
    LyDo        NVARCHAR(200) NULL,
    CONSTRAINT PK_CanhBaoHocVu PRIMARY KEY (MaCB),
    CONSTRAINT FK_CanhBaoHocVu_SinhVien FOREIGN KEY (MaSV) REFERENCES dbo.SinhVien(MaSV),
    CONSTRAINT FK_CanhBaoHocVu_HocKy    FOREIGN KEY (MaHK) REFERENCES dbo.HocKy(MaHK),
    CONSTRAINT CK_CanhBaoHocVu_MucCanhBao CHECK (MucCanhBao BETWEEN 0 AND 3),
    CONSTRAINT UQ_CanhBaoHocVu_MaSV_MaHK  UNIQUE (MaSV, MaHK)
);
GO

GO

-- ===== 02_data_hoso.sql =====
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
GO

-- ===== 03_data_hocky_lhp.sql =====
USE QLSV_Diem;
GO

IF (SELECT COUNT(*) FROM dbo.MonHoc) < 10
    THROW 51001, N'Can toi thieu 10 mon hoc truoc khi tao 30 lop hoc phan.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.GiangVien)
    THROW 51002, N'Can co it nhat 1 giang vien truoc khi tao lop hoc phan.', 1;
GO

INSERT INTO dbo.HocKy (MaHK, TenHK, NamHoc, NgayBatDau, NgayKetThuc)
SELECT v.MaHK, v.TenHK, v.NamHoc, v.NgayBatDau, v.NgayKetThuc
FROM (VALUES
    ('HK1_2526', N'Học kỳ 1 năm 2025-2026', '2025-2026', CONVERT(DATE, '2025-09-05'), CONVERT(DATE, '2026-01-15')),
    ('HK2_2526', N'Học kỳ 2 năm 2025-2026', '2025-2026', CONVERT(DATE, '2026-02-09'), CONVERT(DATE, '2026-06-20')),
    ('HK1_2627', N'Học kỳ 1 năm 2026-2027', '2026-2027', CONVERT(DATE, '2026-09-07'), CONVERT(DATE, '2027-01-15'))
) AS v(MaHK, TenHK, NamHoc, NgayBatDau, NgayKetThuc)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.HocKy h WHERE h.MaHK = v.MaHK
);
GO

;WITH H AS (
    SELECT MaHK, ROW_NUMBER() OVER (ORDER BY NgayBatDau, MaHK) AS stt
    FROM dbo.HocKy
    WHERE MaHK IN ('HK1_2526', 'HK2_2526', 'HK1_2627')
),
M AS (
    SELECT MaMon,
           ROW_NUMBER() OVER (ORDER BY MaMon) AS rn,
           COUNT(*) OVER () AS N
    FROM dbo.MonHoc
),
G AS (
    SELECT MaGV,
           ROW_NUMBER() OVER (ORDER BY MaGV) AS rn,
           COUNT(*) OVER () AS cnt
    FROM dbo.GiangVien
),
LopDuKien AS (
    SELECT
        CONCAT('LHP', h.stt, '_', RIGHT(CONCAT('0', x.k), 2)) AS MaLHP,
        m.MaMon,
        h.MaHK,
        g.MaGV,
        50 AS SiSoToiDa,
        ((x.k - 1) % 5) + 2 AS Thu,
        CASE WHEN x.k <= 5 THEN 1 ELSE 7 END AS TietBatDau,
        3 AS SoTiet,
        CONCAT('A', 100 + x.k) AS Phong
    FROM H h
    CROSS JOIN M m
    CROSS APPLY (
        SELECT (((m.rn - 1 - (h.stt - 1) * 7) % m.N) + m.N) % m.N + 1 AS k
    ) x
    JOIN G g ON g.rn = ((m.rn + h.stt) % g.cnt) + 1
    WHERE x.k <= 10
)
INSERT INTO dbo.LopHocPhan
    (MaLHP, MaMon, MaHK, MaGV, SiSoToiDa, Thu, TietBatDau, SoTiet, Phong)
SELECT p.MaLHP, p.MaMon, p.MaHK, p.MaGV, p.SiSoToiDa,
       p.Thu, p.TietBatDau, p.SoTiet, p.Phong
FROM LopDuKien p
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.LopHocPhan l WHERE l.MaLHP = p.MaLHP
);
GO

UPDATE dbo.LopHocPhan
SET Thu = 2, TietBatDau = 1
WHERE MaLHP = 'LHP3_01';

UPDATE dbo.LopHocPhan
SET Thu = 2, TietBatDau = 2
WHERE MaLHP = 'LHP3_02';
GO

IF EXISTS (
    SELECT 1
    FROM dbo.LopHocPhan
    WHERE MaLHP = 'LHP3_03'
      AND SiSoHienTai <= 2
)
BEGIN
    UPDATE dbo.LopHocPhan
    SET SiSoToiDa = 2
    WHERE MaLHP = 'LHP3_03';
END
ELSE
BEGIN
    PRINT N'Khong giam SiSoToiDa cua LHP3_03 vi SiSoHienTai dang lon hon 2.';
END;
GO

SELECT MaHK, COUNT(*) AS SoLopHocPhan
FROM dbo.LopHocPhan
WHERE MaHK IN ('HK1_2526', 'HK2_2526', 'HK1_2627')
GROUP BY MaHK
ORDER BY MaHK;
GO

GO

-- ===== 04_data_thangdiem.sql =====
USE QLSV_Diem;
GO

IF NOT EXISTS (SELECT 1 FROM dbo.ThangDiem)
BEGIN
    INSERT INTO dbo.ThangDiem (DiemChu, DiemTu, DiemDen, Diem4, Dat)
    VALUES
        ('A', 8.50, 10.00, 4.00, 1),
        ('B', 7.00,  8.50, 3.00, 1),
        ('C', 5.50,  7.00, 2.00, 1),
        ('D', 4.00,  5.50, 1.00, 1),
        ('F', 0.00,  4.00, 0.00, 0);
END;
GO

SELECT * FROM dbo.ThangDiem ORDER BY DiemTu DESC;
GO

GO

-- ===== 02_objects_hoso.sql =====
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


GO

-- ===== 05_fn_tongtinchi.sql =====

USE QLSV_Diem;
GO

CREATE OR ALTER FUNCTION dbo.fn_TongTinChiDangKy
(
    @MaSV VARCHAR(10),
    @MaHK VARCHAR(10)
)
RETURNS INT
AS
BEGIN
    DECLARE @TongTinChi INT;

    SELECT @TongTinChi = ISNULL(SUM(MH.SoTinChi), 0)
    FROM DangKy DK
    INNER JOIN LopHocPhan LHP
        ON DK.MaLHP = LHP.MaLHP
    INNER JOIN MonHoc MH
        ON LHP.MaMon = MH.MaMon
    WHERE DK.MaSV = @MaSV
      AND LHP.MaHK = @MaHK
      AND DK.TrangThai = 'DaDangKy';

    RETURN @TongTinChi;
END;
GO

GO

-- ===== 04_objects_diem.sql =====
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

GO

-- ===== 03_objects_dangky.sql =====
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

GO

-- ===== 05_objects_canhbao.sql =====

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

GO

-- ===== 05_data_dangky_diem.sql =====
USE QLSV_Diem;
GO

/* PHẦN 1: SINH DỮ LIỆU ĐĂNG KÝ LỊCH SỬ Ở HK1_2526 & HK2_2526 (~165 BẢN GHI) */
DECLARE @SoDongLichSuMucTieu INT = 165;
DECLARE @SoDongHienTai INT = (
    SELECT COUNT(*)
    FROM dbo.DangKy dk
    INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
    WHERE lhp.MaHK IN ('HK1_2526', 'HK2_2526')
);
DECLARE @SoDongCanThem INT = @SoDongLichSuMucTieu - @SoDongHienTai;

IF @SoDongCanThem > 0
BEGIN
    ;WITH SV AS
    (
        SELECT
            MaSV,
            ROW_NUMBER() OVER (ORDER BY MaSV) AS RN_SV
        FROM dbo.SinhVien
        WHERE TrangThai = 'DangHoc'
    ),
    LHP AS
    (
        SELECT
            MaLHP,
            SiSoToiDa - ISNULL(SiSoHienTai, 0) AS ChoTrong,
            ROW_NUMBER() OVER (ORDER BY MaLHP) AS RN_LHP
        FROM dbo.LopHocPhan
        WHERE MaHK IN ('HK1_2526', 'HK2_2526')
          AND SiSoToiDa > ISNULL(SiSoHienTai, 0)
    ),
    UngVien AS
    (
        SELECT
            sv.MaSV,
            lhp.MaLHP,
            lhp.ChoTrong,
            ROW_NUMBER() OVER (
                PARTITION BY lhp.MaLHP
                ORDER BY (sv.RN_SV * 7 + lhp.RN_LHP * 13) % 97, sv.MaSV
            ) AS RN_TrongLop,
            ROW_NUMBER() OVER (
                ORDER BY (sv.RN_SV + lhp.RN_LHP) % 11, sv.RN_SV, lhp.RN_LHP
            ) AS RN_Tong
        FROM SV AS sv
        CROSS JOIN LHP AS lhp
        WHERE NOT EXISTS
        (
            SELECT 1
            FROM dbo.DangKy AS dk
            WHERE dk.MaSV = sv.MaSV
              AND dk.MaLHP = lhp.MaLHP
        )
    )
    INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
    SELECT TOP (@SoDongCanThem)
        MaSV,
        MaLHP,
        'DaDangKy'
    FROM UngVien
    WHERE RN_TrongLop <= ChoTrong
    ORDER BY RN_Tong;
END;
GO

/* PHẦN 2: SINH DỮ LIỆU BẢNG Diem CHO CÁC ĐĂNG KÝ Ở HK1_2526 & HK2_2526 */
;WITH DanhSachDK AS
(
    SELECT
        dk.MaDK,
        dk.MaSV,
        DENSE_RANK() OVER (ORDER BY dk.MaSV) AS NhomSV,
        ROW_NUMBER() OVER (PARTITION BY dk.MaSV ORDER BY dk.MaDK) AS STT_Mon
    FROM dbo.DangKy AS dk
    INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
    WHERE dk.TrangThai = 'DaDangKy'
      AND lhp.MaHK IN ('HK1_2526', 'HK2_2526')
      AND NOT EXISTS
      (
          SELECT 1
          FROM dbo.Diem AS d
          WHERE d.MaDK = dk.MaDK
      )
)
INSERT INTO dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
SELECT
    MaDK,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 3.50
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 4.00
        WHEN NhomSV % 5 = 0 THEN 9.50
        WHEN NhomSV % 3 = 0 THEN 8.50
        ELSE 7.50
    END AS DiemCC,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 2.50
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 3.00
        WHEN NhomSV BETWEEN 5 AND 7 THEN 6.00
        WHEN NhomSV % 5 = 0 THEN 9.00
        WHEN NhomSV % 3 = 0 THEN 8.00
        ELSE 7.00
    END AS DiemGK,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 2.00      -- Truot (F, 0.00) -> GPA thấp
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 2.50
        WHEN NhomSV BETWEEN 5 AND 7 THEN 5.50
        WHEN NhomSV % 5 = 0 THEN 9.20
        WHEN NhomSV % 3 = 0 THEN 7.80
        ELSE 6.80
    END AS DiemCK
FROM DanhSachDK;
GO

/* PHẦN 3: DỮ LIỆU DEMO CỐ ĐỊNH Ở HK1_2627 PHỐI HỢP VỚI TV3 */
DECLARE @SV_LopGanDay VARCHAR(10);
DECLARE @SV_Gan25TC   VARCHAR(10);

-- Chọn 2 sinh viên đang học thuộc nhóm học lực tốt (không thuộc nhóm 1..7 bị rớt)
;WITH SV_Tot AS
(
    SELECT
        MaSV,
        ROW_NUMBER() OVER (ORDER BY MaSV DESC) AS RN
    FROM dbo.SinhVien
    WHERE TrangThai = 'DangHoc'
)
SELECT
    @SV_LopGanDay = MAX(CASE WHEN RN = 1 THEN MaSV END),
    @SV_Gan25TC   = MAX(CASE WHEN RN = 2 THEN MaSV END)
FROM SV_Tot;

-- 3.1. Gài 1 SV vào LHP3_03 để SiSoHienTai = 1/2 (còn đúng 1 chỗ trống)
IF @SV_LopGanDay IS NOT NULL
   AND EXISTS (SELECT 1 FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_03' AND SiSoHienTai = 0)
   AND NOT EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaSV = @SV_LopGanDay AND MaLHP = 'LHP3_03')
BEGIN
    INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
    VALUES (@SV_LopGanDay, 'LHP3_03', 'DaDangKy');
END;

-- 3.2. Gài cho @SV_Gan25TC đạt mức 22–24 tín chỉ trong HK1_2627 (tránh LHP3_03)
IF @SV_Gan25TC IS NOT NULL
BEGIN
    DECLARE @MaLHP_Cur VARCHAR(15);
    DECLARE @TC_Cur INT;
    DECLARE @TongTC INT = ISNULL((
        SELECT SUM(mh.SoTinChi)
        FROM dbo.DangKy dk
        INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
        INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
        WHERE dk.MaSV = @SV_Gan25TC
          AND lhp.MaHK = 'HK1_2627'
          AND dk.TrangThai = 'DaDangKy'
    ), 0);

    DECLARE cur_LHP CURSOR LOCAL FAST_FORWARD FOR
        SELECT lhp.MaLHP, mh.SoTinChi
        FROM dbo.LopHocPhan lhp
        INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
        WHERE lhp.MaHK = 'HK1_2627'
          AND lhp.MaLHP <> 'LHP3_03'
        ORDER BY lhp.MaLHP;

    OPEN cur_LHP;
    FETCH NEXT FROM cur_LHP INTO @MaLHP_Cur, @TC_Cur;

    WHILE @@FETCH_STATUS = 0 AND @TongTC < 22
    BEGIN
        IF (@TongTC + @TC_Cur) <= 24
           AND NOT EXISTS (
               SELECT 1 FROM dbo.DangKy
               WHERE MaSV = @SV_Gan25TC AND MaLHP = @MaLHP_Cur
           )
           AND NOT EXISTS (
               -- Đảm bảo không trùng lịch trong HK1_2627
               SELECT 1
               FROM dbo.DangKy dk
               INNER JOIN dbo.LopHocPhan l1 ON l1.MaLHP = dk.MaLHP
               INNER JOIN dbo.LopHocPhan l2 ON l2.MaLHP = @MaLHP_Cur
               WHERE dk.MaSV = @SV_Gan25TC
                 AND dk.TrangThai = 'DaDangKy'
                 AND l1.MaHK = 'HK1_2627'
                 AND l1.Thu = l2.Thu
                 AND l2.TietBatDau < l1.TietBatDau + l1.SoTiet
                 AND l1.TietBatDau < l2.TietBatDau + l2.SoTiet
           )
        BEGIN
            INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
            VALUES (@SV_Gan25TC, @MaLHP_Cur, 'DaDangKy');

            SET @TongTC = @TongTC + @TC_Cur;
        END;

        FETCH NEXT FROM cur_LHP INTO @MaLHP_Cur, @TC_Cur;
    END;

    CLOSE cur_LHP;
    DEALLOCATE cur_LHP;
END;
GO

/* PHẦN 4: BẢNG THAM SỐ KIỂM TRA CHO TV3, TV4, TV5 */
SELECT
    (SELECT COUNT(*) FROM dbo.DangKy) AS TongDangKy,
    (SELECT COUNT(*) FROM dbo.Diem) AS TongDiem,
    (SELECT COUNT(*) FROM dbo.Diem WHERE KetQua = 'Truot') AS SoLuotRotMon;

-- 1. Kiểm tra lớp gần đầy LHP3_03 (còn đúng 1 chỗ)
SELECT MaLHP, MaMon, SiSoHienTai, SiSoToiDa
FROM dbo.LopHocPhan
WHERE MaLHP = 'LHP3_03';

-- 2. Kiểm tra sinh viên gần 25 tín chỉ ở HK1_2627 (TV3 dùng cho Test #7 - lỗi 50009)
SELECT TOP (1)
    dk.MaSV,
    SUM(mh.SoTinChi) AS TongTinChi_HK1_2627
FROM dbo.DangKy dk
INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
WHERE lhp.MaHK = 'HK1_2627'
  AND dk.TrangThai = 'DaDangKy'
GROUP BY dk.MaSV
ORDER BY SUM(mh.SoTinChi) DESC;

-- 3. Gợi ý cặp (MaSV, MaLHP) thiếu môn tiên quyết ở HK1_2627 (TV3 dùng cho Test #5 - lỗi 50007)
SELECT TOP (3)
    sv.MaSV,
    lhp.MaLHP,
    lhp.MaMon AS MonDangKy,
    mt.MaMonTienQuyet AS MonTienQuyetConThieu
FROM dbo.SinhVien sv
CROSS JOIN dbo.LopHocPhan lhp
INNER JOIN dbo.MonTienQuyet mt ON mt.MaMon = lhp.MaMon
WHERE sv.TrangThai = 'DangHoc'
  AND lhp.MaHK = 'HK1_2627'
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.DangKy dk2
      INNER JOIN dbo.LopHocPhan lp2 ON lp2.MaLHP = dk2.MaLHP
      INNER JOIN dbo.Diem d2 ON d2.MaDK = dk2.MaDK
      WHERE dk2.MaSV = sv.MaSV
        AND dk2.TrangThai = 'DaDangKy'
        AND lp2.MaMon = mt.MaMonTienQuyet
        AND d2.KetQua = 'Dat'
  )
ORDER BY sv.MaSV, lhp.MaLHP;

-- 4. Top sinh viên GPA thấp để TV5 demo cảnh báo học vụ
SELECT TOP (5)
    MaSV,
    HoTen,
    GPATichLuy,
    XepLoai
FROM dbo.vw_XepLoai
WHERE GPATichLuy IS NOT NULL
ORDER BY GPATichLuy ASC;
GO
GO

-- ===== 99_security_index.sql =====

USE QLSV_Diem;
GO

/* =============================================
   99_SECURITY_INDEX.SQL
   TV5: Tao Index va phan quyen nguoi dung
   ============================================= */


/* =============================================
   PHAN 1. TAO INDEX
   ============================================= */

-- 1. Index cho bang CanhBaoHocVu
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_CanhBaoHocVu_MucCanhBao_MaHK'
      AND object_id = OBJECT_ID('dbo.CanhBaoHocVu')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_CanhBaoHocVu_MucCanhBao_MaHK
    ON dbo.CanhBaoHocVu (MucCanhBao, MaHK)
    INCLUDE (MaSV, GPAHocKy, GPATichLuy, SoTCNo);
END;
GO


-- 2. Index tim sinh vien trong bang DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaSV'
      AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaSV
    ON dbo.DangKy (MaSV);
END;
GO


-- 3. Index tim lop hoc phan trong DangKy
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_DangKy_MaLHP'
      AND object_id = OBJECT_ID('dbo.DangKy')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_DangKy_MaLHP
    ON dbo.DangKy (MaLHP);
END;
GO


-- 4. Index tim sinh vien theo lop
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_SinhVien_MaLop'
      AND object_id = OBJECT_ID('dbo.SinhVien')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_SinhVien_MaLop
    ON dbo.SinhVien (MaLop);
END;
GO


-- 5. Index tim lop hoc phan theo mon va hoc ky
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE name = 'IX_LopHocPhan_MaMon_MaHK'
      AND object_id = OBJECT_ID('dbo.LopHocPhan')
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_LopHocPhan_MaMon_MaHK
    ON dbo.LopHocPhan (MaMon, MaHK);
END;
GO


/* =============================================
   PHAN 2. TAO ROLE
   ============================================= */

IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_Admin'
)
    CREATE ROLE role_Admin;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_GiaoVu'
)
    CREATE ROLE role_GiaoVu;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.database_principals
    WHERE name = 'role_SinhVien'
)
    CREATE ROLE role_SinhVien;
GO


/* =============================================
   PHAN 3. TAO LOGIN TAI SERVER
   ============================================= */

USE master;
GO

IF SUSER_ID('login_AdminDemo') IS NULL
BEGIN
    CREATE LOGIN login_AdminDemo
    WITH PASSWORD = 'AdminDemo@2026',
         CHECK_POLICY = OFF;
END;
GO

IF SUSER_ID('login_GiaoVuDemo') IS NULL
BEGIN
    CREATE LOGIN login_GiaoVuDemo
    WITH PASSWORD = 'GiaoVuDemo@2026',
         CHECK_POLICY = OFF;
END;
GO

-- Tai khoan mau cua sinh vien SV001
IF SUSER_ID('login_SV001Demo') IS NULL
BEGIN
    CREATE LOGIN login_SV001Demo
    WITH PASSWORD = 'SV001Demo@2026',
         CHECK_POLICY = OFF;
END;
GO


/* =============================================
   PHAN 4. TAO USER TRONG DATABASE
   ============================================= */

USE QLSV_Diem;
GO

IF DATABASE_PRINCIPAL_ID('user_AdminDemo') IS NULL
BEGIN
    CREATE USER user_AdminDemo
    FOR LOGIN login_AdminDemo;
END;
GO

IF DATABASE_PRINCIPAL_ID('user_GiaoVuDemo') IS NULL
BEGIN
    CREATE USER user_GiaoVuDemo
    FOR LOGIN login_GiaoVuDemo;
END;
GO

-- USER sinh vien phai co ten trung voi MaSV
-- De USER_NAME() loc dung du lieu cua sinh vien
IF NOT EXISTS (
    SELECT 1
    FROM dbo.SinhVien
    WHERE MaSV = 'SV001'
)
BEGIN
    THROW 50001, 'Khong tim thay MaSV SV001 trong bang SinhVien.', 1;
END;
GO

IF DATABASE_PRINCIPAL_ID('SV001') IS NULL
BEGIN
    CREATE USER [SV001]
    FOR LOGIN login_SV001Demo;
END;
GO


/* =============================================
   PHAN 5. GAN USER VAO ROLE
   ============================================= */

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_Admin'
      AND u.name = 'user_AdminDemo'
)
    ALTER ROLE role_Admin ADD MEMBER user_AdminDemo;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_GiaoVu'
      AND u.name = 'user_GiaoVuDemo'
)
    ALTER ROLE role_GiaoVu ADD MEMBER user_GiaoVuDemo;
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.database_role_members drm
    JOIN sys.database_principals r
        ON drm.role_principal_id = r.principal_id
    JOIN sys.database_principals u
        ON drm.member_principal_id = u.principal_id
    WHERE r.name = 'role_SinhVien'
      AND u.name = 'SV001'
)
    ALTER ROLE role_SinhVien ADD MEMBER [SV001];
GO


/* =============================================
   PHAN 6. PHAN QUYEN ADMIN
   ============================================= */

ALTER ROLE db_owner ADD MEMBER role_Admin;
GO


/* =============================================
   PHAN 7. PHAN QUYEN GIAO VU
   ============================================= */

GRANT SELECT, INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_GiaoVu;
GO

-- Khong cho phep xoa Khoa va Nganh
DENY DELETE ON dbo.Khoa TO role_GiaoVu;
DENY DELETE ON dbo.Nganh TO role_GiaoVu;
GO

-- Cho phep giao vu thuc thi procedure va function
GRANT EXECUTE ON SCHEMA::dbo TO role_GiaoVu;
GO


/* =============================================
   PHAN 8. PHAN QUYEN SINH VIEN
   ============================================= */

-- Sinh vien khong duoc them, sua, xoa du lieu
DENY INSERT, UPDATE, DELETE
ON SCHEMA::dbo TO role_SinhVien;
GO

-- Thu hoi quyen doc cac view goc neu da tung cap
REVOKE SELECT ON OBJECT::dbo.vw_ThongTinSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_BangDiemSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_GPASinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_XepLoai
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_LichHocSinhVien
FROM role_SinhVien;
GO

REVOKE SELECT ON OBJECT::dbo.vw_DanhSachCanhBao
FROM role_SinhVien;
GO

-- Chi cap quyen xem bang diem va GPA cua chinh sinh vien
GRANT SELECT ON OBJECT::dbo.vw_SV_BangDiem
TO role_SinhVien;
GO

GRANT SELECT ON OBJECT::dbo.vw_SV_GPA
TO role_SinhVien;
GO


/* =============================================
   PHAN 9. KIEM TRA ROLE VA USER
   ============================================= */

SELECT
    dp.name AS TenUser,
    rp.name AS TenRole
FROM sys.database_role_members drm
JOIN sys.database_principals dp
    ON drm.member_principal_id = dp.principal_id
JOIN sys.database_principals rp
    ON drm.role_principal_id = rp.principal_id
WHERE rp.name IN (
    'role_Admin',
    'role_GiaoVu',
    'role_SinhVien'
)
ORDER BY rp.name, dp.name;
GO


-- Kiem tra cac index da tao
SELECT
    OBJECT_NAME(object_id) AS TenBang,
    name AS TenIndex
FROM sys.indexes
WHERE name IN (
    'IX_CanhBaoHocVu_MucCanhBao_MaHK',
    'IX_DangKy_MaSV',
    'IX_DangKy_MaLHP',
    'IX_SinhVien_MaLop',
    'IX_LopHocPhan_MaMon_MaHK'
)
ORDER BY TenBang, TenIndex;
GO

GO
