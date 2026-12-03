# Tra cứu nhanh Stored Procedures

Đọc file này trước khi trả lời câu hỏi về SQL; chỉ mở thân SP khi cần chi tiết. Không cần quét lại toàn repo. Ghi nhận theo code local ngày 2026-11-06; số dòng có thể đổi khi sửa code. Tài liệu giúp giảm đọc lại, không bảo đảm không tốn quota.

## Nguồn và trạng thái

- `sql/01_Setup_TRAC_NGHIEM.sql`: 18 SP gốc, 4 view, 2 trigger; sở hữu toàn bộ schema.
- `sql/04_NghiepVu_Nguoi2.sql`: 9 SP + 1 inline table-valued function (bản sửa 2026-11-06, chưa commit/push).
- Tổng: **27 SP + 1 function** (18 SP ở `01` + 9 SP ở `04`; thêm 1 TVF ở `04`). Backup/restore ở `sql/03_Backup_Restore.sql` là lệnh SQL, không phải SP tự định nghĩa.
- WinForms .NET Framework 4.8 mới có phần quản trị Người 1. Chưa có UI nghiệp vụ thi Người 2.
- Hỏi hành vi hiện tại: trả theo code, không nhầm yêu cầu dự kiến với chức năng đã có.
- Bản 2026-11-06 đã siết chấm điểm, `sp_LayDeThi`, smoke và mô tả phiên bản; giới hạn còn lại (không có đề/phiên thi phía server) ở cuối file. **Chưa chạy runtime**, chưa coi là sẵn sàng triển khai.

## Người 1 — `sql/01_Setup_TRAC_NGHIEM.sql`

| SP / dòng | Tham số chính | Hành vi thực tế |
|---|---|---|
| `sp_DangNhap` :375 | `@TenDangNhap`, `@MatKhauHash` | Tìm username hoặc MASV đối với SINHVIEN; trả quyền, trạng thái, mã GV/SV, họ tên, lớp, SV_DAXOA, KHOP_MATKHAU. Không tự từ chối bằng WHERE khi sai mật khẩu/khóa; bên gọi phải kiểm tra các cột kết quả. |
| `sp_ThemMonHoc` :412 | `@MaMH`, `@TenMH` | Trim, uppercase mã; chặn rỗng, mã đang dùng/mã đã xóa mềm, tên đang hoạt động trùng; INSERT DAXOA=0. |
| `sp_CapNhatMonHoc` :451 | `@MaMH`, `@TenMH` | Chỉ sửa môn chưa xóa; chặn tên trùng môn khác, kể cả môn đã xóa; UPDATE TENMH. |
| `sp_XoaMonHoc` :479 | `@MaMH` | Chặn nếu không tồn tại/đã xóa hoặc có BODE, GIAOVIEN_DANGKY, BANGDIEM; UPDATE DAXOA=1, không DELETE. |
| `sp_PhucHoiMonHoc` :507 | `@MaMH` | Chỉ phục hồi môn DAXOA=1; UPDATE DAXOA=0. |
| `sp_ThemLop` :527 | `@MaLop`, `@TenLop` | Chuẩn hóa mã/tên; chặn trùng mã/tên; INSERT LOP. |
| `sp_CapNhatLop` :553 | `@MaLop`, `@TenLop` | Chặn mã không tồn tại, tên trùng lớp khác; UPDATE TENLOP. |
| `sp_XoaLop` :580 | `@MaLop` | Chặn SV đang học, lịch thi, cả hồ sơ SV đã xóa mềm còn thuộc lớp; DELETE cứng LOP. Không tự xóa SV. |
| `sp_ThemSinhVien` :611 | `@MaSV`, `@Ho`, `@Ten`, `@NgaySinh=NULL`, `@DiaChi=NULL`, `@MaLop`, `@MatKhauMacDinh` | Kiểm tra lớp, mã SV đang dùng/đã xóa; transaction thêm SINHVIEN và tạo TAIKHOAN nếu username MASV chưa có. Mật khẩu đầu vào là hash; quyền SINHVIEN, trạng thái 1. |
| `sp_CapNhatSinhVien` :672 | `@MaSV`, `@Ho`, `@Ten`, `@NgaySinh=NULL`, `@DiaChi=NULL`, `@MaLop` | Chỉ SV chưa xóa, lớp đích phải tồn tại; sửa hồ sơ/lớp, không đổi MASV. |
| `sp_XoaSinhVien` :710 | `@MaSV` | Chặn SV không tồn tại/đã xóa hoặc có BANGDIEM; transaction UPDATE DAXOA=1; trigger khóa tài khoản. |
| `sp_PhucHoiSinhVien` :749 | `@MaSV` | Chỉ SV đã xóa; transaction UPDATE DAXOA=0; trigger mở tài khoản. |
| `sp_ThemGiaoVien` :782 | `@MaGV`, `@Ho`, `@Ten`, `@SoDTLL=NULL`, `@DiaChi=NULL` | Chặn trùng mã; INSERT GIAOVIEN. Không tự tạo tài khoản. |
| `sp_CapNhatGiaoVien` :806 | Như thêm GV | Kiểm tra tồn tại; sửa họ/tên/điện thoại/địa chỉ. |
| `sp_XoaGiaoVien` :834 | `@MaGV` | Chặn có BODE, lịch thi, hoặc tài khoản liên kết; DELETE cứng GIAOVIEN. |
| `sp_TaoTaiKhoanGiaoVien` :864 | `@NguoiThucHien`, `@MaGV`, `@TenDangNhap`, `@MatKhauHash`, `@TrangThai=1` | Người thực hiện phải là tài khoản GIANGVIEN hoạt động; GV tồn tại, chưa có tài khoản; username không trùng tài khoản/MASV; transaction INSERT quyền GIANGVIEN. Danh tính người thực hiện lấy từ tham số, không phải xác thực SQL độc lập. |
| `sp_DoiMatKhau` :929 | `@TenDangNhap`, `@MatKhauHienTaiHash`, `@MatKhauMoiHash` | Chỉ GIANGVIEN hoạt động; kiểm tra hash cũ, hash mới khác cũ; UPDATE MATKHAU. Không áp dụng SINHVIEN. |

