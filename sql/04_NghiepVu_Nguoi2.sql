/*==============================================================================
  HỆ THỐNG QUẢN LÝ THI TRẮC NGHIỆM PTIT (TRAC_NGHIEM)
  FILE: 04_NghiepVu_Nguoi2.sql
  PHỤ TRÁCH: NGƯỜI 2 – NGHIỆP VỤ THI (BODE, GIAOVIEN_DANGKY, BANGDIEM)
  MÔ TẢ: Stored Procedures & Function cho Nghiệp vụ 5, 6, 7.

  ĐIỀU KIỆN TIÊN QUYẾT:
    - Chạy SAU sql/01_Setup_TRAC_NGHIEM.sql (script này sở hữu toàn bộ bảng).
    - Script KHÔNG tạo bảng, KHÔNG xóa dữ liệu, KHÔNG sửa tài khoản.
    - Chạy lại nhiều lần được (CREATE OR ALTER, không seed dữ liệu).

  KHÁC BIỆT SO VỚI BẢN GỐC NGOÀI REPO (../02_NghiepVu_Nguoi2.sql):
    1. Schema dbo tường minh + tương thích NCHAR đệm khoảng trắng (RTRIM khi so
       sánh tham số, vì C# truyền mã chưa pad).
    2. sp_NopBaiVaChamDiem: BAITHI lưu dạng 'CAUHOI:DAPANCHON;...' để khớp dữ
       liệu mẫu sẵn có của 01_Setup và không lẫn câu hỏi của lần thi khác.
       Kèm tham số tùy chọn @DANH_SACH_CAUHOI để chấm trên đúng đề đã bốc.
    3. Không còn phụ thuộc LOAD DATETIME theo kiểu Mỹ / RESEED IDENTITY.
    4. sp_LayDeThi không trả cột DAP_AN (không lộ đáp án cho thí sinh).
=============================================================================*/

USE [TRAC_NGHIEM];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

/*----------------------------------------------------------------------------
  NGHIỆP VỤ 5: NHẬP ĐỀ (BODE)
----------------------------------------------------------------------------*/

CREATE OR ALTER PROCEDURE dbo.sp_ThemCauHoi
    @MAMH    NCHAR(5),
    @TRINHDO CHAR(1),
    @NOIDUNG NVARCHAR(500),
    @A       NVARCHAR(200),
    @B       NVARCHAR(200),
    @C       NVARCHAR(200),
    @D       NVARCHAR(200),
    @DAP_AN  NCHAR(1),
    @MAGV    NCHAR(8)
