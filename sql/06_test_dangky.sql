-- =====================================================================
-- 06_test_dangky.sql  |  TV3: kich ban test (chup anh dua vao bao cao)
-- Moi case in "KQ THUC TE"; so sanh voi "MONG DOI".
-- =====================================================================
USE QLSV_Diem;
GO
-- Neu TV5 chua xong fn_TongTinChiDangKy, tao ham tam (XOA khi co ham that)
IF OBJECT_ID('dbo.fn_TongTinChiDangKy') IS NULL
    EXEC('CREATE FUNCTION dbo.fn_TongTinChiDangKy(@MaSV VARCHAR(10), @MaHK VARCHAR(10)) RETURNS INT AS
          BEGIN RETURN (SELECT ISNULL(SUM(m.SoTinChi),0) FROM dbo.DangKy d
                JOIN dbo.LopHocPhan l ON l.MaLHP=d.MaLHP JOIN dbo.MonHoc m ON m.MaMon=l.MaMon
                WHERE d.MaSV=@MaSV AND l.MaHK=@MaHK AND d.TrangThai=''DaDangKy''); END');
GO
SET NOCOUNT ON;
DECLARE @sv1 VARCHAR(10), @sv2 VARCHAR(10), @sv3 VARCHAR(10), @dk INT;
SELECT @sv1 = MIN(MaSV) FROM SinhVien WHERE TrangThai = 'DangHoc';
SELECT @sv2 = MIN(MaSV) FROM SinhVien WHERE TrangThai = 'DangHoc' AND MaSV > @sv1;
SELECT @sv3 = MIN(MaSV) FROM SinhVien WHERE TrangThai = 'DangHoc' AND MaSV > @sv2;
DECLARE @sv4 VARCHAR(10) = (SELECT MAX(MaSV) FROM SinhVien WHERE TrangThai = 'DangHoc');

-- Don sach du lieu test cu cua cac SV nay o HK1_2627
DELETE d FROM DangKy d JOIN LopHocPhan l ON l.MaLHP = d.MaLHP
WHERE l.MaHK = 'HK1_2627' AND d.MaSV IN (@sv1,@sv2,@sv3,@sv4);

EXEC sp_set_session_context N'BoQuaThoiGian', 0;   -- bat kiem tra thoi gian (dung)

PRINT '--- 1. Thanh cong (MONG DOI: dang ky thanh cong)';
BEGIN TRY EXEC sp_DangKyMonHoc @sv1, 'LHP3_05'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 2. Dang ky trung lop (MONG DOI: da dang ky lop nay)';
BEGIN TRY EXEC sp_DangKyMonHoc @sv1, 'LHP3_05'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 3. Ma SV khong ton tai (MONG DOI: SV khong ton tai)';
BEGIN TRY EXEC sp_DangKyMonHoc 'XXXX', 'LHP3_05'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 4. Lop day (LHP3_03 toi da 2) (MONG DOI: SV3 bi chan day si so)';
BEGIN TRY EXEC sp_DangKyMonHoc @sv1, 'LHP3_03'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH
BEGIN TRY EXEC sp_DangKyMonHoc @sv2, 'LHP3_03'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH
BEGIN TRY EXEC sp_DangKyMonHoc @sv3, 'LHP3_03'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 5. Trung lich (LHP3_01 va LHP3_02) (MONG DOI: trung lich LHP3_01)';
BEGIN TRY EXEC sp_DangKyMonHoc @sv4, 'LHP3_01'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH
BEGIN TRY EXEC sp_DangKyMonHoc @sv4, 'LHP3_02'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 6. Chua dat mon tien quyet (MONG DOI: chua dat mon tien quyet ...)';
DECLARE @lhpTQ VARCHAR(15) = (SELECT TOP 1 l.MaLHP FROM LopHocPhan l
                              WHERE l.MaHK = 'HK1_2627' AND EXISTS (SELECT 1 FROM MonTienQuyet t WHERE t.MaMon = l.MaMon));
IF @lhpTQ IS NULL PRINT 'Khong co lop nao co mon tien quyet o HK1_2627 - nho TV2 them du lieu MonTienQuyet';
ELSE BEGIN TRY EXEC sp_DangKyMonHoc @sv4, @lhpTQ; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 7. Huy dang ky roi dang ky lai (MONG DOI: huy OK, si so giam, dang ky lai OK, si so tang)';
SELECT @dk = MaDK FROM DangKy WHERE MaSV = @sv1 AND MaLHP = 'LHP3_05';
SELECT SiSoHienTai AS SiSo_TruocHuy FROM LopHocPhan WHERE MaLHP = 'LHP3_05';
EXEC sp_HuyDangKy @dk;
SELECT SiSoHienTai AS SiSo_SauHuy FROM LopHocPhan WHERE MaLHP = 'LHP3_05';
EXEC sp_DangKyMonHoc @sv1, 'LHP3_05';
SELECT SiSoHienTai AS SiSo_SauDangKyLai FROM LopHocPhan WHERE MaLHP = 'LHP3_05';

PRINT '--- 8. Huy khi da co diem (MONG DOI: da co diem, khong the huy)';
SELECT TOP 1 @dk = d.MaDK FROM Diem d JOIN DangKy k ON k.MaDK = d.MaDK
WHERE k.TrangThai = 'DaDangKy' AND (d.DiemCC IS NOT NULL OR d.DiemGK IS NOT NULL OR d.DiemCK IS NOT NULL);
IF @dk IS NULL PRINT 'Chua co du lieu Diem (TV5 sinh sau) - chay lai test nay sau';
ELSE BEGIN TRY EXEC sp_HuyDangKy @dk; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 9. Ngoai thoi gian hoc ky: HK1_2526 da ket thuc (MONG DOI: bi trigger chan)';
BEGIN TRY EXEC sp_DangKyMonHoc @sv1, 'LHP1_01'; END TRY BEGIN CATCH PRINT 'KQ THUC TE: ' + ERROR_MESSAGE(); END CATCH

PRINT '--- 10. Kiem tra si so khop voi thuc te (MONG DOI: 0 dong lech)';
SELECT l.MaLHP, l.SiSoHienTai,
       (SELECT COUNT(*) FROM DangKy d WHERE d.MaLHP = l.MaLHP AND d.TrangThai = 'DaDangKy') AS SiSoThucTe
FROM LopHocPhan l
WHERE l.SiSoHienTai <> (SELECT COUNT(*) FROM DangKy d WHERE d.MaLHP = l.MaLHP AND d.TrangThai = 'DaDangKy');

-- Don dep
DELETE d FROM DangKy d JOIN LopHocPhan l ON l.MaLHP = d.MaLHP
WHERE l.MaHK = 'HK1_2627' AND d.MaSV IN (@sv1,@sv2,@sv3,@sv4);
GO
