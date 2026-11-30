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
