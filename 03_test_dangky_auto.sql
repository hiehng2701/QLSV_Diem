-- =====================================================================
-- 03_test_dangky_auto.sql | TV3: test tu dong sp_DangKyMonHoc / sp_HuyDangKy
-- Chay SAU KHI da chay du: 01..05 (bang), 02/03/04 data, 05_fn_tongtinchi,
-- 03_objects_dangky, 04_objects_diem, 05_data_dangky_diem.
-- Tu chon 5 sinh vien CHUA co dang ky o LHP1_01 / LHP3_xx de khong dung du lieu cua TV5,
-- va tu don dep cac dong do tao ra truoc/sau khi test.
-- Luu y: CHUA chay thu tren SQL Server that. Neu loi, chep thong bao gui lai.
-- =====================================================================
USE QLSV_Diem;
GO
SET NOCOUNT ON;

IF OBJECT_ID(N'dbo.Diem', N'U') IS NULL
    THROW 52002, N'Chua co bang Diem (04_tables_diem.sql).', 1;
IF OBJECT_ID(N'dbo.fn_TongTinChiDangKy') IS NULL
    THROW 52001, N'Chua co fn_TongTinChiDangKy (05_fn_tongtinchi.sql).', 1;
IF OBJECT_ID(N'dbo.sp_DangKyMonHoc', N'P') IS NULL
    THROW 52004, N'Chua chay 03_objects_dangky.sql.', 1;
IF OBJECT_ID(N'dbo.trg_Diem_TuDongTinh', N'TR') IS NULL
    THROW 52005, N'Chua chay 04_objects_diem.sql (trigger tu tinh KetQua).', 1;

-- ---- Chon 5 sinh vien test (chua co dang ky o LHP1_01 va LHP3_xx) ----
DECLARE @A VARCHAR(10), @B VARCHAR(10), @C VARCHAR(10), @D VARCHAR(10), @E VARCHAR(10);
;WITH S AS (
    SELECT s.MaSV, ROW_NUMBER() OVER (ORDER BY s.MaSV) AS rn
    FROM dbo.SinhVien s
    WHERE s.TrangThai = 'DangHoc' AND s.MaSV > 'SV010'
      AND NOT EXISTS (SELECT 1 FROM dbo.DangKy k
                      WHERE k.MaSV = s.MaSV AND (k.MaLHP = 'LHP1_01' OR k.MaLHP LIKE 'LHP3[_]%'))
)
SELECT @A = MAX(CASE WHEN rn = 1 THEN MaSV END), @B = MAX(CASE WHEN rn = 2 THEN MaSV END),
       @C = MAX(CASE WHEN rn = 3 THEN MaSV END), @D = MAX(CASE WHEN rn = 4 THEN MaSV END),
       @E = MAX(CASE WHEN rn = 5 THEN MaSV END)
FROM S WHERE rn <= 5;
IF @E IS NULL THROW 52006, N'Khong du 5 sinh vien test sach du lieu.', 1;

CREATE TABLE #KQ (STT INT IDENTITY(1,1), TestCase NVARCHAR(140), MongDoi NVARCHAR(120), ThucTe NVARCHAR(400));
DECLARE @r NVARCHAR(400), @dk INT, @truoc INT, @sau INT;

INSERT #KQ VALUES (N'0. SV test / si so LHP3_03 truoc test', N'-',
    CONCAT(@A, N',', @B, N',', @C, N',', @D, N',', @E, N' | LHP3_03: ',
           (SELECT CONCAT(SiSoHienTai, N'/', SiSoToiDa) FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_03')));

-- 1. Dang ky thanh cong
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @A, 'LHP3_05'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'1. SV A dang ky LHP3_05', N'Thanh cong', @r);

-- 2. Dang ky trung lop
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @A, 'LHP3_05'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'2. SV A dang ky lai LHP3_05', N'50005', @r);

-- 3. Sinh vien khong ton tai
BEGIN TRY EXEC dbo.sp_DangKyMonHoc 'SV999', 'LHP3_05'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'3. Ma SV khong ton tai (SV999)', N'50001', @r);

-- 4. Trung lich: LHP3_01 (Thu 2, tiet 1-3) va LHP3_02 (Thu 2, tiet 2-4)
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @B, 'LHP3_01'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'4a. SV B dang ky LHP3_01', N'Thanh cong', @r);
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @B, 'LHP3_02'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'4b. SV B dang ky LHP3_02 (trung lich)', N'50008', @r);

-- 5a. Thieu mon tien quyet: LHP3_08 = MH02, can MH01
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @C, 'LHP3_08'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'5a. SV C chua dat MH01 dang ky MH02 (LHP3_08)', N'50007', @r);

-- 5b. Da dat tien quyet: SV D hoc va dat MH01 (LHP1_01, diem 8-8-8), roi dang ky MH02
INSERT dbo.DangKy (MaSV, MaLHP) VALUES (@D, 'LHP1_01');
INSERT dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
SELECT MaDK, 8, 8, 8 FROM dbo.DangKy WHERE MaSV = @D AND MaLHP = 'LHP1_01';
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @D, 'LHP3_08'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'5b. SV D da dat MH01 dang ky MH02 (LHP3_08)', N'Thanh cong', @r);