### View và trigger liên quan

| Object / dòng trong 01 | Chức năng |
|---|---|
| `vw_DanhSachMonHoc` :240 | Chỉ DAXOA=0; kèm số câu hỏi, lịch thi, bài thi. |
| `vw_DanhSachLop` :254 | Danh sách lớp; sĩ số chỉ SV chưa xóa; đếm lịch thi. |
| `vw_DanhSachSinhVienTheoLop` :265 | Chỉ SV DAXOA=0; lớp, trạng thái tài khoản, số lần thi. View không nhận tham số lớp; bên gọi lọc. |
| `vw_DanhSachGiaoVien` :286 | GV + tài khoản, trạng thái, số câu đã soạn/lịch đăng ký. |
| `trg_MonHoc_ProtectHistory` :309 | AFTER UPDATE, DELETE; chặn xóa mềm/cứng môn đang được BODE/lịch thi/bảng điểm tham chiếu; RAISERROR + ROLLBACK. |
| `trg_SinhVien_ProtectAndSyncAccount` :338 | Chặn xóa mềm/cứng SV có điểm; UPDATE DAXOA đồng bộ TRANGTHAI tài khoản: xóa=0, phục hồi=1. |

## Người 2 — `sql/04_NghiepVu_Nguoi2.sql`

| Object / dòng | Tham số | Hành vi thực tế |
|---|---|---|
| `sp_ThemCauHoi` :41 | `@MAMH`, `@TRINHDO`, `@NOIDUNG`, `@A`, `@B`, `@C`, `@D`, `@DAP_AN`, `@MAGV` | Chuẩn hóa mã/trình độ/đáp án; kiểm tra A/B/C, đáp án A/B/C/D, môn (`DAXOA = 0`) và GV tồn tại; INSERT BODE; SELECT CAUHOI_MOI từ SCOPE_IDENTITY. |
| `sp_SuaCauHoi` :44 | `@CAUHOI`, `@MAMH`, `@TRINHDO`, `@NOIDUNG`, `@A`, `@B`, `@C`, `@D`, `@DAP_AN` | Kiểm tra câu tồn tại; chặn nếu thấy ID câu trong BAITHI của BANGDIEM; chuẩn hóa + validate trình độ A/B/C, đáp án A–D, môn `DAXOA = 0` (như `sp_ThemCauHoi`); sửa nội dung/môn/trình độ/đáp án, không đổi MAGV. |
| `sp_XoaCauHoi` :93 | `@CAUHOI` | Kiểm tra tồn tại, chặn câu đã xuất hiện trong BAITHI; DELETE BODE. |
| `sp_LayDanhSachBoDe` :119 | `@MAMH=NULL`, `@TRINHDO=NULL`, `@MAGV=NULL` | Lọc tùy chọn, chuỗi rỗng thành NULL; join tên môn/GV; **chỉ môn `DAXOA = 0`**; có trả DAP_AN; ORDER BY CAUHOI DESC. Không phải API phát đề cho thí sinh. |
| `fn_KiemTraSoLuongCauHoi` :154 | `@MAMH`, `@TRINHDO`, `@SOCAUTHI` | **TVF**, không phải scalar. Trả MAMH, TRINHDO, SOCAUTHI, HOP_LE. A cần ceil(70%) A + phần còn lại B/C; B cần ceil(70%) B + phần còn lại C; C cần 100% C. Chỉ đếm câu của môn `DAXOA = 0`. |
| `sp_KiemTraChiTietSoLuongDeThi` :187 | `@MAMH`, `@TRINHDO`, `@SOCAUTHI` | Dùng TVF; trả HOP_LE, THONG_BAO, số câu yêu cầu, trình độ, lượng A/B/C hiện có (chỉ môn `DAXOA = 0`). |
| `sp_DangKyThi` :232 | `@MAGV`, `@MALOP`, `@MAMH`, `@TRINHDO`, `@NGAYTHI`, `@LAN`, `@SOCAUTHI`, `@THOIGIAN` | Kiểm tra GV/lớp/môn hoạt động; trình độ A/B/C, lần 1/2, 10–100 câu, 5–60 phút; chặn trùng lớp+môn+lần; lần 2 cần lịch lần 1 và ngày không trước ngày lần 1; đủ câu theo TVF rồi INSERT GIAOVIEN_DANGKY. |
| `sp_LayThongTinThi` :339 | `@MASV`, `@MAMH`, `@LAN` | Kiểm tra SV tồn tại/chưa xóa, chưa thi lượt này; lần 2 phải có điểm lần 1; trả lịch theo lớp SV, môn, lần. Không lọc theo ngày hiện tại, không tự bắt đầu đồng hồ. |
| `sp_LayDeThi` :390 | `@MASV`, `@MAMH`, `@LAN` | Kiểm tra **cùng điều kiện như `sp_LayThongTinThi`** (SV tồn tại/chưa xóa, môn `DAXOA = 0`, có lịch lớp+môn+lần, chưa có điểm lượt này, lần 2 phải có điểm lần 1) trước khi bốc; kiểm tra đủ câu; TOP ... ORDER BY NEWID(), tỷ lệ như TVF, chỉ câu môn `DAXOA = 0`; bảng tạm #De; trả STT, CAUHOI, MAMH, TRINHDO, NOIDUNG, A/B/C/D, **không DAP_AN**. Lần 2 random độc lập, được trùng lần 1, không trùng trong một đề. Không lưu đề đã phát vào bảng lâu dài. |
| `sp_NopBaiVaChamDiem` :513 | `@MASV`, `@MAMH`, `@LAN`, `@ChuoiBaiLam`, `@DANH_SACH_CAUHOI=NULL` | **Đã siết** (xem mục dưới). `@DANH_SACH_CAUHOI` bắt buộc về giá trị (NULL/rỗng bị từ chối), phải đúng `SOCAUTHI` câu, không trùng/rỗng/không phải số, mọi ID tồn tại và thuộc `@MAMH`. Bài làm chỉ chứa câu trong đề, lựa chọn A–D, không trùng câu. Điểm = đúng / **SOCAUTHI**. BAITHI lưu đủ mọi câu của đề (`X` cho câu bỏ trống). Trả MASV,MAMH,LAN,TONG_SO_CAU(=SOCAUTHI),SO_CAU_DUNG,SO_CAU_SAI,DIEM_SO. |


