# Hệ Thống Quản Lý Thi Trắc Nghiệm PTIT (`TRAC_NGHIEM`)

Đồ án môn **Hệ Quản Trị Cơ Sở Dữ Liệu** (C# Windows Forms .NET Framework 4.8 + Microsoft SQL Server).

## 1. Kiến trúc & Điểm nổi bật

- **Bảo mật gốc SQL Server (Không dùng bảng `TAIKHOAN`):**
  - Xác thực trực tiếp bằng **SQL Server Authentication** theo từng người dùng (`MAGV` thuộc `role_GiaoVien`, `MASV` thuộc `role_SinhVien`).
  - Chuỗi kết nối động trong `TRAC_NGHIEM/DAL/DatabaseConnection.cs` (không lưu cứng tài khoản `sa` trong `App.config`).
  - Sử dụng **Certificate Signing** (`cert_QuanLyTaiKhoan_TracNghiem` và `cert_MasterBackupRestore_TracNghiem`) để ký các Stored Procedure quản trị tài khoản và Backup/Restore an toàn mà không cần cấp `sysadmin` cho từng giáo viên.
- **Tối ưu hóa truy vấn CSDL:**
  - Áp dụng phép **chọn/chiếu trước, phép kết sau** và **khử phép kết** cho các cột hằng số trên báo cáo (`sp_BaoCaoBangDiemMonHoc`, `N2_LichThi`, `sp_LayThongTinHeaderKetQua`, `SinhVienDAL.GetSinhVienByLop`).
  - Mệnh đề điều kiện **SARGable** (không bọc hàm `RTRIM` quanh cột khóa trong `WHERE`/`JOIN`), kết hợp hệ thống Nonclustered Covering Index và gợi ý `WITH (INDEX = ...)` giúp tối ưu thành `Index Seek`.
  - Loại bỏ toàn bộ truy vấn con tương quan (correlated subqueries) trong 4 View và thay vòng lặp `WHILE` cắt chuỗi `BAITHI` bằng truy vấn tập hợp.
- **Phòng thi chống gian lận phía Server (`N2_PhienThi`, `N2_CauThi`, `N2_*`):**
  - Định danh thí sinh bằng `SUSER_SNAME()`, lưu đề đã bốc, đáp án chọn từng câu và hạn chót `HANCHOT` ngay trên SQL Server; vào lại giữ nguyên đề và thời gian thực còn lại; ẩn tuyệt đối cột `DAP_AN` với client; trigger `tr_N2_BaoVeCauHoi` chặn sửa/xóa câu hỏi đã dùng.

---

## 2. Thứ tự chạy Script SQL (khi cài mới)

| Bước | File SQL | Mục đích |
|---|---|---|
| 1 | `sql/01_Setup_TRAC_NGHIEM.sql` | Khởi tạo DB `TRAC_NGHIEM`, 7 bảng gốc, Index, View, Trigger, SP Người 1, Certificate, Role và dữ liệu/Login mẫu |
| 2 | `sql/03_Backup_Restore.sql` | Thiết lập Certificate và 3 SP kiểm tra/phục hồi CSDL tại `master` |
| 3 | `sql/07_Nguoi2_HoanThien.sql` | Chạy trong DB `TRAC_NGHIEM`: tạo `N2_PhienThi`, `N2_CauThi`, trigger `tr_N2_BaoVeCauHoi`, các SP thi `N2_*` và phân quyền |
| 4 | `sql/02_Test_Database.sql` | *(Tùy chọn)* Script kiểm thử nhanh Views, SPs, Triggers và phân quyền |

> **Lưu ý:** `01_Setup_TRAC_NGHIEM.sql` có lệnh `DROP DATABASE` để dựng mới sạch từ đầu, chỉ chạy khi cài mới hoặc sau khi đã sao lưu dữ liệu.

---

## 3. Tài khoản mẫu (Môi trường học tập localhost)

| Vai trò | Tên đăng nhập (`SQL Login`) | Mật khẩu mặc định | Ghi chú |
|---|---|---|---|
| Giáo viên | `GV001`, `GV002`, `GV-8-4` | `123456` | `GV003`, `GV004` chưa cấp Login để demo tạo tài khoản |
| Sinh viên | `SV001` .. `SV006` | `123456` | `SV003` (lớp `CNTT01`) chưa có điểm `CSDL` lần 1 để test thi ngay |

---

## 4. Build & Kiểm thử tự động

```bat
"%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\MSBuild.exe" TRAC_NGHIEM.sln /p:Configuration=Debug /p:LangVersion=Default
TRAC_NGHIEM\bin\Debug\TRAC_NGHIEM.exe --self-test-all
```

---

## 5. Cấu trúc thư mục

```text
TRAC_NGHIEM.sln              Solution Visual Studio
TRAC_NGHIEM/                 Mã nguồn C# WinForms (Forms / BLL / DAL / Models / Helpers)
sql/                         4 script SQL cốt lõi (01_Setup, 02_Test, 03_Backup_Restore, 07_Nguoi2)
docs/                        Tài liệu phân tích, thiết kế, bảo vệ đồ án & tài liệu tối ưu truy vấn
backup/                      Bản sao lưu đầy đủ TRAC_NGHIEM_Full.bak
De2-ThiTN.doc                Đề bài gốc môn Hệ Quản Trị CSDL
phancongthitracnghiem.xlsx   Bảng phân công công việc nhóm
```
