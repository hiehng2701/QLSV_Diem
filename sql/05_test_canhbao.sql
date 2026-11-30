USE QLSV_Diem;
GO

-- 1. Xem danh sach sinh vien bi canh bao
SELECT *
FROM dbo.vw_DanhSachCanhBao
ORDER BY MucCanhBao DESC, MaSV;
GO

-- 2. Thong ke so luong sinh vien theo muc canh bao
SELECT
    MucCanhBao,
    COUNT(*) AS SoLuongSinhVien
FROM dbo.CanhBaoHocVu
GROUP BY MucCanhBao
ORDER BY MucCanhBao DESC;
GO

-- 3. Kiem tra sinh vien co nhieu thong tin canh bao khong
SELECT
    MaSV,
    MaHK,
    COUNT(*) AS SoLanCanhBao
FROM dbo.CanhBaoHocVu
GROUP BY MaSV, MaHK
HAVING COUNT(*) > 1;
GO
