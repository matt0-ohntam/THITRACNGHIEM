using System;
using System.Data;
using System.Data.SqlClient;
using TRAC_NGHIEM.Helpers;
using TRAC_NGHIEM.Models;

namespace TRAC_NGHIEM.DAL
{
    /// <summary>
    /// Lớp truy cập dữ liệu Sinh viên (Bảng SINHVIEN & View vw_DanhSachSinhVienTheoLop).
    /// Sử dụng Parameterized Query đúng kiểu dữ liệu cột và không truy vấn bảng TAIKHOAN.
    /// </summary>
    public class SinhVienDAL
    {
        public DataTable GetSinhVienByLop(string maLop)
        {
            // Tối ưu: Khử phép kết LOP (truy vấn TENLOP riêng 1 dòng) + Chọn/chiếu trước kết sau với WITH (INDEX = IX_SinhVien_MaLop_DaXoa)
            const string sql = @"
                DECLARE @TenLop NVARCHAR(40);
                SELECT @TenLop = TENLOP FROM dbo.LOP WHERE MALOP = @MaLop;

                SELECT
                    RTRIM(sv.MASV) AS MASV,
                    sv.HO,
                    sv.TEN,
                    (sv.HO + N' ' + sv.TEN) AS HOTEN,
                    sv.NGAYSINH,
                    sv.DIACHI,
                    RTRIM(sv.MALOP) AS MALOP,
                    ISNULL(@TenLop, N'') AS TENLOP,
                    ISNULL(bd.SO_LAN_THI, 0) AS SO_LAN_THI
                FROM (
                    SELECT MASV, HO, TEN, NGAYSINH, DIACHI, MALOP
                    FROM dbo.SINHVIEN WITH (INDEX = IX_SinhVien_MaLop_DaXoa)
                    WHERE MALOP = @MaLop AND DAXOA = 0
                ) sv
                LEFT JOIN (
                    SELECT MASV, COUNT(*) AS SO_LAN_THI
                    FROM dbo.BANGDIEM
                    GROUP BY MASV
                ) bd ON sv.MASV = bd.MASV
                ORDER BY sv.TEN ASC, sv.HO ASC, sv.MASV ASC;";

            SqlParameter param = new SqlParameter("@MaLop", SqlDbType.NChar, 8)
            {
                Value = (maLop ?? string.Empty).Trim().ToUpperInvariant()
            };

            return DatabaseConnection.ExecuteQuery(sql, CommandType.Text, param);
        }

        public DataTable GetAllSinhVien()
        {
            const string sql = @"
                SELECT MASV, HO, TEN, HOTEN, NGAYSINH, DIACHI, MALOP, TENLOP, SO_LAN_THI
                FROM dbo.vw_DanhSachSinhVienTheoLop
                ORDER BY MALOP ASC, TEN ASC, HO ASC;";
            return DatabaseConnection.ExecuteQuery(sql, CommandType.Text);
        }

        public DataTable SearchSinhVien(string maLop, string keyword)
        {
            const string sql = @"
                SELECT MASV, HO, TEN, HOTEN, NGAYSINH, DIACHI, MALOP, TENLOP, SO_LAN_THI
                FROM dbo.vw_DanhSachSinhVienTheoLop
                WHERE (@MaLop = N'' OR MALOP = @MaLop)
                  AND (MASV LIKE @Keyword OR HO LIKE @Keyword OR TEN LIKE @Keyword OR HOTEN LIKE @Keyword)
                ORDER BY MALOP ASC, TEN ASC, HO ASC;";

            SqlParameter[] parameters = new SqlParameter[]
            {
                new SqlParameter("@MaLop", SqlDbType.NVarChar, 8) { Value = (maLop ?? string.Empty).Trim().ToUpperInvariant() },
                new SqlParameter("@Keyword", SqlDbType.NVarChar, 60) { Value = "%" + (keyword ?? string.Empty).Trim() + "%" }
            };

            return DatabaseConnection.ExecuteQuery(sql, CommandType.Text, parameters);
        }

