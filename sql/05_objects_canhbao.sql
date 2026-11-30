
USE QLSV_Diem;
GO

-- =============================================
-- TV5: VIEW DANH SACH CANH BAO HOC VU
-- =============================================

CREATE OR ALTER VIEW dbo.vw_DanhSachCanhBao
AS
SELECT
    CB.MaCB,
    SV.MaSV,
    SV.HoTen,
    HK.MaHK,
    HK.TenHK,
    CB.GPAHocKy,
    CB.GPATichLuy,
    CB.SoTCNo,
    CB.MucCanhBao,
    CB.LyDo
FROM dbo.CanhBaoHocVu CB
INNER JOIN dbo.SinhVien SV
    ON CB.MaSV = SV.MaSV
INNER JOIN dbo.HocKy HK
    ON CB.MaHK = HK.MaHK;
GO
