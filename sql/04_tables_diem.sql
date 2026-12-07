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
