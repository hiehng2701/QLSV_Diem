
USE QLSV_Diem;
GO

-- TV5: Tao Index cho bang CanhBaoHocVu
IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE name = 'IX_CanhBaoHocVu_MucCanhBao_MaHK'
      AND object_id = OBJECT_ID('dbo.CanhBaoHocVu')
)
BEGIN
    CREATE NONCLUSTERED INDEX
    IX_CanhBaoHocVu_MucCanhBao_MaHK
    ON dbo.CanhBaoHocVu (MucCanhBao, MaHK)
    INCLUDE (MaSV, GPAHocKy, GPATichLuy, SoTCNo);
END;
GO