### Cú pháp và định dạng cần nhớ

```sql
-- TVF phải SELECT FROM, không gọi kiểu scalar:
SELECT HOP_LE FROM dbo.fn_KiemTraSoLuongCauHoi(N'CSDL', 'A', 10);

-- Đầu vào nộp bài: dấu phẩy ngăn câu, dấu ':' ngăn ID và lựa chọn.
-- @ChuoiBaiLam = N'5:A,9:B,12:C'
-- @DANH_SACH_CAUHOI = N'5,9,12' (BẮT BUỘC, client truyền; KHÔNG phải bằng chứng đề server phát).

-- BAITHI lưu trong BANGDIEM: dấu chấm phẩy, KHÁC đầu vào.
-- N'5:A;9:B;12:C'
```

- Kiểm tra câu đã thi: `N';' + BAITHI + N';' LIKE N'%;' + CAST(@CAUHOI AS NVARCHAR(10)) + N':%'`; tránh ID 1 dính ID 10.
- Mã dùng NCHAR: lưu đệm khoảng trắng; SP thường trim/uppercase; đọc C# dùng Trim().
- SP Người 2 thường RETURN 0 khi thành công, số âm khi lỗi kèm RAISERROR severity 16. Không coi RETURN là result set.
- RANDOM là `ORDER BY NEWID()`, không RAND().
- BAITHI hiện tại là chuỗi, không JSON, không bảng chi tiết riêng.

