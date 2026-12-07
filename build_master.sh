#!/bin/bash
# build_master.sh - ghep sql/master_all.sql (chay: bash build_master.sh)
cd "$(dirname "$0")/sql" || exit 1
OUT="master_all.sql"
FILES=(
  00_create_database.sql
  01_tables_hoso.sql
  03_tables_dangky.sql
  04_tables_diem.sql
  05_tables_canhbao.sql
  02_data_hoso.sql
  03_data_hocky_lhp.sql
  04_data_thangdiem.sql
  02_objects_hoso.sql
  05_fn_tongtinchi.sql
  04_objects_diem.sql
  03_objects_dangky.sql
  05_objects_canhbao.sql
  05_data_dangky_diem.sql
  99_security_index.sql
)
cat > "$OUT" <<'HDR'
-- master_all.sql (tu sinh boi build_master.sh, khong sua tay)
USE master;
GO
IF DB_ID(N'QLSV_Diem') IS NULL CREATE DATABASE QLSV_Diem;
GO
USE QLSV_Diem;
GO
DROP TABLE IF EXISTS dbo.CanhBaoHocVu, dbo.Diem, dbo.DangKy, dbo.LopHocPhan, dbo.HocKy,
    dbo.ThangDiem, dbo.SinhVien, dbo.Lop, dbo.GiangVien, dbo.CTDT_MonHoc,
    dbo.MonTienQuyet, dbo.MonHoc, dbo.CTDT, dbo.Nganh, dbo.Khoa;
GO
HDR
miss=0
for f in "${FILES[@]}"; do
  [ -f "$f" ] || { echo "THIEU: $f"; miss=1; continue; }
  { printf '\n-- ===== %s =====\n' "$f"
    sed '1s/^\xEF\xBB\xBF//' "$f" | tr -d '\r' | case "$f" in
      # chi lay phan tao doi tuong, bo phan test cua TV2 khoi master
      02_objects_hoso.sql) sed '/PHAN 4: TEST CASE THANH CONG/,$d' ;;
      *) cat ;;
    esac
    printf '\nGO\n'; } >> "$OUT"
done
printf '\xEF\xBB\xBF' | cat - "$OUT" > "$OUT.tmp" && mv "$OUT.tmp" "$OUT"
[ $miss -eq 0 ] && echo "OK: sql/$OUT ($(wc -l < "$OUT") dong)" || echo "Chua du file"
