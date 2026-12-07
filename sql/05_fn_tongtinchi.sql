
USE QLSV_Diem;
GO

CREATE OR ALTER FUNCTION dbo.fn_TongTinChiDangKy
(
    @MaSV VARCHAR(10),
    @MaHK VARCHAR(10)
)
RETURNS INT
AS
BEGIN
    DECLARE @TongTinChi INT;

    SELECT @TongTinChi = ISNULL(SUM(MH.SoTinChi), 0)
    FROM DangKy DK
    INNER JOIN LopHocPhan LHP
        ON DK.MaLHP = LHP.MaLHP
    INNER JOIN MonHoc MH
        ON LHP.MaMon = MH.MaMon
    WHERE DK.MaSV = @MaSV
      AND LHP.MaHK = @MaHK
      AND DK.TrangThai = 'DaDangKy';

    RETURN @TongTinChi;
END;
GO