## Đã sửa trong bản 2026-11-06 (rà soát lại)

1. **Chấm điểm** (`sp_NopBaiVaChamDiem`): `@DANH_SACH_CAUHOI` vẫn có default `NULL` cho tương thích chữ ký nhưng **giá trị NULL/rỗng bị từ chối**. Đề phải đúng `SOCAUTHI` câu, không trùng/rỗng/không phải số nguyên, mọi `CAUHOI` tồn tại và thuộc `@MAMH`. Bài làm chỉ chứa câu trong đề, lựa chọn A–D, không trùng câu. Mẫu số = **SOCAUTHI của lịch thi**; câu bỏ trống lưu `X` và tính sai. Chặn thêm SV đã xóa, môn `DAXOA = 1`, chưa đăng ký lịch thi, lần 2 khi chưa có điểm lần 1. Vi phạm → RAISERROR, không ghi `BANGDIEM`. SP **không** mở transaction riêng: nếu gọi trực tiếp (không tự quản transaction) thì các bước kiểm tra không để lại dữ liệu; mọi thay đổi chỉ là INSERT `BANGDIEM` cuối cùng.
2. `sp_LayDeThi` tự áp cùng điều kiện vào thi như `sp_LayThongTinThi` (SV tồn tại/chưa xóa, môn hoạt động, có lịch thi, chưa có điểm lượt này, lần 2 phải có điểm lần 1). Hình dạng cột kết quả và `ORDER BY NEWID()` giữ nguyên.
3. Lọc môn `DAXOA = 0` ở `sp_LayDanhSachBoDe`, `fn_KiemTraSoLuongCauHoi`, `sp_KiemTraChiTietSoLuongDeThi`, `sp_LayDeThi`; `sp_SuaCauHoi` validate trình độ/đáp án/môn như `sp_ThemCauHoi`.
4. Smoke `06`: nhánh FAIL không đổi mã thoát; nhánh lỗi không mong đợi `ROLLBACK` rồi `THROW` lại → dùng `sqlcmd -b` là tín hiệu CI được. Thêm bước kiểm mẫu số SOCAUTHI, chặn thiếu/ngoài đề/trùng/rỗng/lựa chọn sai, BAITHI đủ câu, bảo vệ câu bỏ trống.
5. README nêu đúng yêu cầu: `04` cần SQL Server 2016 SP1+ và compatibility ≥ 130; `06` cần 2017+ (`STRING_AGG`). Bỏ claim 10/10 PASS cũ (ghi lại là lịch sử, không áp dụng cho bản này).
6. Sửa nhánh `CATCH` của smoke: không còn `ROLLBACK` lồng nhau (tránh lỗi 3903 "transaction không khớp"); mọi lỗi ném ra đều đã rollback ở `CATCH` ngoài cùng trước khi `THROW`.

