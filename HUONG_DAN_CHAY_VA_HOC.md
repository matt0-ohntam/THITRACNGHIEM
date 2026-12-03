# Chạy, deploy và học phần Người 2

## Chạy trên máy hiện tại

Mở `TRAC_NGHIEM/bin/Release/TRAC_NGHIEM.exe` (Windows, .NET Framework 4.8).

Tài khoản mẫu chỉ dùng học tập trên localhost:

| Vai trò | Login | Mật khẩu |
|---|---|---|
| Giáo viên | `GV001` | `ThiTN!2026-Gv001` |
| Sinh viên | `SV001` | `ThiTN!2026-Sv001` |

Đổi mật khẩu trước khi đưa lên máy dùng chung hoặc mở truy cập mạng. Không dùng tài khoản mẫu cho dữ liệu thật. Không cấp sysadmin cho ứng dụng.

1. Đăng nhập giáo viên: mở Ngân hàng câu hỏi, kiểm tra 12 câu mẫu / 5 môn học.
2. Chuẩn bị thi: có lịch CSDL, lớp CNTT01, lần 1, trình độ A, 10 câu, 15 phút. Mẫu có 7 câu A + 3 câu B, đủ thi.
3. Đăng xuất, đăng nhập sinh viên SV001. Mở Thi, chọn lịch, Bắt đầu.
4. Chọn đáp án; Câu trước/Câu sau để sửa. Mỗi lựa chọn được lưu server. Đóng rồi vào lại giữ đề/hạn chót.
5. Nộp bài hoặc hết giờ: hiện điểm, lưu đủ câu, câu trắng tính sai. Bài đã nộp không thi lại cùng môn/lần. Muốn thử lại, đăng ký lần 2; không xóa điểm để thử.

Không tự tạo điểm giả trong DB chính. Kiểm thử chấm điểm sử dụng DB tạm.

## Deploy

- Đây là ứng dụng WinForms, không phải web: chép toàn bộ thư mục Release sang máy Windows có .NET Framework 4.8.
- Cấu hình máy SQL tại `TRAC_NGHIEM.exe.config`, thuộc tính `Data Source`; không ghi mật khẩu cố định vào config.
- Sao lưu DB bằng SQL Server trước khi chuyển máy. Khôi phục phải được chủ máy cho phép; ánh xạ SQL Login/User tương ứng, giữ đúng role `role_GiaoVien` / `role_SinhVien`. Backup DB không chứa server login.
- Máy có DB hiện hữu: không chạy `01_Setup_TRAC_NGHIEM.sql` vì script xóa DB. Schema/SP phần nền phải có trước khi áp dụng `sql/07_Nguoi2_HoanThien.sql`; kiểm thử trên bản sao trước.
- Script `tools/create_local_demo_accounts.ps1` chỉ phục vụ máy hiện tại sau phê duyệt rõ ràng; có thao tác trigger cấp server. Không tự chạy trên server deploy.
- Bản phát hành không tự chứa DB hoặc tự tạo tài khoản trên máy khác. Người quản trị cấu hình SQL Server, tài khoản và mạng.

## Đọc code theo luồng

`Forms/FrmBoDe.cs`, `FrmDangKyThi.cs`, `FrmThi.cs` gọi `BLL/NghiepVuThiBLL.cs`, rồi `DAL/NghiepVuThiDAL.cs`, cuối cùng SP trong `sql/07_Nguoi2_HoanThien.sql`.

- Nhập đề: N2_DanhSachCauHoi / N2_LuuCauHoi / N2_XoaCauHoi.
- Chuẩn bị: N2_KiemTraDe / N2_DangKyThi / N2_DanhSachDangKy.
- Thi: N2_LichThi / N2_BatDau / N2_LuuDapAn / N2_NopBai; N2_ChamNoiBo chỉ được gọi nội bộ.
- N2_PhienThi giữ đề/hạn chót; N2_CauThi giữ nội dung, đáp án và lựa chọn. Không gửi đáp án đúng cho client khi thi.
- Điểm = số đúng / tổng số câu của đề * 10. Server xác định sinh viên từ SQL Login, không tin MASV client.
- Đủ câu cùng trình độ: 100% cùng trình độ. Không đủ: ceil(70%) cùng trình độ, phần còn lại thấp hơn. Đề không trùng câu.
- Câu đã dùng không sửa/xóa để giữ báo cáo lịch sử.
- Timer tự nộp khi ứng dụng hoạt động. Nếu client mất kết nối/tắt, server không có scheduler: chốt bài khi client gọi lại, không cho sửa sau hạn.

## Kiểm tra đã chạy

```powershell
python tools\n2_runtime_test.py
powershell -NoProfile -STA -ExecutionPolicy Bypass -File tools\n2_ui_smoke.ps1
powershell -NoProfile -STA -ExecutionPolicy Bypass -File tools\n2_live_ui_smoke.ps1
```

SQL test tạo/xóa DB N2TEST riêng; cần quyền Windows quản trị SQL và login test hiện hữu `sv`, `GV01`. Live UI smoke chỉ đọc dữ liệu: giáo viên tải 12 câu/5 môn/1 lịch, sinh viên tải 1 lịch. Không thay thế kiểm thử thủ công mọi thao tác và DPI.

Build Release thành công bằng MSBuild .NET Framework 4.8; có cảnh báo ToolsVersion 15.0 được thay bằng toolset 4.0 trên máy hiện tại.