AS
BEGIN
    SET NOCOUNT ON;
    SET @MAMH    = UPPER(LTRIM(RTRIM(@MAMH)));
    SET @TRINHDO = UPPER(LTRIM(RTRIM(@TRINHDO)));
    SET @DAP_AN  = UPPER(LTRIM(RTRIM(@DAP_AN)));
    SET @MAGV    = UPPER(LTRIM(RTRIM(@MAGV)));

    IF @TRINHDO NOT IN (N'A', N'B', N'C')
    BEGIN
        RAISERROR(N'Lỗi: Trình độ câu hỏi chỉ được là A, B hoặc C.', 16, 1);
        RETURN -1;
    END

    IF @DAP_AN NOT IN (N'A', N'B', N'C', N'D')
    BEGIN
        RAISERROR(N'Lỗi: Đáp án đúng phải là một trong bốn phương án A, B, C, D.', 16, 1);
        RETURN -1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.MONHOC WHERE RTRIM(MAMH) = @MAMH)
    BEGIN
        RAISERROR(N'Lỗi: Môn học %s không tồn tại trong hệ thống.', 16, 1, @MAMH);
        RETURN -1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.GIAOVIEN WHERE RTRIM(MAGV) = @MAGV)
    BEGIN
        RAISERROR(N'Lỗi: Giáo viên %s không tồn tại trong hệ thống.', 16, 1, @MAGV);
        RETURN -1;
    END

    INSERT INTO dbo.BODE (MAMH, TRINHDO, NOIDUNG, A, B, C, D, DAP_AN, MAGV)
    VALUES (@MAMH, @TRINHDO, @NOIDUNG, @A, @B, @C, @D, @DAP_AN, @MAGV);

    SELECT CAST(SCOPE_IDENTITY() AS INT) AS CAUHOI_MOI;
    RETURN 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_SuaCauHoi
    @CAUHOI  INT,
    @MAMH    NCHAR(5),
    @TRINHDO CHAR(1),
    @NOIDUNG NVARCHAR(500),
    @A       NVARCHAR(200),
    @B       NVARCHAR(200),
    @C       NVARCHAR(200),
    @D       NVARCHAR(200),
    @DAP_AN  NCHAR(1)
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.BODE WHERE CAUHOI = @CAUHOI)
    BEGIN
        RAISERROR(N'Lỗi: Câu hỏi số %d không tồn tại.', 16, 1, @CAUHOI);
        RETURN -1;
    END

    -- BAITHI lưu 'CAUHOI:DAPAN;...' nên khớp chính xác theo đầu chuỗi / sau dấu ';'
    IF EXISTS (
        SELECT 1 FROM dbo.BANGDIEM
        WHERE N';' + BAITHI + N';' LIKE N'%;' + CAST(@CAUHOI AS NVARCHAR(10)) + N':%'
    )
    BEGIN
        RAISERROR(N'Cảnh báo: Câu hỏi số %d đã được dùng trong các đợt thi trước. Không được phép chỉnh sửa!', 16, 1, @CAUHOI);
        RETURN -2;
    END

    SET @MAMH    = UPPER(LTRIM(RTRIM(@MAMH)));
    SET @TRINHDO = UPPER(LTRIM(RTRIM(@TRINHDO)));
    SET @DAP_AN  = UPPER(LTRIM(RTRIM(@DAP_AN)));

    UPDATE dbo.BODE
    SET MAMH    = @MAMH,
        TRINHDO = @TRINHDO,
        NOIDUNG = @NOIDUNG,
        A       = @A,
        B       = @B,
        C       = @C,
        D       = @D,
        DAP_AN  = @DAP_AN
    WHERE CAUHOI = @CAUHOI;

    RETURN 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_XoaCauHoi
    @CAUHOI INT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM dbo.BODE WHERE CAUHOI = @CAUHOI)
    BEGIN
        RAISERROR(N'Lỗi: Câu hỏi số %d không tồn tại.', 16, 1, @CAUHOI);
        RETURN -1;
    END

    IF EXISTS (
        SELECT 1 FROM dbo.BANGDIEM
        WHERE N';' + BAITHI + N';' LIKE N'%;' + CAST(@CAUHOI AS NVARCHAR(10)) + N':%'
    )
    BEGIN
        RAISERROR(N'Lỗi: Câu hỏi số %d đã nằm trong bài thi của sinh viên đã thi. Không thể xóa!', 16, 1, @CAUHOI);
        RETURN -2;
    END

    DELETE FROM dbo.BODE WHERE CAUHOI = @CAUHOI;
    RETURN 0;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_LayDanhSachBoDe
    @MAMH    NCHAR(5) = NULL,
    @TRINHDO CHAR(1)  = NULL,
    @MAGV    NCHAR(8) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET @MAMH    = NULLIF(RTRIM(@MAMH), N'');
    SET @TRINHDO = NULLIF(UPPER(RTRIM(@TRINHDO)), N'');
    SET @MAGV    = NULLIF(RTRIM(@MAGV), N'');

    SELECT
        B.CAUHOI,
        RTRIM(B.MAMH) AS MAMH,
        M.TENMH,
        RTRIM(B.TRINHDO) AS TRINHDO,
        B.NOIDUNG, B.A, B.B, B.C, B.D,
        RTRIM(B.DAP_AN) AS DAP_AN,
        RTRIM(B.MAGV) AS MAGV,
        (G.HO + N' ' + G.TEN) AS TENGIAOVIEN
    FROM dbo.BODE B
    INNER JOIN dbo.MONHOC  M ON B.MAMH = M.MAMH
    INNER JOIN dbo.GIAOVIEN G ON B.MAGV = G.MAGV
    WHERE (@MAMH    IS NULL OR RTRIM(B.MAMH) = @MAMH)
      AND (@TRINHDO IS NULL OR RTRIM(B.TRINHDO) = @TRINHDO)
      AND (@MAGV    IS NULL OR RTRIM(B.MAGV) = @MAGV)
    ORDER BY B.CAUHOI DESC;
