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