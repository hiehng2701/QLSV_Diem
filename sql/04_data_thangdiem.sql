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
