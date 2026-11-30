USE QLSV_Diem;
GO

IF (SELECT COUNT(*) FROM dbo.MonHoc) < 10
    THROW 51001, N'Can toi thieu 10 mon hoc truoc khi tao 30 lop hoc phan.', 1;

IF NOT EXISTS (SELECT 1 FROM dbo.GiangVien)
    THROW 51002, N'Can co it nhat 1 giang vien truoc khi tao lop hoc phan.', 1;
GO

INSERT INTO dbo.HocKy (MaHK, TenHK, NamHoc, NgayBatDau, NgayKetThuc)
SELECT v.MaHK, v.TenHK, v.NamHoc, v.NgayBatDau, v.NgayKetThuc
FROM (VALUES
    ('HK1_2526', N'Học kỳ 1 năm 2025-2026', '2025-2026', CONVERT(DATE, '2025-09-05'), CONVERT(DATE, '2026-01-15')),
    ('HK2_2526', N'Học kỳ 2 năm 2025-2026', '2025-2026', CONVERT(DATE, '2026-02-09'), CONVERT(DATE, '2026-06-20')),
    ('HK1_2627', N'Học kỳ 1 năm 2026-2027', '2026-2027', CONVERT(DATE, '2026-09-07'), CONVERT(DATE, '2027-01-15'))
) AS v(MaHK, TenHK, NamHoc, NgayBatDau, NgayKetThuc)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.HocKy h WHERE h.MaHK = v.MaHK
);
GO

;WITH H AS (
    SELECT MaHK, ROW_NUMBER() OVER (ORDER BY NgayBatDau, MaHK) AS stt
    FROM dbo.HocKy
    WHERE MaHK IN ('HK1_2526', 'HK2_2526', 'HK1_2627')
),
M AS (
    SELECT MaMon,
           ROW_NUMBER() OVER (ORDER BY MaMon) AS rn,
           COUNT(*) OVER () AS N
    FROM dbo.MonHoc
),
G AS (
    SELECT MaGV,
           ROW_NUMBER() OVER (ORDER BY MaGV) AS rn,
           COUNT(*) OVER () AS cnt
    FROM dbo.GiangVien
),
LopDuKien AS (
    SELECT
        CONCAT('LHP', h.stt, '_', RIGHT(CONCAT('0', x.k), 2)) AS MaLHP,
        m.MaMon,
        h.MaHK,
        g.MaGV,
        50 AS SiSoToiDa,
        ((x.k - 1) % 5) + 2 AS Thu,
        CASE WHEN x.k <= 5 THEN 1 ELSE 7 END AS TietBatDau,
        3 AS SoTiet,
        CONCAT('A', 100 + x.k) AS Phong
    FROM H h
    CROSS JOIN M m
    CROSS APPLY (
        SELECT (((m.rn - 1 - (h.stt - 1) * 7) % m.N) + m.N) % m.N + 1 AS k
    ) x
    JOIN G g ON g.rn = ((m.rn + h.stt) % g.cnt) + 1
    WHERE x.k <= 10
)
INSERT INTO dbo.LopHocPhan
    (MaLHP, MaMon, MaHK, MaGV, SiSoToiDa, Thu, TietBatDau, SoTiet, Phong)
SELECT p.MaLHP, p.MaMon, p.MaHK, p.MaGV, p.SiSoToiDa,
       p.Thu, p.TietBatDau, p.SoTiet, p.Phong
FROM LopDuKien p
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.LopHocPhan l WHERE l.MaLHP = p.MaLHP
);
GO

UPDATE dbo.LopHocPhan
SET Thu = 2, TietBatDau = 1
WHERE MaLHP = 'LHP3_01';

UPDATE dbo.LopHocPhan
SET Thu = 2, TietBatDau = 2
WHERE MaLHP = 'LHP3_02';
GO

IF EXISTS (
    SELECT 1
    FROM dbo.LopHocPhan
    WHERE MaLHP = 'LHP3_03'
      AND SiSoHienTai <= 2
)
BEGIN
    UPDATE dbo.LopHocPhan
    SET SiSoToiDa = 2
    WHERE MaLHP = 'LHP3_03';
END
ELSE
BEGIN
    PRINT N'Khong giam SiSoToiDa cua LHP3_03 vi SiSoHienTai dang lon hon 2.';
END;
GO

SELECT MaHK, COUNT(*) AS SoLopHocPhan
FROM dbo.LopHocPhan
WHERE MaHK IN ('HK1_2526', 'HK2_2526', 'HK1_2627')
GROUP BY MaHK
ORDER BY MaHK;
GO
