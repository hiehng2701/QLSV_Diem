USE QLSV_Diem;
GO
SET NOCOUNT ON;

PRINT N'===== KIEM TRA DIEU KIEN TRUOC KHI TEST TV3 =====';

IF OBJECT_ID(N'dbo.fn_TongTinChiDangKy', N'FN') IS NULL
    THROW 52001, N'Chua co fn_TongTinChiDangKy cua TV5. Hay chay objects cua TV5 truoc.', 1;

IF OBJECT_ID(N'dbo.Diem', N'U') IS NULL
    THROW 52002, N'Chua co bang Diem cua TV4. Hay chay tables cua TV4 truoc.', 1;

IF OBJECT_ID(N'dbo.trg_DangKy_CapNhatSiSo', N'TR') IS NULL
    THROW 52003, N'Chua tao trigger trg_DangKy_CapNhatSiSo.', 1;

SELECT N'HocKy' AS Bang, COUNT(*) AS SoDong FROM dbo.HocKy
UNION ALL
SELECT N'LopHocPhan', COUNT(*) FROM dbo.LopHocPhan
UNION ALL
SELECT N'SinhVien DangHoc', COUNT(*) FROM dbo.SinhVien WHERE TrangThai = 'DangHoc';

PRINT N'===== TEST TU DONG: MA SINH VIEN KHONG TON TAI =====';
BEGIN TRY
    EXEC dbo.sp_DangKyMonHoc
        @MaSV = 'SV_KHONG_TON_TAI',
        @MaLHP = 'LHP3_01';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS ThongBaoMongDoi;
END CATCH;
GO

/*
PHAN TEST CAN CHUAN BI DU LIEU:
Khong tu dong chon sinh vien ngau nhien va khong DELETE du lieu cua thanh vien khac.
Truoc khi chay tung test, dien MaSV/ MaLHP thuc te da duoc nhom chuan bi.

1. Dang ky thanh cong:
   EXEC dbo.sp_DangKyMonHoc @MaSV = 'MA_SV_DU_DIEU_KIEN', @MaLHP = 'MA_LHP_CON_CHO';

2. Dang ky trung lop:
   Chay lai dung cap MaSV/MaLHP vua dang ky o test 1.
   Mong doi: Ma loi 50005.

3. Lop day:
   Chuan bi lop co SiSoHienTai = SiSoToiDa va sinh vien du dieu kien.
   Mong doi: Ma loi 50004.

4. Trung mon trong hoc ky:
   Cho sinh vien dang ky mot lop cua mon hoc; sau do thu dang ky lop khac cung MaMon, MaHK.
   Mong doi: Ma loi 50006.

5. Thieu mon tien quyet:
   Chon MaLHP co MaMon co khai bao trong MonTienQuyet; chon sinh vien chua co KetQua = 'Dat'
   cho mon tien quyet do.
   Mong doi: Ma loi 50007.

6. Trung lich:
   Chon hai lop cung MaHK, cung Thu, co khoang tiet giao nhau; sinh vien du dieu kien dang ky ca hai.
   Dang ky lop thu nhat truoc, lop thu hai sau.
   Mong doi: Ma loi 50008.

7. Vuot 25 tin chi:
   Chon sinh vien dang co tong tin chi gan 25; chon lop co SoTinChi lam tong vuot 25.
   Mong doi: Ma loi 50009.

8. Huy dang ky:
   Chon MaDK dang DaDangKy va chua co diem; chay sp_HuyDangKy.
   Mong doi: TrangThai = DaHuy va SiSoHienTai giam do trigger.

9. Khong cho huy khi da co diem:
   Chon MaDK da co it nhat mot trong DiemCC, DiemGK, DiemCK.
   Mong doi: Ma loi 50013.

10. Dang ky lai:
    Dung cap MaSV/MaLHP da co TrangThai = 'DaHuy'; goi sp_DangKyMonHoc.
    Mong doi: TrangThai chuyen lai DaDangKy, si so do trigger cap nhat.
*/

PRINT N'===== DOI CHIEU SI SO =====';
SELECT
    l.MaLHP,
    l.SiSoHienTai,
    COUNT(CASE WHEN d.TrangThai = 'DaDangKy' THEN 1 END) AS SiSoThucTe
FROM dbo.LopHocPhan l
LEFT JOIN dbo.DangKy d ON d.MaLHP = l.MaLHP
GROUP BY l.MaLHP, l.SiSoHienTai
HAVING l.SiSoHienTai <> COUNT(CASE WHEN d.TrangThai = 'DaDangKy' THEN 1 END);
GO
