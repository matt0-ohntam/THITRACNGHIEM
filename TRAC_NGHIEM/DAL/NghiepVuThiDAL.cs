using System;
using System.Data;
using System.Data.SqlClient;

namespace TRAC_NGHIEM.DAL
{
    public class NghiepVuThiDAL
    {
        private static SqlParameter P(string name, SqlDbType type, object value)
        {
            return new SqlParameter(name, type) { Value = value ?? DBNull.Value };
        }
        private static DataTable Query(string name, params SqlParameter[] p)
        {
            return DatabaseConnection.ExecuteQuery("dbo." + name, CommandType.StoredProcedure, p);
        }
        public DataTable DanhSachCauHoi(string mon, string trinhDo, string tim)
        {
            return Query("sp_LayDanhSachCauHoi", P("@MAMH", SqlDbType.NChar, mon), P("@TRINHDO", SqlDbType.NChar, trinhDo), P("@TIM", SqlDbType.NVarChar, tim));
        }
        public DataTable LuuCauHoi(int? id, string mon, string level, string content, string a, string b, string c, string d, string answer)
        {
            return Query("sp_LuuCauHoi", P("@CAUHOI", SqlDbType.Int, id), P("@MAMH", SqlDbType.NChar, mon), P("@TRINHDO", SqlDbType.NChar, level), P("@NOIDUNG", SqlDbType.NVarChar, content), P("@A", SqlDbType.NVarChar, a), P("@B", SqlDbType.NVarChar, b), P("@C", SqlDbType.NVarChar, c), P("@D", SqlDbType.NVarChar, d), P("@DAP_AN", SqlDbType.NChar, answer));
        }
        public void XoaCauHoi(int id) { Query("sp_XoaCauHoi", P("@CAUHOI", SqlDbType.Int, id)); }
        public DataTable KiemTra(string mon, string level, short count) { return Query("sp_KiemTraSoLuongDeThi", P("@MAMH", SqlDbType.NChar, mon), P("@TRINHDO", SqlDbType.NChar, level), P("@SOCAU", SqlDbType.SmallInt, count)); }
        public void DangKy(string lop, string mon, string level, short lan, short count, DateTime ngay, short minutes)
        {
            Query("sp_DangKyThi", P("@MALOP", SqlDbType.NChar, lop), P("@MAMH", SqlDbType.NChar, mon), P("@TRINHDO", SqlDbType.NChar, level), P("@LAN", SqlDbType.SmallInt, lan), P("@SOCAU", SqlDbType.SmallInt, count), P("@NGAYTHI", SqlDbType.DateTime, ngay), P("@THOIGIAN", SqlDbType.SmallInt, minutes));
        }
        public DataTable DanhSachDangKy() { return Query("sp_LayDanhSachDangKyThi"); }
        public DataTable LichThi() { return Query("sp_LayLichThiCuaSinhVien"); }
        public DataSet BatDau(string mon, short lan, bool dungLai)
        {
            DataSet result = new DataSet();
            using (SqlConnection conn = DatabaseConnection.GetConnection())
            using (SqlCommand cmd = new SqlCommand("dbo.sp_BatDauThi", conn))
            using (SqlDataAdapter adapter = new SqlDataAdapter(cmd))
            {
                cmd.CommandType = CommandType.StoredProcedure;
                cmd.Parameters.Add(P("@MAMH", SqlDbType.NChar, mon));
                cmd.Parameters.Add(P("@LAN", SqlDbType.SmallInt, lan));
                cmd.Parameters.Add(P("@DUNG_LAI", SqlDbType.Bit, dungLai));
                conn.Open(); adapter.Fill(result);
            }
            return result;
        }
        public DataTable LuuDapAn(string mon, short lan, int cau, string dapAn) { return Query("sp_LuuDapAnThi", P("@MAMH", SqlDbType.NChar, mon), P("@LAN", SqlDbType.SmallInt, lan), P("@CAUHOI", SqlDbType.Int, cau), P("@DAPAN", SqlDbType.NChar, dapAn)); }
        public DataTable NopBai(string mon, short lan) { return Query("sp_NopBaiThi", P("@MAMH", SqlDbType.NChar, mon), P("@LAN", SqlDbType.SmallInt, lan)); }
    }
}