## Giới hạn còn lại — chưa sửa

1. **Chấm điểm vẫn do client quyết định đề**: không có bảng đề/phiên thi phía server. Client tin cậy gửi đúng `SOCAUTHI` ID của đề khác vẫn qua được mọi kiểm tra hình dạng. SP **chỉ** dùng cho bên gọi tin cậy; **không** phải chống gian lận. Muốn siết: thêm bảng đề đã phát + chấm theo bản ghi đó (ngoài phạm vi task này).
2. Không có phiên thi/thời gian bắt đầu–hết hạn; chưa chống sửa câu trong lúc đang thi mà chưa nộp.
3. Smoke `ROLLBACK` không hoàn lại bộ đếm `IDENTITY` của `BODE`; smoke không phủ deadlock/quyền hạn/dữ liệu bẩn.
4. `sql/01_Setup_TRAC_NGHIEM.sql` **DROP DATABASE** rồi tạo lại. Không chạy trên dữ liệu cần giữ. `03_Backup_Restore.sql` chứa backup/restore, không chạy tùy tiện.

## Ghi nhận kiểm chứng / phiên AI

- **Lịch sử (trước bản sửa này):** worker từng build MSBuild .NET Framework và chạy smoke trên DB tạm, báo PASS. Không còn giá trị cho bản hiện tại vì smoke cũ nuốt lỗi và bài kiểm chấm điểm cũ sai mẫu số. Worker đó cũng đã tạo/xóa DB tạm trên instance dù ban đầu chỉ cấm đụng DB thật.
- **Bản 2026-11-06:** chỉ sửa tĩnh `sql/04`, `sql/06`, `README.md`, tài liệu này, `tools\check_sql_offline.py`. **Không chạy** `sqlcmd`/kết nối SQL/`PARSEONLY`, không tạo–xóa DB. Đã chạy `python tools\check_sql_offline.py` (kiểm cấu trúc, **không phải** kiểm cú pháp). Chưa có bằng chứng runtime cho revision này; **chưa PASS triển khai**.
- OpenCode worker cũ `9router/work`: `ses_e4ffcec40ffeWdxLAkNptx4u4t`; review độc lập `9router/work`: `ses_e4ff75c1cffeiL6okEL79AJVB6`. Revision này: xem lịch sử `.agents/MULTI_IDE_COORDINATION.md` / commit sau khi chốt.

## Câu hỏi UI đã kiểm (không sửa)

- Môn học: nút Tất cả `Forms/FrmMonHoc.cs:226` xóa ô tìm kiếm + LoadDanhSachMonHoc; Làm mới/Hủy `:592` thêm SetControlState(EditMode.None), tải lại, gọi SelectionChanged.
- Giáo viên: Tất cả `Forms/FrmGiaoVien.cs:227` xóa tìm kiếm + tải danh sách; Làm mới/Hủy `:477` thêm SetControlState(EditMode.None).
- Chế độ xem: hai nút gần như trùng. Khi thêm/sửa: Làm mới/Hủy thoát chế độ nhập, bỏ sửa chưa lưu; Tất cả không thoát chế độ sửa.
