USE QLSV_Diem;
GO

/* PHẦN 1: SINH DỮ LIỆU ĐĂNG KÝ LỊCH SỬ Ở HK1_2526 & HK2_2526 (~165 BẢN GHI) */
DECLARE @SoDongLichSuMucTieu INT = 165;
DECLARE @SoDongHienTai INT = (
    SELECT COUNT(*)
    FROM dbo.DangKy dk
    INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
    WHERE lhp.MaHK IN ('HK1_2526', 'HK2_2526')
);
DECLARE @SoDongCanThem INT = @SoDongLichSuMucTieu - @SoDongHienTai;

IF @SoDongCanThem > 0
BEGIN
    ;WITH SV AS
    (
        SELECT
            MaSV,
            ROW_NUMBER() OVER (ORDER BY MaSV) AS RN_SV
        FROM dbo.SinhVien
        WHERE TrangThai = 'DangHoc'
    ),
    LHP AS
    (
        SELECT
            MaLHP,
            SiSoToiDa - ISNULL(SiSoHienTai, 0) AS ChoTrong,
            ROW_NUMBER() OVER (ORDER BY MaLHP) AS RN_LHP
        FROM dbo.LopHocPhan
        WHERE MaHK IN ('HK1_2526', 'HK2_2526')
          AND SiSoToiDa > ISNULL(SiSoHienTai, 0)
    ),
    UngVien AS
    (
        SELECT
            sv.MaSV,
            lhp.MaLHP,
            lhp.ChoTrong,
            ROW_NUMBER() OVER (
                PARTITION BY lhp.MaLHP
                ORDER BY (sv.RN_SV * 7 + lhp.RN_LHP * 13) % 97, sv.MaSV
            ) AS RN_TrongLop,
            ROW_NUMBER() OVER (
                ORDER BY (sv.RN_SV + lhp.RN_LHP) % 11, sv.RN_SV, lhp.RN_LHP
            ) AS RN_Tong
        FROM SV AS sv
        CROSS JOIN LHP AS lhp
        WHERE NOT EXISTS
        (
            SELECT 1
            FROM dbo.DangKy AS dk
            WHERE dk.MaSV = sv.MaSV
              AND dk.MaLHP = lhp.MaLHP
        )
    )
    INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
    SELECT TOP (@SoDongCanThem)
        MaSV,
        MaLHP,
        'DaDangKy'
    FROM UngVien
    WHERE RN_TrongLop <= ChoTrong
    ORDER BY RN_Tong;
END;
GO

/* PHẦN 2: SINH DỮ LIỆU BẢNG Diem CHO CÁC ĐĂNG KÝ Ở HK1_2526 & HK2_2526 */
;WITH DanhSachDK AS
(
    SELECT
        dk.MaDK,
        dk.MaSV,
        DENSE_RANK() OVER (ORDER BY dk.MaSV) AS NhomSV,
        ROW_NUMBER() OVER (PARTITION BY dk.MaSV ORDER BY dk.MaDK) AS STT_Mon
    FROM dbo.DangKy AS dk
    INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
    WHERE dk.TrangThai = 'DaDangKy'
      AND lhp.MaHK IN ('HK1_2526', 'HK2_2526')
      AND NOT EXISTS
      (
          SELECT 1
          FROM dbo.Diem AS d
          WHERE d.MaDK = dk.MaDK
      )
)
INSERT INTO dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
SELECT
    MaDK,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 3.50
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 4.00
        WHEN NhomSV % 5 = 0 THEN 9.50
        WHEN NhomSV % 3 = 0 THEN 8.50
        ELSE 7.50
    END AS DiemCC,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 2.50
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 3.00
        WHEN NhomSV BETWEEN 5 AND 7 THEN 6.00
        WHEN NhomSV % 5 = 0 THEN 9.00
        WHEN NhomSV % 3 = 0 THEN 8.00
        ELSE 7.00
    END AS DiemGK,
    CASE
        WHEN NhomSV BETWEEN 1 AND 4 THEN 2.00      -- Truot (F, 0.00) -> GPA thấp
        WHEN NhomSV BETWEEN 5 AND 7 AND STT_Mon % 2 = 1 THEN 2.50
        WHEN NhomSV BETWEEN 5 AND 7 THEN 5.50
        WHEN NhomSV % 5 = 0 THEN 9.20
        WHEN NhomSV % 3 = 0 THEN 7.80
        ELSE 6.80
    END AS DiemCK
