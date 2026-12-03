# Bàn giao Người 2 cho AI/người merge

Phạm vi: nghiệp vụ 5 (nhập đề), 6 (chuẩn bị thi), 7 (thi). Không sửa đăng nhập, quản trị Lớp/Môn/Giáo viên/Sinh viên, báo cáo Người 1.

## File giao diện và tầng dữ liệu

| File | Trạng thái | Vai trò |
|---|---|---|
| `TRAC_NGHIEM/Forms/FrmBoDe.cs` | mới | Nhập/sửa/xóa/tìm câu hỏi; chọn môn/lớp có sẵn |
| `TRAC_NGHIEM/Forms/FrmDangKyThi.cs` | mới | Kiểm tra đủ đề, đăng ký lịch thi |
| `TRAC_NGHIEM/Forms/FrmThi.cs` | mới | Bắt đầu/tiếp tục, chọn lại đáp án, đồng hồ, nộp, hiện điểm |
| `TRAC_NGHIEM/BLL/NghiepVuThiBLL.cs` | mới | Kiểm tra quyền giáo viên/sinh viên trước khi gọi DAL |
| `TRAC_NGHIEM/DAL/NghiepVuThiDAL.cs` | mới | Gọi SP `N2_*` |
| `TRAC_NGHIEM/Forms/FrmMain.cs` | sửa nhỏ | 3 nút menu; giữ menu khi hủy đóng; đóng form con trước đăng xuất |
| `TRAC_NGHIEM/TRAC_NGHIEM.csproj` | sửa nhỏ | Thêm 5 file vào build |

Menu mới ghi `N2.1`, `N2.2`, `N2.3` để không trùng số với module 5–8 của Người 1. Chỉ giáo viên thấy `N2.1/N2.2`; chỉ sinh viên thấy `N2.3`.

## SQL

- `sql/04_NghiepVu_Nguoi2.sql`: **giữ nguyên byte-for-byte**, không sửa trong nhánh này.
- `sql/07_Nguoi2_HoanThien.sql`: bổ sung bảng `N2_PhienThi`, `N2_CauThi`, trigger bảo vệ câu đã dùng, các SP `N2_*`, DENY API cũ cho sinh viên và GRANT tối thiểu.
- Không chứa `USE`; chạy trong database đích **đã có** kết quả `01` và `04`. Không chạy `01` trên DB có dữ liệu.
- Trước khi cài DB thật phải backup và thử trên bản sao. Công cụ tham khảo: `tools/install_n2_transactional.ps1` chỉ nhận backup đã VERIFYONLY.
- `04` cũ có lỗi mẫu số chấm điểm; ứng dụng mới không gọi `sp_NopBaiVaChamDiem`. Không sửa `04` để tránh lệch bản gốc của thầy/bạn.

## Hành vi nghiệp vụ cần giữ khi merge

- Server xác định sinh viên bằng `SUSER_SNAME()`; không tin MASV/MAGV do client gửi.
- Đề được lưu khi bắt đầu, hạn chót tính phía server; vào lại không đổi đề/gia hạn.
- Chấm mọi câu của đề: câu trắng tính sai; điểm = số đúng / tổng số câu × 10.
- Nộp lặp/đổi bài đã nộp bị từ chối. Lần 2 có tùy chọn dùng lại đề lần 1, vẫn giữ điểm lần 1.
- Đủ câu cùng trình độ dùng 100% cùng trình độ; thiếu mới trộn ceil(70%) cùng trình độ + phần còn lại thấp hơn, không trùng câu.
- Câu đã dùng/đã có trong lịch sử không được sửa/xóa.
- Không có scheduler phía SQL Server: hết giờ khi client còn chạy sẽ tự nộp; nếu mất client, server chốt khi client kết nối lại.
- `BAITHI` giữ dạng `CAUHOI:DAPAN;...` tương thích báo cáo; câu trắng lưu `X`.

## Kiểm thử đã chạy trước giao commit

```powershell
python tools\n2_runtime_test.py
powershell -NoProfile -STA -ExecutionPolicy Bypass -File tools\n2_ui_smoke.ps1
powershell -NoProfile -STA -ExecutionPolicy Bypass -File tools\n2_live_ui_smoke.ps1
```

- SQL cô lập: PASS chấm điểm/trắng, tỷ lệ đề, tiếp tục, hạn chót, nộp lặp, quyền, dùng lại đề, báo cáo, bảo vệ lịch sử. DB test `N2TEST_*` tự xóa.
- UI: dựng/bố cục 3 form PASS; tải dữ liệu thật bằng login `GV001`, `SV001` khi chạy trên máy tác giả. Script live chỉ đọc; máy khác cần tài khoản tương ứng.
- Build Release bằng MSBuild .NET Framework 4.8 PASS (cảnh báo ToolsVersion 15.0 → toolset 4.0).

Chưa kiểm thử: thao tác tay toàn bộ trên mọi DPI/màn hình, tải đồng thời nhiều sinh viên, deploy mạng thật.

## Tài liệu

`README.md`, `HUONG_DAN_CHAY_VA_HOC.md`. Tài khoản/mật khẩu mẫu trong hướng dẫn chỉ dùng local, phải đổi trước khi dùng chung.
