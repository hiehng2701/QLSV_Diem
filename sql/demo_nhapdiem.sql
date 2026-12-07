USE QLSV_Diem;
GO
/*[TV4] DEMO NHAP DIEM, TRIGGER TU TINH, GPA VA KIEM THU*/
SET NOCOUNT ON;
GO

DECLARE @MaDK INT,
        @MaSV VARCHAR(10),
        @MaHK VARCHAR(10),
        @MaMon VARCHAR(10),
        @CC DECIMAL(4,2) = 5.50,
        @GK DECIMAL(4,2) = 6.00,
        @CK DECIMAL(4,2) = 6.50,
        @TrongSoCC DECIMAL(8,4),
        @TrongSoGK DECIMAL(8,4),
        @TrongSoCK DECIMAL(8,4);

-- Uu tien chon mot dang ky DaDangKy CHUA CO DIEM (va SV chua dat A o mon nay)
-- de buoc nhap diem lan dau kich hoat INSERT va khi sua diem GPA chac chan thay doi.
SELECT TOP (1)
       @MaDK = dk.MaDK,
       @MaSV = dk.MaSV,
       @MaHK = lhp.MaHK,
       @MaMon = lhp.MaMon,
       @TrongSoCC = mh.TrongSoCC,
       @TrongSoGK = mh.TrongSoGK,
       @TrongSoCK = mh.TrongSoCK
FROM dbo.DangKy AS dk
INNER JOIN dbo.LopHocPhan AS lhp ON lhp.MaLHP = dk.MaLHP
INNER JOIN dbo.MonHoc AS mh ON mh.MaMon = lhp.MaMon
LEFT JOIN dbo.Diem AS d ON d.MaDK = dk.MaDK
WHERE dk.TrangThai = 'DaDangKy'
  AND NOT EXISTS (
      SELECT 1
      FROM dbo.DangKy dk2
      INNER JOIN dbo.LopHocPhan lhp2 ON lhp2.MaLHP = dk2.MaLHP
      INNER JOIN dbo.Diem d2 ON d2.MaDK = dk2.MaDK
      WHERE dk2.MaSV = dk.MaSV
        AND lhp2.MaMon = lhp.MaMon
        AND dk2.MaDK <> dk.MaDK
        AND d2.Diem4 = 4.00
  )
ORDER BY CASE WHEN d.MaDK IS NULL THEN 0 ELSE 1 END, dk.MaDK;

IF @MaDK IS NULL
BEGIN
    RAISERROR(N'Khong tim thay DangKy DaDangKy hop le. Hay chay du lieu mau truoc.', 16, 1);
    RETURN;
END;

PRINT N'1. Dang ky duoc chon de demo';
SELECT @MaDK AS MaDK, @MaSV AS MaSV, @MaHK AS MaHK, @MaMon AS MaMon;

BEGIN TRY
    BEGIN TRANSACTION;

    PRINT N'2. Nhap diem lan dau (muc C - 2.00) - trigger tu tinh diem tong ket, chu, he 4, ket qua';
    EXEC dbo.sp_NhapDiem @MaDK = @MaDK, @CC = @CC, @GK = @GK, @CK = @CK;

    PRINT N'3. Doi chieu tinh tay theo trong so luu trong MonHoc';
    SELECT @CC AS DiemCC,
           @GK AS DiemGK,
           @CK AS DiemCK,
           @TrongSoCC AS TrongSoCC,
           @TrongSoGK AS TrongSoGK,
           @TrongSoCK AS TrongSoCK,
           CONVERT(DECIMAL(4,2), ROUND(@CC * @TrongSoCC + @GK * @TrongSoGK + @CK * @TrongSoCK, 2)) AS DiemTongKetTinhTay,
           d.DiemTongKet10 AS DiemTongKetTrigger,
           d.DiemChu,
           d.Diem4,
           d.KetQua
    FROM dbo.Diem AS d
    WHERE d.MaDK = @MaDK;

    PRINT N'4. GPA hoc ky va GPA tich luy sau lan nhap diem dau';
    SELECT @MaSV AS MaSV,
           @MaHK AS MaHK,
           dbo.fn_GPAHocKy(@MaSV, @MaHK) AS GPAHocKy_Truoc,
           dbo.fn_GPATichLuy(@MaSV) AS GPATichLuy_Truoc;

    PRINT N'5. Sua diem len muc A (4.00) - trigger tinh lai va GPA tang ro ret';
    EXEC dbo.sp_NhapDiem @MaDK = @MaDK, @CC = 9.00, @GK = 9.00, @CK = 9.50;

    SELECT * FROM dbo.vw_BangDiemSinhVien WHERE MaDK = @MaDK;

    SELECT @MaSV AS MaSV,
           @MaHK AS MaHK,
           dbo.fn_GPAHocKy(@MaSV, @MaHK) AS GPAHocKy_SauCapNhat,
           dbo.fn_GPATichLuy(@MaSV) AS GPATichLuy_SauCapNhat;

    PRINT N'6. Kiem tra cac view GPA va xep loai sau khi sua diem';
    SELECT * FROM dbo.vw_GPASinhVien WHERE MaSV = @MaSV AND MaHK = @MaHK;
    SELECT * FROM dbo.vw_XepLoai WHERE MaSV = @MaSV;

    ROLLBACK TRANSACTION;
    PRINT N'7. Da ROLLBACK - du lieu goc trong database duoc giu nguyen.';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    SELECT ERROR_NUMBER() AS MaLoi, ERROR_MESSAGE() AS ThongBaoLoi;
END CATCH;

-- Dat buoc kiem tra diem sai NGOAI transaction de tranh ROLLBACK trong sp_NhapDiem huy transaction ngoai
PRINT N'8. Kiem tra nhap diem ngoai khoang 0..10 (11.00) - mong doi bi chan voi ma loi 50002';
BEGIN TRY
    EXEC dbo.sp_NhapDiem @MaDK = @MaDK, @CC = 11.00, @GK = 8.00, @CK = 9.00;
    PRINT N'LOI: diem 11.00 khong bi chan.';
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS MaLoiMongDoi, ERROR_MESSAGE() AS ThongBaoChanDiem;
END CATCH;
GO

/* Kiem tra sau demo: du lieu bang diem van giu nguyen */
SELECT TOP (10) *
FROM dbo.vw_BangDiemSinhVien
ORDER BY MaDK;
GO
