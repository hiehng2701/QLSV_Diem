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