END;
GO

/*----------------------------------------------------------------------------
  NGHIỆP VỤ 6: CHUẨN BỊ THI – KIỂM TRA TỶ LỆ 7/3 VÀ ĐĂNG KÝ THI
----------------------------------------------------------------------------*/

CREATE OR ALTER FUNCTION dbo.fn_KiemTraSoLuongCauHoi
(
    @MAMH     NCHAR(5),
    @TRINHDO  CHAR(1),
    @SOCAUTHI SMALLINT
)
RETURNS TABLE
AS
RETURN
(
    SELECT
        @MAMH AS MAMH,
        @TRINHDO AS TRINHDO,
        @SOCAUTHI AS SOCAUTHI,
        CAST(CASE WHEN @SOCAUTHI < 1 OR @TRINHDO NOT IN (N'A', N'B', N'C') THEN 0 ELSE
            CASE WHEN (@TRINHDO = N'A'
                       AND (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'A') >= CEILING(@SOCAUTHI * 0.7)
                       AND (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) IN (N'B', N'C')) >= @SOCAUTHI - CEILING(@SOCAUTHI * 0.7))
                  OR (@TRINHDO = N'B'
                       AND (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'B') >= CEILING(@SOCAUTHI * 0.7)
                       AND (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'C') >= @SOCAUTHI - CEILING(@SOCAUTHI * 0.7))
                  -- Trình độ C: 100% câu C
                  OR (@TRINHDO = N'C'
                       AND (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'C') >= @SOCAUTHI)
                 THEN 1 ELSE 0 END END AS BIT) AS HOP_LE
);
GO

