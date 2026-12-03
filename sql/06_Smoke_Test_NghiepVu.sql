/*==============================================================================
  HỆ THỐNG QUẢN LÝ THI TRẮC NGHIỆM PTIT (TRAC_NGHIEM)
  FILE: 06_Smoke_Test_NghiepVu.sql   [TÙY CHỌN – SMOKE CHECK TÍCH HỢP]
  MÔ TẢ: Kiểm tra nghiệp vụ 5-7 trên DB hiện có, KHÔNG để lại dấu vết.

  YÊU CẦU: SQL Server 2017 trở lên (STRING_AGG) và database đã chạy 01 + 04.
  CÁCH CHẠY (chỉ trên DB học tập):
      sqlcmd -S localhost -E -d TRAC_NGHIEM -b -i sql\06_Smoke_Test_NghiepVu.sql
      (-b bắt buộc: thiếu object hoặc lỗi SQL không mong đợi sẽ FAIL script,
       rc <> 0 để CI/log nhận ra; không dùng -b thì sqlcmd trả rc = 0.)

  NGUYÊN TẮC:
     - Toàn bộ ghi dữ liệu nằm trong 1 transaction và ROLLBACK ở cuối.
     - Chỉ tạo dữ liệu tạm tiền tố SMK/SMKT/SMKSV, không sửa dữ liệu sẵn có,
       không đụng TAIKHOAN.
     - Mỗi bước in [PASS]/[FAIL]; có FAIL thì in tổng kết FAIL.
     - Mọi lệnh gọi SP mong đợi thành công đều nằm trong TRY/CATCH và FAIL nếu
       ném lỗi. THROW ở CATCH: ROLLBACK trước, rồi THROW lại lỗi gốc.
     - ROLLBACK trả dữ liệu nhưng KHÔNG hoàn lại bộ đếm IDENTITY của BODE.
============================================================================*/

USE [TRAC_NGHIEM];
GO

SET NOCOUNT ON;
SET XACT_ABORT OFF;
-- Giữ đúng SET option của session như 04 (sqlcmd chạy 04 và 06 ở 2 session khác nhau).
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;

DECLARE @Fail INT = 0;

