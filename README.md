# Hệ Thống Thi Trắc Nghiệm – TRAC_NGHIEM

Đồ án môn Hệ Quản Trị CSDL (PTIT). Kho gồm **2 phần tách biệt**:

| Phần | Nội dung | Người phụ trách |
|---|---|---|
| Ứng dụng WinForms (.NET Framework 4.8) | Đăng nhập, quản lý Lớp / Sinh viên / Giáo viên / Môn học / Tài khoản | Người 1 |
| SQL nghiệp vụ thi (`sql/`) | Ngân hàng câu hỏi, đăng ký thi, bốc đề 7/3, chấm điểm | Người 2 |

Hợp đồng tích hợp bảng/khóa ngoại: [`DATABASE_CONTRACT.md`](DATABASE_CONTRACT.md).
Bảy bảng gốc do `sql/01_Setup_TRAC_NGHIEM.sql` tạo; `07` bổ sung bảng phiên thi và câu thi.

---

## 1. Thứ tự chạy script SQL

| # | File | Bắt buộc? | Ghi chú |
|---|---|---|---|
| 1 | `sql/01_Setup_TRAC_NGHIEM.sql` | ✅ | **XÓA và tạo lại** database `TRAC_NGHIEM`, nạp dữ liệu mẫu + tài khoản |
| 2 | `sql/04_NghiepVu_Nguoi2.sql` | ✅ | Nghiệp vụ 5–7: 9 SP + 1 function. Không tạo bảng, chạy lại được |
| 3 | `sql/05_DuLieuMau_Test.sql` | ⬜ Tùy chọn | Thêm 90 câu mẫu CSDL/MMT/CTDL + 2 lớp thử nghiệm. Chỉ thêm, không xóa |
| 4 | `sql/06_Smoke_Test_NghiepVu.sql` | ⬜ Tùy chọn | Smoke check nghiệp vụ, mọi thay đổi `ROLLBACK` |
| – | `sql/02_Test_Database.sql` | ⬜ | Kiểm thử phần Người 1 (View/SP/Trigger). Cần chạy **sau 01** |
| – | `sql/03_Backup_Restore.sql` | ⬜ | Mẫu BACKUP/RESTORE; sửa đường dẫn `C:\THITRACNGHIEM\backup\...` trước khi chạy |

### Cảnh báo cài đặt
`01` xóa và tạo lại database; `04` chứa `USE [TRAC_NGHIEM]` và bản gốc chưa an toàn cho sinh viên. Không chạy `01`, `05`, `06` trên dữ liệu thực. Cài mới chỉ trên hệ thống được phép, sau sao lưu và thử nghiệm: schema `01` đã có, chạy `04`, sau đó chạy `07_Nguoi2_HoanThien.sql` trong đúng database đích; `07` không có `USE`. Với database đang có dữ liệu, không chạy `01`; phải rà soát schema, quyền và tính tương thích trước khi áp dụng. Đã cài `07` vào localhost ngày 04/12/2026 sau backup COPY_ONLY và VERIFYONLY WITH CHECKSUM; bảy bảng gốc có count/checksum trước và sau giống nhau. Backup: `C:\Program Files\Microsoft SQL Server\MSSQL16.MSSQLSERVER\MSSQL\Backup\TRAC_NGHIEM_N2_20261204_054936_248.bak`. Đã khôi phục riêng dữ liệu mẫu từ script gốc: 5 môn học, 12 câu hỏi, 1 lịch thi; không nạp điểm giả. Công cụ `tools/restore_missing_sample_data.py` sao lưu trước khi nạp, chỉ thêm bản ghi thiếu. Đã tạo tài khoản mẫu GV001/SV001, gán đúng role và kiểm tra kết nối SQL Authentication thực tế. Trigger server chặn CREATE LOGIN chỉ tạm tắt trong lúc cấp tài khoản, đã bật lại. Hướng dẫn chạy, deploy, mật khẩu mẫu và học code: [HUONG_DAN_CHAY_VA_HOC.md](HUONG_DAN_CHAY_VA_HOC.md).

Giáo viên chọn môn học/lớp có sẵn khi nhập đề và đăng ký thi; database đã có 5 môn học mẫu. `07` lưu phiên, câu hỏi, đáp án và hạn chót trên server; chấm hết giờ khi client kết nối lại hoặc nộp, không có tác vụ nền. Giữ câu đã phát không cho sửa/xóa để báo cáo cũ nối với BODE. Lần 2 có thể bốc độc lập hoặc chọn lại đề lần 1 nếu đủ điều kiện về số câu và trình độ; điểm lần 1 được giữ nguyên. Kiểm thử cô lập: `python tools\n2_runtime_test.py` (cần SQL Server local, sysadmin Windows, login `sv` và `GV01`; script chỉ tạo/xóa DB ngẫu nhiên tiền tố `N2TEST_`).

### Yêu cầu phiên bản SQL Server
| Script | Yêu cầu |
|---|---|
| `01`, `05` | SQL Server 2016 SP1 trở lên (`CREATE OR ALTER`) + database compatibility level ≥ 130 |
| `04` | SQL Server 2016 SP1 trở lên (`CREATE OR ALTER`, `STRING_SPLIT`, `TRY_CAST`, `CEILING`) + compatibility ≥ 130 |
| `06` | SQL Server **2017** trở lên (`STRING_AGG`); dùng chung `SET ANSI_NULLS/QUOTED_IDENTIFIER` như `04` |


---

## 2. Cảnh báo dữ liệu mẫu

