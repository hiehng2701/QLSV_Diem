
USE QLSV_Diem;
GO

IF OBJECT_ID('CanhBaoHocVu', 'U') IS NULL
BEGIN
    CREATE TABLE CanhBaoHocVu
    (
        MaCB INT IDENTITY(1,1),

        MaSV VARCHAR(10) NOT NULL,
        MaHK VARCHAR(10) NOT NULL,

        GPAHocKy DECIMAL(3,2),
        GPATichLuy DECIMAL(3,2),

        SoTCNo INT DEFAULT 0,

        MucCanhBao TINYINT,

        LyDo NVARCHAR(200),

        CONSTRAINT PK_CanhBaoHocVu
            PRIMARY KEY (MaCB),

        CONSTRAINT FK_CanhBaoHocVu_SinhVien
            FOREIGN KEY (MaSV)
            REFERENCES SinhVien(MaSV),

        CONSTRAINT FK_CanhBaoHocVu_HocKy
            FOREIGN KEY (MaHK)
            REFERENCES HocKy(MaHK),

        CONSTRAINT CK_CanhBaoHocVu_MucCanhBao
            CHECK (MucCanhBao BETWEEN 0 AND 3),

        CONSTRAINT UQ_CanhBaoHocVu_MaSV_MaHK
            UNIQUE (MaSV, MaHK)
    );
END;
GO