CREATE OR ALTER PROCEDURE dbo.sp_KiemTraChiTietSoLuongDeThi
    @MAMH     NCHAR(5),
    @TRINHDO  CHAR(1),
    @SOCAUTHI SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET @MAMH    = UPPER(LTRIM(RTRIM(@MAMH)));
    SET @TRINHDO = UPPER(LTRIM(RTRIM(@TRINHDO)));

    DECLARE @CanChinh INT = CEILING(@SOCAUTHI * 0.7);
    DECLARE @CanPhu   INT = @SOCAUTHI - @CanChinh;
    DECLARE @CountA INT = (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'A');
    DECLARE @CountB INT = (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'B');
    DECLARE @CountC INT = (SELECT COUNT(*) FROM dbo.BODE WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'C');
    DECLARE @HopLe BIT   = (SELECT HOP_LE FROM dbo.fn_KiemTraSoLuongCauHoi(@MAMH, @TRINHDO, @SOCAUTHI));
    DECLARE @ThongBao NVARCHAR(500);

    IF @HopLe = 1
        SET @ThongBao = N'Đủ số lượng câu hỏi trong bộ đề để tổ chức thi.';
    ELSE IF @TRINHDO = N'A'
        SET @ThongBao = N'Không đủ câu hỏi! Cần ' + CAST(@CanChinh AS NVARCHAR(10)) + N' câu A (hiện có: ' + CAST(@CountA AS NVARCHAR(10)) + N') và '
                      + CAST(@CanPhu AS NVARCHAR(10)) + N' câu B/C (hiện có: ' + CAST(@CountB + @CountC AS NVARCHAR(10)) + N').';
    ELSE IF @TRINHDO = N'B'
        SET @ThongBao = N'Không đủ câu hỏi! Cần ' + CAST(@CanChinh AS NVARCHAR(10)) + N' câu B (hiện có: ' + CAST(@CountB AS NVARCHAR(10)) + N') và '
                      + CAST(@CanPhu AS NVARCHAR(10)) + N' câu C (hiện có: ' + CAST(@CountC AS NVARCHAR(10)) + N').';
    ELSE IF @TRINHDO = N'C'
        SET @ThongBao = N'Không đủ câu hỏi! Cần ' + CAST(@SOCAUTHI AS NVARCHAR(10)) + N' câu C (hiện có: ' + CAST(@CountC AS NVARCHAR(10)) + N').';
    ELSE
        SET @ThongBao = N'Trình độ thi không hợp lệ (chỉ nhận A, B, C).';

    SELECT
        @HopLe     AS HOP_LE,
        @ThongBao  AS THONG_BAO,
        @SOCAUTHI  AS SO_CAU_YEU_CAU,
        @TRINHDO   AS TRINH_DO_THI,
        @CountA    AS SO_CAU_A_HIEN_CO,
        @CountB    AS SO_CAU_B_HIEN_CO,
        @CountC    AS SO_CAU_C_HIEN_CO;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_DangKyThi
    @MAGV      NCHAR(8),
    @MALOP     NCHAR(8),
    @MAMH      NCHAR(5),
    @TRINHDO   CHAR(1),
    @NGAYTHI   DATETIME,
    @LAN       SMALLINT,
    @SOCAUTHI  SMALLINT,
    @THOIGIAN  SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET @MAGV    = UPPER(LTRIM(RTRIM(@MAGV)));
    SET @MALOP   = UPPER(LTRIM(RTRIM(@MALOP)));
    SET @MAMH    = UPPER(LTRIM(RTRIM(@MAMH)));
    SET @TRINHDO = UPPER(LTRIM(RTRIM(@TRINHDO)));

    IF NOT EXISTS (SELECT 1 FROM dbo.GIAOVIEN WHERE RTRIM(MAGV) = @MAGV)
    BEGIN
        RAISERROR(N'Lỗi: Giáo viên không tồn tại!', 16, 1);
        RETURN -1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.LOP WHERE RTRIM(MALOP) = @MALOP)
    BEGIN
        RAISERROR(N'Lỗi: Lớp học không tồn tại!', 16, 1);
        RETURN -1;
    END

    IF NOT EXISTS (SELECT 1 FROM dbo.MONHOC WHERE RTRIM(MAMH) = @MAMH AND DAXOA = 0)
    BEGIN
        RAISERROR(N'Lỗi: Môn học không tồn tại hoặc đã bị xóa!', 16, 1);
        RETURN -1;
    END

    IF @TRINHDO NOT IN (N'A', N'B', N'C')
    BEGIN
        RAISERROR(N'Lỗi: Trình độ thi chỉ được là A, B hoặc C.', 16, 1);
        RETURN -1;
    END

    IF @LAN NOT IN (1, 2)
    BEGIN
        RAISERROR(N'Lỗi: Lần thi chỉ được phép là 1 hoặc 2.', 16, 1);
        RETURN -1;
    END

    IF @SOCAUTHI NOT BETWEEN 10 AND 100
    BEGIN
        RAISERROR(N'Lỗi: Số câu thi phải trong khoảng 10 đến 100.', 16, 1);
        RETURN -1;
    END

    IF @THOIGIAN NOT BETWEEN 5 AND 60
    BEGIN
        RAISERROR(N'Lỗi: Thời gian thi phải trong khoảng 5 đến 60 phút.', 16, 1);
        RETURN -1;
    END

    IF EXISTS (SELECT 1 FROM dbo.GIAOVIEN_DANGKY WHERE RTRIM(MALOP) = @MALOP AND RTRIM(MAMH) = @MAMH AND LAN = @LAN)
    BEGIN
        RAISERROR(N'Lỗi: Lớp %s đã được đăng ký thi môn %s lần %d rồi!', 16, 1, @MALOP, @MAMH, @LAN);
        RETURN -1;
    END

    IF @LAN = 2
    BEGIN
        DECLARE @NgayThiLan1 DATETIME;
        SELECT @NgayThiLan1 = NGAYTHI
        FROM dbo.GIAOVIEN_DANGKY
        WHERE RTRIM(MALOP) = @MALOP AND RTRIM(MAMH) = @MAMH AND LAN = 1;

        IF @NgayThiLan1 IS NULL
        BEGIN
            RAISERROR(N'Lỗi: Lớp này chưa được đăng ký thi Lần 1 cho môn học này. Không thể đăng ký Lần 2!', 16, 1);
            RETURN -1;
        END

        IF @NGAYTHI < CAST(@NgayThiLan1 AS DATE)
        BEGIN
            RAISERROR(N'Lỗi: Ngày thi lần 2 phải lớn hơn hoặc bằng ngày thi lần 1.', 16, 1);
            RETURN -1;
        END
    END

    IF (SELECT HOP_LE FROM dbo.fn_KiemTraSoLuongCauHoi(@MAMH, @TRINHDO, @SOCAUTHI)) = 0
    BEGIN
        RAISERROR(N'Lỗi: Số lượng câu hỏi trong bộ đề không đủ theo tỷ lệ 7/3 của trình độ %s.', 16, 1, @TRINHDO);
        RETURN -2;
    END

    INSERT INTO dbo.GIAOVIEN_DANGKY (MAGV, MALOP, MAMH, TRINHDO, NGAYTHI, LAN, SOCAUTHI, THOIGIAN)
    VALUES (@MAGV, @MALOP, @MAMH, @TRINHDO, @NGAYTHI, @LAN, @SOCAUTHI, @THOIGIAN);

    RETURN 0;