BEGIN TRY
    BEGIN TRANSACTION;

    /*----------------------------------------------------------------------
      Bước 0: Đủ object nghiệp vụ?
    ----------------------------------------------------------------------*/
    DECLARE @Thieu NVARCHAR(MAX) = (
        SELECT STRING_AGG(N'  - ' + v.name, CHAR(10))
        FROM (VALUES ('sp_ThemCauHoi'), ('sp_SuaCauHoi'), ('sp_XoaCauHoi'), ('sp_LayDanhSachBoDe'),
                     ('sp_KiemTraChiTietSoLuongDeThi'), ('sp_DangKyThi'), ('sp_LayThongTinThi'),
                     ('sp_LayDeThi'), ('sp_NopBaiVaChamDiem'), ('fn_KiemTraSoLuongCauHoi')) v(name)
        WHERE NOT EXISTS (SELECT 1 FROM sys.objects o
                          WHERE o.schema_id = SCHEMA_ID(N'dbo') AND o.name = v.name));

    IF @Thieu IS NULL
        PRINT N'[PASS] Bước 0: Đủ 10 object nghiệp vụ (9 SP + 1 function).';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 0: Thiếu object nghiệp vụ – chạy sql/04_NghiepVu_Nguoi2.sql trước:';
        PRINT @Thieu;
        SET @Fail = @Fail + 1;
    END

    /*----------------------------------------------------------------------
      Bước 1: Dữ liệu tạm cho kỳ thi thử (rollback ở cuối)
    ----------------------------------------------------------------------*/
    DECLARE @GV    NCHAR(8) = N'GV001   ';   -- nhân sự sẵn có của 01_Setup
    DECLARE @MALOP NCHAR(8) = N'SMKCN01 ';
    DECLARE @MAMH  NCHAR(5) = N'SMKT ';
    DECLARE @MASV  NCHAR(8) = N'SMKSV01 ';

    IF NOT EXISTS (SELECT 1 FROM dbo.GIAOVIEN WHERE RTRIM(MAGV) = RTRIM(@GV))
    BEGIN
        PRINT N'[FAIL] Bước 1: Không có giảng viên GV001 – hãy chạy sql/01_Setup_TRAC_NGHIEM.sql.';
        SET @Fail = @Fail + 1;
    END

    INSERT INTO dbo.LOP (MALOP, TENLOP) VALUES (@MALOP, N'Lớp smoke test CNTT');
    INSERT INTO dbo.MONHOC (MAMH, TENMH, DAXOA) VALUES (@MAMH, N'Môn smoke test', 0);
    INSERT INTO dbo.SINHVIEN (MASV, HO, TEN, NGAYSINH, DIACHI, MALOP, DAXOA)
    VALUES (@MASV, N'Smoke', N'Test', '2003-01-01', N'Test', @MALOP, 0);

    /*----------------------------------------------------------------------
      Bước 2: Nghiệp vụ 5 – sp_ThemCauHoi (tự tăng mã, check đáp án/trình độ)
    ----------------------------------------------------------------------*/
    DECLARE @i INT = 1;

    WHILE @i <= 10
    BEGIN
        DECLARE @DapAn CHAR(1) = CHOOSE(1 + @i % 2, 'A', 'B');
        EXEC dbo.sp_ThemCauHoi @MAMH = @MAMH, @TRINHDO = N'A',
             @NOIDUNG = N'[SMOKE] Câu hỏi A số tạm', @A = N'PA A', @B = N'PA B',
             @C = N'PA C', @D = N'PA D',
             @DAP_AN = @DapAn, @MAGV = @GV;
        SET @i += 1;
    END

    IF (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = RTRIM(@MAMH) AND RTRIM(TRINHDO) = N'A') = 10
        PRINT N'[PASS] Bước 2a: sp_ThemCauHoi thêm đủ 10 câu A.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 2a: sp_ThemCauHoi không thêm đủ 10 câu A.';
        SET @Fail = @Fail + 1;
    END

    BEGIN TRY
        EXEC dbo.sp_ThemCauHoi @MAMH = @MAMH, @TRINHDO = N'X',
             @NOIDUNG = N'[SMOKE] Trình độ sai', @A = N'A', @B = N'B', @C = N'C', @D = N'D',
             @DAP_AN = N'A', @MAGV = @GV;
        PRINT N'[FAIL] Bước 2b: đáng lẽ phải từ chối trình độ X.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 2b: từ chối trình độ không hợp lệ: ' + ERROR_MESSAGE();
    END CATCH

    IF (SELECT HOP_LE FROM dbo.fn_KiemTraSoLuongCauHoi(@MAMH, N'A', 10)) = 0
        PRINT N'[PASS] Bước 2c: fn_KiemTraSoLuongCauHoi = 0 khi bộ đề chỉ có câu A (thiếu B/C).';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 2c: fn_KiemTraSoLuongCauHoi sai với bộ đề chỉ có câu A.';
        SET @Fail = @Fail + 1;
    END

    /*----------------------------------------------------------------------
      Bước 3: Nghiệp vụ 6 – chặn khi thiếu 7/3, cho đăng ký khi đủ
    ----------------------------------------------------------------------*/
    BEGIN TRY
        EXEC dbo.sp_DangKyThi @MAGV = @GV, @MALOP = @MALOP, @MAMH = @MAMH, @TRINHDO = N'A',
             @NGAYTHI = '2026-10-15', @LAN = 1, @SOCAUTHI = 10, @THOIGIAN = 15;
        PRINT N'[FAIL] Bước 3a: đáng lẽ phải chặn vì chưa có câu B/C.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 3a: chặn đăng ký khi thiếu câu: ' + ERROR_MESSAGE();
    END CATCH

    -- Bổ sung 1 câu B + 2 câu C để đủ 7 câu A + 3 câu B/C cho 10 câu thi
    INSERT INTO dbo.BODE (MAMH, TRINHDO, NOIDUNG, A, B, C, D, DAP_AN, MAGV) VALUES
        (@MAMH, N'B', N'[SMOKE] Câu B số tạm',   N'PA A', N'PA B', N'PA C', N'PA D', N'C', @GV),
        (@MAMH, N'C', N'[SMOKE] Câu C số tạm 1', N'PA A', N'PA B', N'PA C', N'PA D', N'D', @GV),
        (@MAMH, N'C', N'[SMOKE] Câu C số tạm 2', N'PA A', N'PA B', N'PA C', N'PA D', N'A', @GV);

    BEGIN TRY
        EXEC dbo.sp_DangKyThi @MAGV = @GV, @MALOP = @MALOP, @MAMH = @MAMH, @TRINHDO = N'A',
             @NGAYTHI = '2026-10-15', @LAN = 1, @SOCAUTHI = 10, @THOIGIAN = 15;
        PRINT N'[PASS] Bước 3b: đăng ký thi khi bộ đề đủ 7 câu A + 3 câu B/C.';
    END TRY
    BEGIN CATCH
        PRINT N'[FAIL] Bước 3b: đăng ký thi thất bại: ' + ERROR_MESSAGE();
        SET @Fail = @Fail + 1;
    END CATCH

    /*----------------------------------------------------------------------
      Bước 4: Nghiệp vụ 7 – bốc đề 7/3, 10 câu, không trùng
    ----------------------------------------------------------------------*/
    CREATE TABLE #De (
        STT INT, CAUHOI INT, MAMH NVARCHAR(10), TRINHDO NVARCHAR(2), NOIDUNG NVARCHAR(500),
        A NVARCHAR(200), B NVARCHAR(200), C NVARCHAR(200), D NVARCHAR(200));

    INSERT INTO #De
    EXEC dbo.sp_LayDeThi @MASV = @MASV, @MAMH = @MAMH, @LAN = 1;

    DECLARE @SoCauDe INT      = (SELECT COUNT(*) FROM #De);
    DECLARE @SoCauTrung INT   = (SELECT COUNT(*) - COUNT(DISTINCT CAUHOI) FROM #De);
    DECLARE @SoCauA INT       = (SELECT COUNT(*) FROM #De WHERE RTRIM(TRINHDO) = N'A');

    IF @SoCauDe = 10 AND @SoCauTrung = 0
        PRINT N'[PASS] Bước 4a: sp_LayDeThi trả đúng 10 câu, không trùng câu.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 4a: số câu = ' + CAST(@SoCauDe AS NVARCHAR(10))
            + N', số câu trùng = ' + CAST(@SoCauTrung AS NVARCHAR(10)) + N'.';
        SET @Fail = @Fail + 1;
    END

    IF @SoCauA = 7
        PRINT N'[PASS] Bước 4b: đúng tỷ lệ 7/3 (7 câu A + 3 câu B/C).';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 4b: số câu A = ' + CAST(@SoCauA AS NVARCHAR(10)) + N' (cần 7).';
        SET @Fail = @Fail + 1;
    END

    /*----------------------------------------------------------------------
      Bước 5: Nộp bài – chấm thang 10 trên đúng đề đã bốc.
      @DANH_SACH_CAUHOI là BẮT BUỘC: mọi lệnh gọi hợp lệ phải truyền đủ 10 ID.
    ----------------------------------------------------------------------*/
    DECLARE @DsCau NVARCHAR(MAX) = (
        SELECT STRING_AGG(CAST(CAUHOI AS NVARCHAR(10)), N',') FROM #De);

    -- Đề chứa ID không tồn tại trong #De (ngoài đề đã bốc)
    DECLARE @CauNgoaiDe INT = (SELECT ISNULL(MAX(CAUHOI), 0) + 1 FROM dbo.BODE);

    -- Bài làm đúng hết 10/10 câu của đề (ghép đáp án đúng từ BODE)
    DECLARE @BaiLam NVARCHAR(MAX) = (
        SELECT STRING_AGG(CAST(d.CAUHOI AS NVARCHAR(10)) + N':' + RTRIM(b.DAP_AN), N',')
        FROM #De d JOIN dbo.BODE b ON d.CAUHOI = b.CAUHOI);

    CREATE TABLE #KetQua (
        MASV NVARCHAR(20), MAMH NVARCHAR(10), LAN INT, TONG_SO_CAU INT,
        SO_CAU_DUNG INT, SO_CAU_SAI INT, DIEM_SO FLOAT);

    BEGIN TRY
        INSERT INTO #KetQua
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiLam, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[PASS] Bước 5: gọi chấm điểm hợp lệ (đủ 10 ID) không lỗi.';
    END TRY
    BEGIN CATCH
        PRINT N'[FAIL] Bước 5: chấm điểm hợp lệ bị lỗi: ' + ERROR_MESSAGE();
        SET @Fail = @Fail + 1;
    END CATCH

    IF EXISTS (SELECT 1 FROM #KetQua WHERE TONG_SO_CAU = 10 AND SO_CAU_DUNG = 10 AND SO_CAU_SAI = 0 AND DIEM_SO = 10)
        PRINT N'[PASS] Bước 5a: chấm đúng 10/10 → 10 điểm.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 5a: kết quả chấm không đúng mong đợi.';
        SET @Fail = @Fail + 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.BANGDIEM
               WHERE RTRIM(MASV) = RTRIM(@MASV) AND RTRIM(MAMH) = RTRIM(@MAMH) AND LAN = 1
                 AND (LEN(BAITHI) - LEN(REPLACE(BAITHI, N';', N''))) = 9)
        PRINT N'[PASS] Bước 5b: BAITHI lưu đúng 10 phần tử dạng CAUHOI:DAPAN.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 5b: định dạng BAITHI không đúng.';
        SET @Fail = @Fail + 1;
    END

    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiLam, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[FAIL] Bước 5c: đáng lẽ phải chặn nộp bài lần 2.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 5c: chặn nộp bài trùng (MASV, MAMH, LAN).';
    END CATCH

    IF EXISTS (SELECT 1 FROM dbo.BANGDIEM
               WHERE RTRIM(MASV) = RTRIM(@MASV) AND RTRIM(MAMH) = RTRIM(@MAMH) AND LAN = 1)
        PRINT N'[PASS] Bước 5d: lần nộp trùng không ghi thêm điểm.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 5d: mất bản ghi điểm hợp lệ.';
        SET @Fail = @Fail + 1;
    END

    /*----------------------------------------------------------------------
      Bước 6: Đề trống/bỏ câu vẫn tính trên mẫu số SOCAUTHI
      (dùng lớp + SV tạm thứ hai, dữ liệu rollback ở cuối).
    ----------------------------------------------------------------------*/
    DECLARE @MALOP2 NCHAR(8) = N'SMKCN02 ';
    DECLARE @MASV2  NCHAR(8) = N'SMKSV02 ';

    INSERT INTO dbo.LOP (MALOP, TENLOP) VALUES (@MALOP2, N'Lớp smoke test 2');
    INSERT INTO dbo.SINHVIEN (MASV, HO, TEN, NGAYSINH, DIACHI, MALOP, DAXOA)
    VALUES (@MASV2, N'Smoke', N'Test2', '2003-01-01', N'Test', @MALOP2, 0);

    BEGIN TRY
        EXEC dbo.sp_DangKyThi @MAGV = @GV, @MALOP = @MALOP2, @MAMH = @MAMH, @TRINHDO = N'A',
             @NGAYTHI = '2026-10-15', @LAN = 1, @SOCAUTHI = 10, @THOIGIAN = 15;
    END TRY
    BEGIN CATCH
        PRINT N'[FAIL] Bước 6: đăng ký lịch thi thứ hai thất bại: ' + ERROR_MESSAGE();
        SET @Fail = @Fail + 1;
    END CATCH

    -- Một câu trả đúng + các câu còn lại bỏ trống → 1/10 = 1.0 điểm
    DECLARE @CauDung INT, @DapAnDung NVARCHAR(1), @BaiMotCau NVARCHAR(MAX);
    SELECT TOP 1 @CauDung = CAUHOI FROM #De ORDER BY CAUHOI;
    SET @DapAnDung = (SELECT RTRIM(DAP_AN) FROM dbo.BODE WHERE CAUHOI = @CauDung);
    SET @BaiMotCau = CAST(@CauDung AS NVARCHAR(10)) + N':' + @DapAnDung;

    CREATE TABLE #KetQua2 (
        MASV NVARCHAR(20), MAMH NVARCHAR(10), LAN INT, TONG_SO_CAU INT,
        SO_CAU_DUNG INT, SO_CAU_SAI INT, DIEM_SO FLOAT);

    BEGIN TRY
        INSERT INTO #KetQua2
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiMotCau, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[PASS] Bước 6a: gọi chấm 1 câu trả lời trên đề 10 câu không lỗi.';
    END TRY
    BEGIN CATCH
        PRINT N'[FAIL] Bước 6a: chấm 1 câu bị lỗi: ' + ERROR_MESSAGE();
        SET @Fail = @Fail + 1;
    END CATCH

    IF EXISTS (SELECT 1 FROM #KetQua2 WHERE TONG_SO_CAU = 10 AND SO_CAU_DUNG = 1 AND SO_CAU_SAI = 9 AND DIEM_SO = 1.0)
        PRINT N'[PASS] Bước 6b: mẫu số = SOCAUTHI (1/10 → 1.0 điểm, không phải 10).';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 6b: chia điểm sai – phải tính trên SOCAUTHI của lịch thi.';
        SET @Fail = @Fail + 1;
    END

    IF EXISTS (SELECT 1 FROM dbo.BANGDIEM
               WHERE RTRIM(MASV) = RTRIM(@MASV2) AND RTRIM(MAMH) = RTRIM(@MAMH) AND LAN = 1
                 AND (LEN(BAITHI) - LEN(REPLACE(BAITHI, N';', N''))) = 9)
        PRINT N'[PASS] Bước 6c: BAITHI vẫn lưu đủ 10 câu dù chỉ trả lời 1 câu.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 6c: BAITHI thiếu câu bỏ trống (bảo vệ lịch sử hỏng).';
        SET @Fail = @Fail + 1;
    END

    /*----------------------------------------------------------------------
      Bước 7: Chặn đầu vào bài làm/đề không hợp lệ (không ghi bảng).
    ----------------------------------------------------------------------*/
    DECLARE @DsSaiSo NVARCHAR(MAX) = @DsCau + N',' + CAST(999999 AS NVARCHAR(10));

    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiMotCau, @DANH_SACH_CAUHOI = NULL;
        PRINT N'[FAIL] Bước 7a: đáng lẽ phải chặn khi thiếu @DANH_SACH_CAUHOI.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7a: chặn thiếu @DANH_SACH_CAUHOI.';
    END CATCH

    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiMotCau, @DANH_SACH_CAUHOI = @DsSaiSo;
        PRINT N'[FAIL] Bước 7b: đáng lẽ phải chặn đề có ID ngoài phạm vi (sai số câu).';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7b: chặn đề sai số câu / ID ngoài ngân hàng câu hỏi.';
    END CATCH

    DECLARE @DsRongCuoi NVARCHAR(MAX) = @DsCau + N',';
    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiMotCau, @DANH_SACH_CAUHOI = @DsRongCuoi;
        PRINT N'[FAIL] Bước 7c: đáng lẽ phải chặn danh sách đề có phần tử rỗng.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7c: chặn phần tử rỗng trong @DANH_SACH_CAUHOI.';
    END CATCH

    DECLARE @BaiTrungCau NVARCHAR(MAX) = @BaiMotCau + N',' + @BaiMotCau;
    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiTrungCau, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[FAIL] Bước 7d: đáng lẽ phải chặn bài làm trùng câu hỏi.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7d: chặn bài làm trùng câu hỏi.';
    END CATCH

    DECLARE @BaiChonZ NVARCHAR(MAX) = CAST(@CauDung AS NVARCHAR(10)) + N':Z';
    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiChonZ, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[FAIL] Bước 7e: đáng lẽ phải chặn lựa chọn ngoài A-D.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7e: chặn lựa chọn không thuộc A-D.';
    END CATCH

    IF NOT EXISTS (SELECT 1 FROM dbo.BANGDIEM
                   WHERE RTRIM(MASV) = RTRIM(@MASV2) AND RTRIM(MAMH) = RTRIM(@MAMH) AND LAN = 1)
        PRINT N'[PASS] Bước 7f: các lần gọi bị chặn không ghi được điểm nào.';
    ELSE
    BEGIN
        PRINT N'[FAIL] Bước 7f: bài làm không hợp lệ vẫn ghi được điểm.';
        SET @Fail = @Fail + 1;
    END

    -- 7g: câu thuộc đề nộp nhưng không thuộc đề đã bốc
    DECLARE @BaiCoCauNgoaiDe NVARCHAR(MAX) = @BaiMotCau + N',' + CAST(@CauNgoaiDe AS NVARCHAR(10)) + N':A';

    BEGIN TRY
        EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
             @ChuoiBaiLam = @BaiCoCauNgoaiDe, @DANH_SACH_CAUHOI = @DsCau;
        PRINT N'[FAIL] Bước 7g: đáng lẽ phải chặn câu không thuộc đề đã nộp.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 7g: chặn câu hỏi không thuộc đề đã nộp.';
    END CATCH

    -- 7h: đề đủ số câu nhưng có câu thuộc môn khác
    DECLARE @CauMonKhac INT = (
        SELECT TOP 1 b.CAUHOI
        FROM dbo.BODE b
        WHERE RTRIM(b.MAMH) <> RTRIM(@MAMH)
          AND NOT EXISTS (SELECT 1 FROM #De d WHERE d.CAUHOI = b.CAUHOI)
        ORDER BY b.CAUHOI);

    IF @CauMonKhac IS NULL
        PRINT N'[SKIP] Bước 7h: DB không có câu môn khác để thử đề sai môn.';
    ELSE
    BEGIN
        -- thay ID đầu tiên bằng câu môn khác: vẫn đủ 10 phần tử, không trùng
        DECLARE @DeSaiMon2 NVARCHAR(MAX) = CAST(@CauMonKhac AS NVARCHAR(10)) +
            SUBSTRING(@DsCau, CHARINDEX(N',', @DsCau), 4000);
        BEGIN TRY
            EXEC dbo.sp_NopBaiVaChamDiem @MASV = @MASV2, @MAMH = @MAMH, @LAN = 1,
                 @ChuoiBaiLam = @BaiMotCau, @DANH_SACH_CAUHOI = @DeSaiMon2;
            PRINT N'[FAIL] Bước 7h: đáng lẽ phải chặn đề chứa câu môn khác.';
            SET @Fail = @Fail + 1;
        END TRY
        BEGIN CATCH
            PRINT N'[PASS] Bước 7h: chặn đề chứa câu không thuộc môn thi.';
        END CATCH
    END

    /*----------------------------------------------------------------------
      Bước 8: Chặn sửa/xóa câu hỏi đã nằm trong bài thi
    ----------------------------------------------------------------------*/
    DECLARE @CauHoiDaThi INT = (SELECT MIN(CAUHOI) FROM #De);

    BEGIN TRY
        EXEC dbo.sp_SuaCauHoi @CAUHOI = @CauHoiDaThi, @MAMH = @MAMH, @TRINHDO = N'A',
             @NOIDUNG = N'[SMOKE] Bị sửa', @A = N'A', @B = N'B', @C = N'C', @D = N'D', @DAP_AN = N'A';
        PRINT N'[FAIL] Bước 8a: đáng lẽ phải chặn sửa câu đã thi.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 8a: chặn sửa câu hỏi đã thi.';
    END CATCH

    BEGIN TRY
        EXEC dbo.sp_XoaCauHoi @CAUHOI = @CauHoiDaThi;
        PRINT N'[FAIL] Bước 8b: đáng lẽ phải chặn xóa câu đã thi.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 8b: chặn xóa câu hỏi đã thi.';
    END CATCH

    -- Câu bị thí sinh bỏ trống vẫn phải được bảo vệ
    DECLARE @CauBiBoTrong INT = (SELECT TOP 1 d.CAUHOI FROM #De d
                                 WHERE d.CAUHOI <> @CauDung ORDER BY d.CAUHOI);

    BEGIN TRY
        EXEC dbo.sp_XoaCauHoi @CAUHOI = @CauBiBoTrong;
        PRINT N'[FAIL] Bước 8c: câu bị bỏ trống trong đề không được bảo vệ.';
        SET @Fail = @Fail + 1;
    END TRY
    BEGIN CATCH
        PRINT N'[PASS] Bước 8c: vẫn chặn xóa câu mà thí sinh bỏ trống.';
    END CATCH

    /*----------------------------------------------------------------------
      Kết thúc: không giữ lại bất kỳ thay đổi nào
    ----------------------------------------------------------------------*/
    ROLLBACK TRANSACTION;

    PRINT N'[INFO] Đã ROLLBACK toàn bộ dữ liệu smoke test.';

    IF @Fail = 0
        PRINT N'=== SMOKE TEST: TẤT CẢ BƯỚC PASS ===';
    ELSE
        PRINT N'=== SMOKE TEST: ' + CAST(@Fail AS NVARCHAR(10)) + N' BƯỚC FAIL ===';
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0
        ROLLBACK TRANSACTION;

    PRINT N'[FATAL] Smoke test lỗi không mong đợi tại dòng ' + CAST(ERROR_LINE() AS NVARCHAR(10))
        + N': ' + ERROR_MESSAGE();
    THROW;   -- giữ nguyên lỗi gốc để sqlcmd -b trả mã lỗi <> 0
END CATCH
GO
