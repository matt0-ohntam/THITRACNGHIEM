using System;
using System.Data;
using TRAC_NGHIEM.DAL;
using TRAC_NGHIEM.Helpers;

namespace TRAC_NGHIEM.BLL
{
    public class NghiepVuThiBLL
    {
        private readonly NghiepVuThiDAL dal = new NghiepVuThiDAL();
        private static void Teacher() { SessionManager.EnsureGiaoVienPermission("Nghiệp vụ thi"); }
        private static void Student() { if (!SessionManager.IsLoggedIn || SessionManager.IsGiaoVien()) throw new UnauthorizedAccessException("Chỉ sinh viên được phép thi."); }
        public DataTable DanhSachCauHoi(string mon, string level, string tim) { Teacher(); return dal.DanhSachCauHoi(mon, level, tim); }
        public DataTable LuuCauHoi(int? id, string mon, string level, string content, string a, string b, string c, string d, string answer)
        {
            Teacher();
            if (string.IsNullOrWhiteSpace(mon) || string.IsNullOrWhiteSpace(content) || string.IsNullOrWhiteSpace(a) || string.IsNullOrWhiteSpace(b) || string.IsNullOrWhiteSpace(c) || string.IsNullOrWhiteSpace(d) || (level != "A" && level != "B" && level != "C") || (answer != "A" && answer != "B" && answer != "C" && answer != "D")) throw new ArgumentException("Vui lòng nhập đầy đủ câu hỏi hợp lệ.");
            return dal.LuuCauHoi(id, mon, level, content, a, b, c, d, answer);
        }
        public void XoaCauHoi(int id) { Teacher(); dal.XoaCauHoi(id); }
        public DataTable KiemTra(string mon, string level, short count) { Teacher(); return dal.KiemTra(mon, level, count); }
        public void DangKy(string lop, string mon, string level, short lan, short count, DateTime ngay, short minutes) { Teacher(); dal.DangKy(lop, mon, level, lan, count, ngay, minutes); }
        public DataTable DanhSachDangKy() { Teacher(); return dal.DanhSachDangKy(); }
        public DataTable LichThi() { Student(); return dal.LichThi(); }
        public DataSet BatDau(string mon, short lan, bool dungLai) { Student(); return dal.BatDau(mon, lan, dungLai); }
        public DataTable LuuDapAn(string mon, short lan, int cau, string dapAn) { Student(); return dal.LuuDapAn(mon, lan, cau, dapAn); }
        public DataTable NopBai(string mon, short lan) { Student(); return dal.NopBai(mon, lan); }
    }
}
