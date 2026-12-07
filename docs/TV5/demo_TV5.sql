
USE QLSV_Diem;
GO

/* =============================================
   05_TEST_CANHBAO.SQL
   Kiem thu cac view va chuc nang canh bao hoc vu
   TV5
   ============================================= */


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


-- 3. Kiem tra sinh vien co nhieu canh bao trong cung hoc ky
-- Ket qua mong doi: khong co dong nao
SELECT
    MaSV,
    MaHK,
    COUNT(*) AS SoLanCanhBao
FROM dbo.CanhBaoHocVu
GROUP BY MaSV, MaHK
HAVING COUNT(*) > 1;
GO


-- 4. Xem lich hoc sinh vien
SELECT *
FROM dbo.vw_LichHocSinhVien
ORDER BY MaSV, MaHK;
GO


-- 5. Kiem tra bang diem cua sinh vien
SELECT *
FROM dbo.vw_SV_BangDiem;
GO


-- 6. Kiem tra GPA cua sinh vien
SELECT *
FROM dbo.vw_SV_GPA;
GO


-- 7. Xem danh sach hoc ky
-- Dung de chon MaHK khi kiem thu procedure
SELECT
    MaHK,
    TenHK,
    NgayBatDau,
    NgayKetThuc
FROM dbo.HocKy
ORDER BY NgayBatDau DESC;
GO


-- 8. Kiem tra cac muc canh bao hop le
-- Cac muc canh bao du kien: 0, 1, 2, 3
SELECT
    MucCanhBao,
    COUNT(*) AS SoLuong
FROM dbo.CanhBaoHocVu
WHERE MucCanhBao NOT IN (0, 1, 2, 3)
GROUP BY MucCanhBao;
GO


/*
-- 9. Kiem thu procedure xet canh bao hoc vu

-- Bo dau comment va thay MA_HK_THAT bằng MaHK co trong bang HocKy
-- Chi chay khi da tich hop du lieu va san sang cap nhat CanhBaoHocVu.

EXEC dbo.sp_XetCanhBaoHocVu
    @MaHK = 'MA_HK_THAT';
GO
*/



-- =============================================
-- KIEM THU PROCEDURE CANH BAO HOC VU
-- TV5
-- =============================================

USE QLSV_Diem;
GO

-- Xet canh bao hoc ky 1 nam hoc 2025-2026
EXEC dbo.sp_XetCanhBaoHocVu 'HK1_2526';
GO

-- Xet canh bao hoc ky 2 nam hoc 2025-2026
EXEC dbo.sp_XetCanhBaoHocVu 'HK2_2526';
GO