END;
GO

/*----------------------------------------------------------------------------
  NGHIỆP VỤ 7: THI – LỊCH THI, BỐC ĐỀ 7/3, NỘP BÀI VÀ CHẤM ĐIỂM
----------------------------------------------------------------------------*/

CREATE OR ALTER PROCEDURE dbo.sp_LayThongTinThi
    @MASV NCHAR(8),
    @MAMH NCHAR(5),
    @LAN  SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET @MASV = UPPER(LTRIM(RTRIM(@MASV)));
    SET @MAMH = UPPER(LTRIM(RTRIM(@MAMH)));

    DECLARE @MALOP NCHAR(8), @DAXOA BIT;
    SELECT @MALOP = MALOP, @DAXOA = DAXOA FROM dbo.SINHVIEN WHERE RTRIM(MASV) = @MASV;

    IF @MALOP IS NULL
    BEGIN
        RAISERROR(N'Lỗi: Sinh viên %s không tồn tại trong hệ thống.', 16, 1, @MASV);
        RETURN -1;
    END

    IF @DAXOA = 1
    BEGIN
        RAISERROR(N'Lỗi: Tài khoản sinh viên %s đang bị khóa.', 16, 1, @MASV);
        RETURN -1;
    END

    IF EXISTS (SELECT 1 FROM dbo.BANGDIEM WHERE RTRIM(MASV) = @MASV AND RTRIM(MAMH) = @MAMH AND LAN = @LAN)
    BEGIN
        RAISERROR(N'Thông báo: Sinh viên %s đã thi môn %s lần %d rồi! Không được thi lại.', 16, 1, @MASV, @MAMH, @LAN);
        RETURN -2;
    END

    IF @LAN = 2 AND NOT EXISTS (SELECT 1 FROM dbo.BANGDIEM WHERE RTRIM(MASV) = @MASV AND RTRIM(MAMH) = @MAMH AND LAN = 1)
    BEGIN
        RAISERROR(N'Lỗi: Sinh viên chưa thi Lần 1 cho môn này nên không thể thi Lần 2.', 16, 1);
        RETURN -3;
    END

    SELECT
        RTRIM(SV.MASV) AS MASV,
        (SV.HO + N' ' + SV.TEN) AS HOTEN_SV,
        RTRIM(L.MALOP) AS MALOP,
        L.TENLOP,
        RTRIM(MH.MAMH) AS MAMH,
        MH.TENMH,
        RTRIM(DK.TRINHDO) AS TRINHDO,
        DK.LAN, DK.SOCAUTHI, DK.THOIGIAN, DK.NGAYTHI
    FROM dbo.GIAOVIEN_DANGKY DK
    INNER JOIN dbo.LOP     L ON DK.MALOP = L.MALOP
    INNER JOIN dbo.MONHOC  MH ON DK.MAMH = MH.MAMH
    INNER JOIN dbo.SINHVIEN SV ON SV.MALOP = L.MALOP
    WHERE RTRIM(SV.MASV) = @MASV
      AND RTRIM(DK.MAMH) = @MAMH
      AND DK.LAN = @LAN;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_LayDeThi
    @MASV NCHAR(8),
    @MAMH NCHAR(5),
    @LAN  SMALLINT