        public DataTable GetDeletedSinhVien(string maLop)
        {
            const string sql = @"
                SELECT RTRIM(MASV) AS MASV, HO, TEN, (HO + N' ' + TEN) AS HOTEN, NGAYSINH, DIACHI, RTRIM(MALOP) AS MALOP
                FROM dbo.SINHVIEN
                WHERE (@MaLopClean = N'' OR MALOP = @MaLop)
                  AND DAXOA = 1
                ORDER BY MASV ASC;";

            string cleanLop = (maLop ?? string.Empty).Trim().ToUpperInvariant();
            SqlParameter[] parameters = new SqlParameter[]
            {
                new SqlParameter("@MaLopClean", SqlDbType.NVarChar, 8) { Value = cleanLop },
                new SqlParameter("@MaLop", SqlDbType.NChar, 8) { Value = cleanLop }
            };

            return DatabaseConnection.ExecuteQuery(sql, CommandType.Text, parameters);
        }

        public void InsertSinhVien(SinhVien sv)
        {
            SqlParameter[] parameters = new SqlParameter[]
            {
                new SqlParameter("@MaSV", SqlDbType.NChar, 8) { Value = sv.MaSV.Trim().ToUpperInvariant() },
                new SqlParameter("@Ho", SqlDbType.NVarChar, 40) { Value = sv.Ho.Trim() },
                new SqlParameter("@Ten", SqlDbType.NVarChar, 10) { Value = sv.Ten.Trim() },
                new SqlParameter("@NgaySinh", SqlDbType.DateTime) { Value = sv.NgaySinh.HasValue ? (object)sv.NgaySinh.Value : DBNull.Value },
                new SqlParameter("@DiaChi", SqlDbType.NVarChar, 40) { Value = string.IsNullOrWhiteSpace(sv.DiaChi) ? (object)DBNull.Value : sv.DiaChi.Trim() },
                new SqlParameter("@MaLop", SqlDbType.NChar, 8) { Value = sv.MaLop.Trim().ToUpperInvariant() },
                new SqlParameter("@MatKhauMacDinh", SqlDbType.NVarChar, 100) { Value = SecurityHelper.DefaultStudentPasswordPlain }
            };

            DatabaseConnection.ExecuteNonQuery("dbo.sp_ThemSinhVien", CommandType.StoredProcedure, parameters);
        }

        public void UpdateSinhVien(SinhVien sv)
        {
            SqlParameter[] parameters = new SqlParameter[]
            {
                new SqlParameter("@MaSV", SqlDbType.NChar, 8) { Value = sv.MaSV.Trim().ToUpperInvariant() },
                new SqlParameter("@Ho", SqlDbType.NVarChar, 40) { Value = sv.Ho.Trim() },
                new SqlParameter("@Ten", SqlDbType.NVarChar, 10) { Value = sv.Ten.Trim() },
                new SqlParameter("@NgaySinh", SqlDbType.DateTime) { Value = sv.NgaySinh.HasValue ? (object)sv.NgaySinh.Value : DBNull.Value },
                new SqlParameter("@DiaChi", SqlDbType.NVarChar, 40) { Value = string.IsNullOrWhiteSpace(sv.DiaChi) ? (object)DBNull.Value : sv.DiaChi.Trim() },
                new SqlParameter("@MaLop", SqlDbType.NChar, 8) { Value = sv.MaLop.Trim().ToUpperInvariant() }
            };

            DatabaseConnection.ExecuteNonQuery("dbo.sp_CapNhatSinhVien", CommandType.StoredProcedure, parameters);
        }

        public void SoftDeleteSinhVien(string maSV)
        {
            SqlParameter param = new SqlParameter("@MaSV", SqlDbType.NChar, 8)
            {
                Value = maSV.Trim().ToUpperInvariant()
            };

            DatabaseConnection.ExecuteNonQuery("dbo.sp_XoaSinhVien", CommandType.StoredProcedure, param);
        }

        public void RestoreSinhVien(string maSV)
        {
            SqlParameter param = new SqlParameter("@MaSV", SqlDbType.NChar, 8)
            {
                Value = maSV.Trim().ToUpperInvariant()
            };

            DatabaseConnection.ExecuteNonQuery("dbo.sp_PhucHoiSinhVien", CommandType.StoredProcedure, param);
        }

        public void HardDeleteSinhVienIfUnused(string maSV)
        {
            SqlParameter param = new SqlParameter("@MaSV", SqlDbType.NChar, 8)
            {
                Value = maSV.Trim().ToUpperInvariant()
            };

            DatabaseConnection.ExecuteNonQuery("dbo.sp_HoanTacThemSinhVien", CommandType.StoredProcedure, param);
        }
    }
}