-- 6. Vuot 25 tin chi: SV E da dat MH01, dang ky 8 lop = 25 tin chi, lop thu 9 bi chan
INSERT dbo.DangKy (MaSV, MaLHP) VALUES (@E, 'LHP1_01');
INSERT dbo.Diem (MaDK, DiemCC, DiemGK, DiemCK)
SELECT MaDK, 8, 8, 8 FROM dbo.DangKy WHERE MaSV = @E AND MaLHP = 'LHP1_01';
BEGIN TRY
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_01';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_03';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_04';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_05';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_06';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_07';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_08';
    EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_09';
    SET @r = N'Thanh cong (8 lop = 25 tin chi)';
END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'6a. SV E dang ky 8 lop = 25 tin chi', N'Thanh cong (8 lop = 25 tin chi)', @r);
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @E, 'LHP3_10'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'6b. SV E dang ky them LHP3_10 (se la 28 tin chi)', N'50009', @r);

-- Tra lai cho trong cua LHP3_03 (SV E dang giu 1 cho)
DELETE FROM dbo.DangKy WHERE MaSV = @E AND MaLHP LIKE 'LHP3[_]%';

-- 7. Lop day: LHP3_03 toi da 2 cho, SV demo cua TV5 dang giu 1 cho
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @A, 'LHP3_03'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'7a. SV A vao LHP3_03 (cho cuoi 2/2)', N'Thanh cong', @r);
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @B, 'LHP3_03'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'7b. SV B vao LHP3_03 (da day)', N'50004', @r);

-- 8. Huy dang ky va kiem tra si so giam
SELECT @dk = MaDK FROM dbo.DangKy WHERE MaSV = @A AND MaLHP = 'LHP3_05';
SELECT @truoc = SiSoHienTai FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_05';
BEGIN TRY EXEC dbo.sp_HuyDangKy @dk; SET @r = N'Huy thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
SELECT @sau = SiSoHienTai FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_05';
INSERT #KQ VALUES (N'8. Huy dang ky LHP3_05 cua SV A', N'Huy thanh cong, si so giam 1',
    CONCAT(@r, N'; si so ', @truoc, N' -> ', @sau));

-- 9. Dang ky lai lop da huy
BEGIN TRY EXEC dbo.sp_DangKyMonHoc @A, 'LHP3_05'; SET @r = N'Thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
SELECT @sau = SiSoHienTai FROM dbo.LopHocPhan WHERE MaLHP = 'LHP3_05';
INSERT #KQ VALUES (N'9. SV A dang ky lai LHP3_05', N'Thanh cong, si so tang lai',
    CONCAT(@r, N'; si so ', @sau, N'; trang thai ',
           (SELECT TrangThai FROM dbo.DangKy WHERE MaSV = @A AND MaLHP = 'LHP3_05')));

-- 10. Huy khi da co diem (dang ky LHP1_01 cua SV D da co diem 8-8-8)
SELECT @dk = MaDK FROM dbo.DangKy WHERE MaSV = @D AND MaLHP = 'LHP1_01';
BEGIN TRY EXEC dbo.sp_HuyDangKy @dk; SET @r = N'Huy thanh cong'; END TRY
BEGIN CATCH SET @r = CONCAT(ERROR_NUMBER(), N': ', ERROR_MESSAGE()); END CATCH
INSERT #KQ VALUES (N'10. Huy dang ky da co diem (SV D, LHP1_01)', N'50013', @r);

-- 11. Doi chieu si so toan bang
INSERT #KQ
SELECT N'11. So lop co SiSoHienTai khac thuc te', N'0', CAST(COUNT(*) AS NVARCHAR(10))
FROM dbo.LopHocPhan l
WHERE l.SiSoHienTai <> (SELECT COUNT(*) FROM dbo.DangKy d WHERE d.MaLHP = l.MaLHP AND d.TrangThai = 'DaDangKy');

-- ---- Ket qua tong hop (chup anh luoi nay cho bao cao) ----
SELECT STT, TestCase, MongDoi, ThucTe FROM #KQ ORDER BY STT;

-- ---- Don dep: chi xoa dong cua 5 SV test (truoc test ho khong co dong nao o cac lop nay) ----
DELETE d FROM dbo.Diem d JOIN dbo.DangKy k ON k.MaDK = d.MaDK
WHERE k.MaSV IN (@A, @B, @C, @D, @E) AND (k.MaLHP LIKE 'LHP3[_]%' OR k.MaLHP = 'LHP1_01');
DELETE FROM dbo.DangKy
WHERE MaSV IN (@A, @B, @C, @D, @E) AND (MaLHP LIKE 'LHP3[_]%' OR MaLHP = 'LHP1_01');
DROP TABLE #KQ;
GO
