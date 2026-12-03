/*==============================================================================
  HỆ THỐNG QUẢN LÝ THI TRẮC NGHIỆM PTIT (TRAC_NGHIEM)
  FILE: 05_DuLieuMau_Test.sql   [TÙY CHỌN – CHỈ DÙNG CHO MÔI TRƯỜNG HỌC TẬP]
  MÔ TẢ: Nạp bộ đề mẫu 90 câu (CSDL/MMT/CTDL × A/B/C × 10) và 2 lớp thử nghiệm.

  ⚠ CẢNH BÁO:
     - Chạy SAU 01_Setup và 04_NghiepVu_Nguoi2. Không chạy trên dữ liệu thật.
     - Chỉ THÊM dữ liệu, không xóa bảng/điểm, không đổi tài khoản, không RESEED.
     - Câu hỏi nhận biết bằng tiền tố '[CSDL] Câu A số 1:' → chạy lại KHÔNG nhân đôi.
     - Các tên lớp TD20CN1/TD20VT1 tách biệt dữ liệu mẫu của 01_Setup.
=============================================================================*/

USE [TRAC_NGHIEM];
GO

SET NOCOUNT ON;
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/*----------------------------------------------------------------------------
  1. DỮ LIỆU NỀN TỐI THIỂU (idempotent)
----------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT 1 FROM dbo.LOP WHERE RTRIM(MALOP) = N'TD20CN1')
    INSERT INTO dbo.LOP (MALOP, TENLOP) VALUES (N'TD20CN1', N'Lớp thử nghiệm CNTT 1');

IF NOT EXISTS (SELECT 1 FROM dbo.LOP WHERE RTRIM(MALOP) = N'TD20VT1')
    INSERT INTO dbo.LOP (MALOP, TENLOP) VALUES (N'TD20VT1', N'Lớp thử nghiệm Viễn thông 1');

IF NOT EXISTS (SELECT 1 FROM dbo.MONHOC WHERE RTRIM(MAMH) = N'CSDL')
    INSERT INTO dbo.MONHOC (MAMH, TENMH, DAXOA) VALUES (N'CSDL', N'Cơ sở dữ liệu', 0);

IF NOT EXISTS (SELECT 1 FROM dbo.MONHOC WHERE RTRIM(MAMH) = N'MMT')
    INSERT INTO dbo.MONHOC (MAMH, TENMH, DAXOA) VALUES (N'MMT', N'Mạng máy tính', 0);

IF NOT EXISTS (SELECT 1 FROM dbo.MONHOC WHERE RTRIM(MAMH) = N'CTDL')
    INSERT INTO dbo.MONHOC (MAMH, TENMH, DAXOA) VALUES (N'CTDL', N'Cấu trúc dữ liệu', 0);

IF NOT EXISTS (SELECT 1 FROM dbo.GIAOVIEN WHERE RTRIM(MAGV) = N'GV001')
    INSERT INTO dbo.GIAOVIEN (MAGV, HO, TEN, SODTLL, DIACHI)
    VALUES (N'GV001', N'Nguyễn Văn', N'An', N'0901234567', N'Hà Nội');

IF NOT EXISTS (SELECT 1 FROM dbo.GIAOVIEN WHERE RTRIM(MAGV) = N'GV002')
    INSERT INTO dbo.GIAOVIEN (MAGV, HO, TEN, SODTLL, DIACHI)
    VALUES (N'GV002', N'Trần Thị', N'Bình', N'0912345678', N'TP.HCM');

IF NOT EXISTS (SELECT 1 FROM dbo.SINHVIEN WHERE RTRIM(MASV) = N'SV001')
    INSERT INTO dbo.SINHVIEN (MASV, HO, TEN, NGAYSINH, DIACHI, MALOP, DAXOA)
    VALUES (N'SV001', N'Lê Hoàng', N'Cường', '2002-05-15', N'Đà Nẵng', N'TD20CN1', 0);
GO

/*----------------------------------------------------------------------------
  2. BỘ ĐỀ 90 CÂU (sinh tự động, dễ đọc trong repo)
----------------------------------------------------------------------------*/
DECLARE @Mon TABLE (MAMH NCHAR(5), TENMON NVARCHAR(40), GV NCHAR(8));
INSERT INTO @Mon (MAMH, TENMON, GV) VALUES
    (N'CSDL', N'Cơ sở dữ liệu', N'GV001'),
    (N'MMT ', N'Mạng máy tính', N'GV002'),
    (N'CTDL', N'Cấu trúc dữ liệu', N'GV001');

DECLARE @TD TABLE (TD NCHAR(1), TENTD NVARCHAR(20));
INSERT INTO @TD (TD, TENTD) VALUES
    (N'A', N'cơ bản'), (N'B', N'trung cấp'), (N'C', N'nâng cao');

DECLARE @MAMH NCHAR(5), @TENMON NVARCHAR(40), @GV NCHAR(8),
        @TRINHDO NCHAR(1), @TENTD NVARCHAR(20), @N INT,
        @NOIDUNG NVARCHAR(500), @DAPAN NCHAR(1);

DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT m.MAMH, m.TENMON, m.GV, t.TD, t.TENTD, s.n
    FROM @Mon m
    CROSS JOIN @TD t
    CROSS JOIN (VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10)) s(n)
    ORDER BY m.MAMH, t.TD, s.n;

OPEN cur;
FETCH NEXT FROM cur INTO @MAMH, @TENMON, @GV, @TRINHDO, @TENTD, @N;
WHILE @@FETCH_STATUS = 0
BEGIN
    SET @NOIDUNG = N'[' + RTRIM(@MAMH) + N'] Câu ' + RTRIM(@TRINHDO) + N' số '
                 + CAST(@N AS NVARCHAR(10)) + N': kiến thức ' + @TENTD + N'.';

    IF NOT EXISTS (SELECT 1 FROM dbo.BODE WHERE NOIDUNG = @NOIDUNG)
    BEGIN
        SET @DAPAN = CHOOSE((@N % 4) + 1, N'A', N'B', N'C', N'D');
        INSERT INTO dbo.BODE (MAMH, TRINHDO, NOIDUNG, A, B, C, D, DAP_AN, MAGV)
        VALUES (@MAMH, @TRINHDO, @NOIDUNG,
                N'Phương án A', N'Phương án B', N'Phương án C', N'Phương án D',
                @DAPAN, @GV);
    END

    FETCH NEXT FROM cur INTO @MAMH, @TENMON, @GV, @TRINHDO, @TENTD, @N;
END
CLOSE cur;
DEALLOCATE cur;

PRINT N'=== BỘ ĐỀ MẪU SẴN SÀNG (CSDL/MMT/CTDL × A/B/C × 10 câu) ===';
GO