- `01_Setup` **DROP DATABASE `TRAC_NGHIEM`** (kể cả dữ liệu thật nếu trùng tên). Sao lưu trước khi chạy.
- Tài khoản mẫu (`admin`, `gv002`, `SV001`…`SV006`) mật khẩu `123456`, lưu SHA-256. **Không dùng cho môi trường thật.**
- `05_DuLieuMau_Test` chỉ dành cho máy học tập: thêm câu hỏi có tiền tố `[CSDL]/[MMT]/[CTDL]` và lớp `TD20CN1/TD20VT1`. Chạy lại không nhân đôi (kiểm tra theo `NOIDUNG`).
- `06_Smoke_Test_NghiepVu` tạo dữ liệu tạm tiền tố `SMK*` rồi `ROLLBACK`; nếu script bị hủy giữa chừng, đóng kết nối để SQL Server rollback. Lỗi không mong đợi trong `CATCH` được `ROLLBACK` rồi `THROW` lại (sqlcmd `-b` báo fail).

---

## 3. Nghiệp vụ Người 2 (trong `sql/04_NghiepVu_Nguoi2.sql`)

| Nghiệp vụ | Object |
|---|---|
| 5 – Nhập đề | `sp_ThemCauHoi`, `sp_SuaCauHoi`, `sp_XoaCauHoi`, `sp_LayDanhSachBoDe` |
| 6 – Chuẩn bị thi | `fn_KiemTraSoLuongCauHoi` (TVF, cột `HOP_LE`), `sp_KiemTraChiTietSoLuongDeThi`, `sp_DangKyThi` |
| 7 – Tổ chức thi | `sp_LayThongTinThi`, `sp_LayDeThi`, `sp_NopBaiVaChamDiem` |

Quy ước dữ liệu:
- `BAITHI` dùng dạng `CAUHOI:DAPAN;...`, nhưng bản `04` hiện tại chỉ lưu các câu client gửi hợp lệ; không tự bổ sung câu bỏ trống.
- `@DANH_SACH_CAUHOI` trong `sp_NopBaiVaChamDiem` là tùy chọn, không xác thực đề đã phát và không xác thực danh tính sinh viên theo login.
- Lỗi chấm điểm: mẫu số là số câu client gửi, không phải tổng số câu đã đăng ký. Bài không có câu trả lời bị từ chối. Không dùng để tổ chức thi thật.
- Bản `04` yêu cầu tỷ lệ cố định: A = ⌈70%⌉ câu A + phần còn lại B/C; B = ⌈70%⌉ câu B + phần còn lại C; C = 100% câu C. `07` chọn dùng 100% cùng trình độ nếu đủ, nếu không mới áp dụng tỷ lệ này; đây là lựa chọn diễn giải, không khẳng định đề bắt buộc.
- So sánh mã dùng `RTRIM` vì các cột mã là `NCHAR` đệm khoảng trắng.

### Giới hạn tin cậy
Các cảnh báo trên áp dụng cho `04` cũ, không phải các thủ tục `N2_*` của `07`. `07` lưu đề và hạn chót trên server, chặn sinh viên gọi thủ tục cũ; tài khoản đặc quyền ngoài mô hình bảo mật ứng dụng.


---

## 4. Build ứng dụng (Visual Studio)

- Yêu cầu: **Visual Studio 2022** (workload *.NET desktop development*), **.NET Framework 4.8 Developer Pack**, SQL Server (Express/Developer).
- Mở `TRAC_NGHIEM.sln` → chọn `Debug` → `Build Solution`.
- Chuỗi kết nối: `TRAC_NGHIEM\App.config` → `TRAC_NGHIEM_DB` (`Data Source=localhost;Initial Catalog=TRAC_NGHIEM;Integrated Security=True`).
- Dòng lệnh không cần VS (chỉ máy có MSBuild .NET Framework):
  ```bat
  "%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\MSBuild.exe" TRAC_NGHIEM.sln /p:Configuration=Debug /p:LangVersion=Default
  ```
  (`/p:LangVersion=Default` cần cho MSBuild cũ; trong VS 2022 không cần.)

---

## 5. Giới hạn kiểm chứng (đọc trước khi báo cáo)

- `tools/n2_runtime_test.py`: kiểm thử SQL trên database tạm, gồm chấm điểm, quyền cơ bản, tiếp tục, dùng lại đề và báo cáo bài trắng; không phủ mọi tình huống đồng thời.
- `tools/n2_ui_smoke.ps1`: khởi tạo, bố trí ba form với dữ liệu phiên giả; chưa kiểm thử thao tác UI end-to-end, DPI cao, lỗi mạng hoặc xác nhận đóng form.
- Hết giờ khi client mất kết nối chỉ được chấm khi client gọi lại; không có SQL Agent. Chưa kiểm thử collation khác.


---

## 6. Cấu trúc thư mục

```
TRAC_NGHIEM.sln              Solution WinForms
TRAC_NGHIEM/                 Mã nguồn C# (DAL/BLL/Forms/Models/Helpers)
sql/01_Setup_TRAC_NGHIEM.sql Bảng, view, trigger, SP Người 1, dữ liệu mẫu
sql/02_Test_Database.sql     Test phần Người 1
sql/03_Backup_Restore.sql    Mẫu backup/restore
sql/04_NghiepVu_Nguoi2.sql   Nghiệp vụ 5–7 (Người 2)
sql/05_DuLieuMau_Test.sql    Bộ đề mẫu 90 câu (tùy chọn)
sql/06_Smoke_Test_NghiepVu.sql Smoke check nghiệp vụ, rollback
DATABASE_CONTRACT.md         Hợp đồng tích hợp CSDL
docs/                        Tài liệu phân tích & thiết kế
tools/check_sql_offline.py   Kiểm cấu trúc SQL offline (stdlib, không phải parser)
```
