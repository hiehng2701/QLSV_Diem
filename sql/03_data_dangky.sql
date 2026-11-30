-- =====================================================================
-- 03_data_dangky.sql  |  TV3: du lieu mau HocKy + LopHocPhan (30 lop)
-- Chay SAU 02_data_hoso.sql. Khong hard-code ma mon / ma GV cua TV2:
-- lay tu bang MonHoc, GiangVien (can >= 10 mon, >= 1 giang vien).
-- =====================================================================
USE QLSV_Diem;
GO
DELETE FROM dbo.LopHocPhan;   -- chay lai duoc (neu da co DangKy thi chay lai master)
DELETE FROM dbo.HocKy;
GO

-- HK1_2627 la ky "dang dien ra" (ngay 30/11/2026) de demo dang ky
INSERT INTO dbo.HocKy (MaHK, TenHK, NamHoc, NgayBatDau, NgayKetThuc) VALUES
('HK1_2526', N'Học kỳ 1 năm 2025-2026', '2025-2026', '2025-09-05', '2026-01-15'),
('HK2_2526', N'Học kỳ 2 năm 2025-2026', '2025-2026', '2026-02-09', '2026-06-20'),
('HK1_2627', N'Học kỳ 1 năm 2026-2027', '2026-2027', '2026-09-07', '2027-01-15');
GO

;WITH H AS (
    SELECT MaHK, ROW_NUMBER() OVER (ORDER BY NgayBatDau) AS stt FROM dbo.HocKy
), M AS (
    SELECT MaMon, ROW_NUMBER() OVER (ORDER BY MaMon) AS rn, COUNT(*) OVER () AS N FROM dbo.MonHoc
), G AS (
    SELECT MaGV, ROW_NUMBER() OVER (ORDER BY MaGV) AS rn, COUNT(*) OVER () AS cnt FROM dbo.GiangVien
)
INSERT INTO dbo.LopHocPhan (MaLHP, MaMon, MaHK, MaGV, SiSoToiDa, Thu, TietBatDau, SoTiet, Phong)
SELECT CONCAT('LHP', h.stt, '_', RIGHT(CONCAT('0', x.k), 2)),
       m.MaMon, h.MaHK, g.MaGV,
       50,
       ((x.k - 1) % 5) + 2,                 -- thu 2..6
       CASE WHEN x.k <= 5 THEN 1 ELSE 7 END, -- tiet 1-3 hoac 7-9
       3,
       CONCAT('A', 100 + x.k)
FROM H h
CROSS JOIN M m
CROSS APPLY (SELECT (((m.rn - 1 - (h.stt - 1) * 7) % m.N) + m.N) % m.N + 1 AS k) x
JOIN G g ON g.rn = ((m.rn + h.stt) % g.cnt) + 1
WHERE x.k <= 10;                              -- moi ky mo 10 lop => 30 lop
GO

-- Du lieu phuc vu demo kiem tra:
-- (a) 2 lop trung lich trong HK1_2627 (LHP3_01 tiet 1-3, LHP3_02 doi sang tiet 2-4, cung thu 2)
UPDATE dbo.LopHocPhan SET Thu = 2, TietBatDau = 2 WHERE MaLHP = 'LHP3_02';
UPDATE dbo.LopHocPhan SET Thu = 2, TietBatDau = 1 WHERE MaLHP = 'LHP3_01';
-- (b) 1 lop chi con 2 cho de demo "lop day"
UPDATE dbo.LopHocPhan SET SiSoToiDa = 2 WHERE MaLHP = 'LHP3_03';
GO