FROM DanhSachDK;
GO

/* PHẦN 3: DỮ LIỆU DEMO CỐ ĐỊNH Ở HK1_2627 PHỐI HỢP VỚI TV3 */
DECLARE @SV_LopGanDay VARCHAR(10);
DECLARE @SV_Gan25TC   VARCHAR(10);

-- Chọn 2 sinh viên đang học thuộc nhóm học lực tốt (không thuộc nhóm 1..7 bị rớt)
;WITH SV_Tot AS
(
    SELECT
        MaSV,
        ROW_NUMBER() OVER (ORDER BY MaSV DESC) AS RN
    FROM dbo.SinhVien
    WHERE TrangThai = 'DangHoc'
)
SELECT
    @SV_LopGanDay = MAX(CASE WHEN RN = 1 THEN MaSV END),
    @SV_Gan25TC   = MAX(CASE WHEN RN = 2 THEN MaSV END)
FROM SV_Tot;

-- 3.1. Gài 1 SV vào LHP3_03 để SiSoHienTai = 1/2 (còn đúng 1 chỗ trống)
IF @SV_LopGanDay IS NOT NULL
   AND EXISTS (SELECT 1 FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_03' AND SiSoHienTai = 0)
   AND NOT EXISTS (SELECT 1 FROM dbo.DangKy WHERE MaSV = @SV_LopGanDay AND MaLHP = 'LHP3_03')
BEGIN
    INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
    VALUES (@SV_LopGanDay, 'LHP3_03', 'DaDangKy');
END;

-- 3.2. Gài cho @SV_Gan25TC đạt mức 22–24 tín chỉ trong HK1_2627 (tránh LHP3_03)
IF @SV_Gan25TC IS NOT NULL
BEGIN
    DECLARE @MaLHP_Cur VARCHAR(15);
    DECLARE @TC_Cur INT;
    DECLARE @TongTC INT = ISNULL((
        SELECT SUM(mh.SoTinChi)
        FROM dbo.DangKy dk
        INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
        INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
        WHERE dk.MaSV = @SV_Gan25TC
          AND lhp.MaHK = 'HK1_2627'
          AND dk.TrangThai = 'DaDangKy'
    ), 0);

    DECLARE cur_LHP CURSOR LOCAL FAST_FORWARD FOR
        SELECT lhp.MaLHP, mh.SoTinChi
        FROM dbo.LopHocPhan lhp
        INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
        WHERE lhp.MaHK = 'HK1_2627'
          AND lhp.MaLHP <> 'LHP3_03'
        ORDER BY lhp.MaLHP;

    OPEN cur_LHP;
    FETCH NEXT FROM cur_LHP INTO @MaLHP_Cur, @TC_Cur;

    WHILE @@FETCH_STATUS = 0 AND @TongTC < 22
    BEGIN
        IF (@TongTC + @TC_Cur) <= 24
           AND NOT EXISTS (
               SELECT 1 FROM dbo.DangKy
               WHERE MaSV = @SV_Gan25TC AND MaLHP = @MaLHP_Cur
           )
           AND NOT EXISTS (
               -- Đảm bảo không trùng lịch trong HK1_2627
               SELECT 1
               FROM dbo.DangKy dk
               INNER JOIN dbo.LopHocPhan l1 ON l1.MaLHP = dk.MaLHP
               INNER JOIN dbo.LopHocPhan l2 ON l2.MaLHP = @MaLHP_Cur
               WHERE dk.MaSV = @SV_Gan25TC
                 AND dk.TrangThai = 'DaDangKy'
                 AND l1.MaHK = 'HK1_2627'
                 AND l1.Thu = l2.Thu
                 AND l2.TietBatDau < l1.TietBatDau + l1.SoTiet
                 AND l1.TietBatDau < l2.TietBatDau + l2.SoTiet
           )
        BEGIN
            INSERT INTO dbo.DangKy (MaSV, MaLHP, TrangThai)
            VALUES (@SV_Gan25TC, @MaLHP_Cur, 'DaDangKy');

            SET @TongTC = @TongTC + @TC_Cur;
        END;

        FETCH NEXT FROM cur_LHP INTO @MaLHP_Cur, @TC_Cur;
    END;

    CLOSE cur_LHP;
    DEALLOCATE cur_LHP;
END;
GO

/* PHẦN 4: BẢNG THAM SỐ KIỂM TRA CHO TV3, TV4, TV5 */
SELECT
    (SELECT COUNT(*) FROM dbo.DangKy) AS TongDangKy,
    (SELECT COUNT(*) FROM dbo.Diem) AS TongDiem,
    (SELECT COUNT(*) FROM dbo.Diem WHERE KetQua = 'Truot') AS SoLuotRotMon;

-- 1. Kiểm tra lớp gần đầy LHP3_03 (còn đúng 1 chỗ)
SELECT MaLHP, MaMon, SiSoHienTai, SiSoToiDa
FROM dbo.LopHocPhan
WHERE MaLHP = 'LHP3_03';

-- 2. Kiểm tra sinh viên gần 25 tín chỉ ở HK1_2627 (TV3 dùng cho Test #7 - lỗi 50009)
SELECT TOP (1)
    dk.MaSV,
    SUM(mh.SoTinChi) AS TongTinChi_HK1_2627
FROM dbo.DangKy dk
INNER JOIN dbo.LopHocPhan lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc mh ON mh.MaMon = lhp.MaMon
WHERE lhp.MaHK = 'HK1_2627'
  AND dk.TrangThai = 'DaDangKy'
GROUP BY dk.MaSV
ORDER BY SUM(mh.SoTinChi) DESC;

-- 3. Gợi ý cặp (MaSV, MaLHP) thiếu môn tiên quyết ở HK1_2627 (TV3 dùng cho Test #5 - lỗi 50007)
SELECT TOP (3)
    sv.MaSV,
    lhp.MaLHP,
    lhp.MaMon AS MonDangKy,
    mt.MaMonTienQuyet AS MonTienQuyetConThieu
FROM dbo.SinhVien sv
CROSS JOIN dbo.LopHocPhan lhp
INNER JOIN dbo.MonTienQuyet mt ON mt.MaMon = lhp.MaMon
WHERE sv.TrangThai = 'DangHoc'
  AND lhp.MaHK = 'HK1_2627'
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.DangKy dk2
      INNER JOIN dbo.LopHocPhan lp2 ON lp2.MaLHP = dk2.MaLHP
      INNER JOIN dbo.Diem d2 ON d2.MaDK = dk2.MaDK
      WHERE dk2.MaSV = sv.MaSV
        AND dk2.TrangThai = 'DaDangKy'
        AND lp2.MaMon = mt.MaMonTienQuyet
        AND d2.KetQua = 'Dat'
  )
ORDER BY sv.MaSV, lhp.MaLHP;

-- 4. Top sinh viên GPA thấp để TV5 demo cảnh báo học vụ
SELECT TOP (5)
    MaSV,
    HoTen,
    GPATichLuy,
    XepLoai
FROM dbo.vw_XepLoai
WHERE GPATichLuy IS NOT NULL
ORDER BY GPATichLuy ASC;
GO