AS
BEGIN
    SET NOCOUNT ON;
    SET @MASV = UPPER(LTRIM(RTRIM(@MASV)));
    SET @MAMH = UPPER(LTRIM(RTRIM(@MAMH)));

    DECLARE @MALOP NCHAR(8);
    SELECT @MALOP = MALOP FROM dbo.SINHVIEN WHERE RTRIM(MASV) = @MASV;

    DECLARE @TRINHDO NCHAR(1), @SOCAUTHI SMALLINT;
    SELECT @TRINHDO = TRINHDO, @SOCAUTHI = SOCAUTHI
    FROM dbo.GIAOVIEN_DANGKY
    WHERE RTRIM(MALOP) = RTRIM(@MALOP) AND RTRIM(MAMH) = @MAMH AND LAN = @LAN;

    IF @SOCAUTHI IS NULL
    BEGIN
        RAISERROR(N'Lỗi: Lớp chưa có lịch đăng ký thi cho môn học và lần thi này!', 16, 1);
        RETURN -1;
    END

    SET @TRINHDO = UPPER(RTRIM(@TRINHDO));
    DECLARE @SoCauChinh INT = CEILING(@SOCAUTHI * 0.7);
    DECLARE @SoCauPhu   INT = @SOCAUTHI - @SoCauChinh;

    IF (SELECT HOP_LE FROM dbo.fn_KiemTraSoLuongCauHoi(@MAMH, @TRINHDO, @SOCAUTHI)) = 0
    BEGIN
        RAISERROR(N'Lỗi: Bộ đề không đủ câu hỏi theo tỷ lệ 7/3 cho trình độ %s.', 16, 1, @TRINHDO);
        RETURN -2;
    END

    CREATE TABLE #De (
        STT     INT IDENTITY(1,1),
        CAUHOI  INT,
        MAMH    NCHAR(5),
        TRINHDO NCHAR(1),
        NOIDUNG NVARCHAR(500),
        A NVARCHAR(200), B NVARCHAR(200), C NVARCHAR(200), D NVARCHAR(200)
    );

    -- Lần 2 bốc đề mới độc lập; câu có thể trùng lần 1 nhưng không trùng trong cùng 1 bài (NOT IN)
    IF @TRINHDO = N'C'
    BEGIN
        INSERT INTO #De (CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D)
        SELECT TOP (@SOCAUTHI) CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D
        FROM dbo.BODE
        WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = N'C'
        ORDER BY NEWID();
    END
    ELSE
    BEGIN
        DECLARE @Chinh NCHAR(1) = @TRINHDO;   -- A → A, B → B
        DECLARE @Phu   NCHAR(3) = CASE WHEN @TRINHDO = N'A' THEN N'BC' ELSE N'C' END;

        INSERT INTO #De (CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D)
        SELECT TOP (@SoCauChinh) CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D
        FROM dbo.BODE
        WHERE RTRIM(MAMH) = @MAMH AND RTRIM(TRINHDO) = @Chinh
        ORDER BY NEWID();

        INSERT INTO #De (CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D)
        SELECT TOP (@SoCauPhu) CAUHOI, MAMH, TRINHDO, NOIDUNG, A, B, C, D
        FROM dbo.BODE
        WHERE RTRIM(MAMH) = @MAMH
          AND RTRIM(TRINHDO) IN (N'B', N'C')
          AND RTRIM(TRINHDO) <> @Chinh
          AND CAUHOI NOT IN (SELECT CAUHOI FROM #De)
        ORDER BY NEWID();
    END

    SELECT
        STT,
        CAUHOI,
        RTRIM(MAMH) AS MAMH,
        RTRIM(TRINHDO) AS TRINHDO,
        NOIDUNG, A, B, C, D
    FROM #De
    ORDER BY STT;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_NopBaiVaChamDiem
    @MASV              NCHAR(8),
    @MAMH              NCHAR(5),
    @LAN               SMALLINT,
    @ChuoiBaiLam       NVARCHAR(MAX),
    @DANH_SACH_CAUHOI  NVARCHAR(MAX) = NULL   -- tùy chọn: '5,9,12,...' đúng đề đã bốc
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @MASV = UPPER(LTRIM(RTRIM(@MASV)));
    SET @MAMH = UPPER(LTRIM(RTRIM(@MAMH)));

    IF NOT EXISTS (SELECT 1 FROM dbo.SINHVIEN WHERE RTRIM(MASV) = @MASV)
    BEGIN
        RAISERROR(N'Lỗi: Sinh viên không tồn tại!', 16, 1);
        RETURN -1;
    END

    IF EXISTS (SELECT 1 FROM dbo.BANGDIEM WHERE RTRIM(MASV) = @MASV AND RTRIM(MAMH) = @MAMH AND LAN = @LAN)
    BEGIN
        RAISERROR(N'Lỗi: Bài thi môn này lần %d của sinh viên đã được ghi nhận trước đó!', 16, 1, @LAN);
        RETURN -1;
    END

    DECLARE @LocDe NVARCHAR(MAX) = NULL;
    IF NULLIF(LTRIM(RTRIM(@DANH_SACH_CAUHOI)), N'') IS NOT NULL
        SET @LocDe = N',' + REPLACE(@DANH_SACH_CAUHOI, N' ', N'') + N',';

    CREATE TABLE #BaiLam (
        CAUHOI       INT PRIMARY KEY,
        DAP_AN_CHON  CHAR(1),
        DAP_AN_DUNG  CHAR(1),
        LA_DUNG      BIT
    );

    INSERT INTO #BaiLam (CAUHOI, DAP_AN_CHON, DAP_AN_DUNG, LA_DUNG)
    SELECT
        T.CauHoiID,
        T.DapAnChon,
        RTRIM(B.DAP_AN),
        CASE WHEN T.DapAnChon = RTRIM(B.DAP_AN) THEN 1 ELSE 0 END
    FROM (
        SELECT DISTINCT
            TRY_CAST(SUBSTRING(value, 1, CHARINDEX(N':', value) - 1) AS INT) AS CauHoiID,
            UPPER(LTRIM(RTRIM(SUBSTRING(value, CHARINDEX(N':', value) + 1, 4000)))) AS DapAnChon
        FROM STRING_SPLIT(@ChuoiBaiLam, N',')
        WHERE CHARINDEX(N':', value) > 0
    ) T
    INNER JOIN dbo.BODE B ON T.CauHoiID = B.CAUHOI
    WHERE T.CauHoiID IS NOT NULL
      AND (@LocDe IS NULL OR @LocDe LIKE N'%,' + CAST(T.CauHoiID AS NVARCHAR(10)) + N',%');

    DECLARE @TongSoCau INT = (SELECT COUNT(*) FROM #BaiLam);

    IF @TongSoCau = 0
    BEGIN
        RAISERROR(N'Lỗi: Dữ liệu bài làm không hợp lệ hoặc rỗng!', 16, 1);
        RETURN -1;
    END

    DECLARE @SoCauDung INT = (SELECT COUNT(*) FROM #BaiLam WHERE LA_DUNG = 1);
    DECLARE @DIEM FLOAT = ROUND((CAST(@SoCauDung AS FLOAT) / @TongSoCau) * 10.0, 2);
    DECLARE @ChuoiChiTiet NVARCHAR(MAX) = STUFF((
        SELECT N';' + CAST(CAUHOI AS NVARCHAR(10)) + N':' + ISNULL(DAP_AN_CHON, N'X')
        FROM #BaiLam
        ORDER BY CAUHOI
        FOR XML PATH(''), TYPE).value('.', 'nvarchar(max)'), 1, 1, N'');

    INSERT INTO dbo.BANGDIEM (MASV, MAMH, LAN, NGAYTHI, DIEM, BAITHI)
    VALUES (@MASV, @MAMH, @LAN, GETDATE(), @DIEM, @ChuoiChiTiet);

    SELECT
        RTRIM(@MASV)   AS MASV,
        RTRIM(@MAMH)   AS MAMH,
        @LAN           AS LAN,
        @TongSoCau     AS TONG_SO_CAU,
        @SoCauDung     AS SO_CAU_DUNG,
        @TongSoCau - @SoCauDung AS SO_CAU_SAI,
        @DIEM          AS DIEM_SO;
    RETURN 0;
END;
GO

PRINT N'=== ĐÃ CÀI ĐẶT NGHIỆP VỤ THI NGƯỜI 2 (Nghiệp vụ 5, 6, 7) ===';
GO
