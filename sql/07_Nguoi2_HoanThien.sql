/* Người 2: Nghiệp vụ 5 (Nhập đề), 6 (Chuẩn bị thi), 7 (Thi trắc nghiệm).
   Chạy trong database đích đã có schema 01_Setup_TRAC_NGHIEM.sql; KHÔNG chứa USE.
   Đã tối ưu truy vấn: Index Seek trên CAUTHI(CAUHOI), gộp đếm câu 1 lần trên
   IX_BODE_MaMH_TrinhDo, khử phép kết & chọn/chiếu trước kết sau ở sp_LayLichThiCuaSinhVien,
   và tự dọn các SP/Trigger bản nháp cũ không còn sử dụng. */
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO
DROP PROCEDURE IF EXISTS
    dbo.sp_ThemCauHoi,
    dbo.sp_SuaCauHoi,
    dbo.sp_LayDanhSachBoDe,
    dbo.sp_KiemTraChiTietSoLuongDeThi,
    dbo.sp_LayThongTinThi,
    dbo.sp_LayDeThi,
    dbo.sp_NopBaiVaChamDiem,
    dbo.N2_DanhSachCauHoi,
    dbo.N2_LuuCauHoi,
    dbo.N2_XoaCauHoi,
    dbo.N2_KiemTraDe,
    dbo.N2_DangKyThi,
    dbo.N2_DanhSachDangKy,
    dbo.N2_LichThi,
    dbo.N2_BatDau,
    dbo.N2_LuuDapAn,
    dbo.N2_NopBai,
    dbo.N2_ChamNoiBo;
DROP FUNCTION IF EXISTS dbo.fn_KiemTraSoLuongCauHoi;
DROP TRIGGER IF EXISTS
    dbo.tr_N2_DongBoBangDiem,
    dbo.tr_N2_BaoVeSinhVienPhienThi,
    dbo.tr_N2_BaoVeCauHoi;
GO
IF OBJECT_ID(N'dbo.PHIENTHI', N'U') IS NULL
CREATE TABLE dbo.PHIENTHI (
    MASV nchar(8) NOT NULL, MAMH nchar(5) NOT NULL, LAN smallint NOT NULL,
    MALOP nchar(8) NOT NULL, BATDAU datetime2(3) NOT NULL, HANCHOT datetime2(3) NOT NULL,
    SOCAU smallint NOT NULL, DANOP bit NOT NULL DEFAULT 0,
    CONSTRAINT PK_PHIENTHI PRIMARY KEY (MASV,MAMH,LAN),
    CONSTRAINT FK_PHIENTHI_SV FOREIGN KEY (MASV) REFERENCES dbo.SINHVIEN(MASV),
    CONSTRAINT FK_PHIENTHI_DK FOREIGN KEY (MALOP,MAMH,LAN) REFERENCES dbo.GIAOVIEN_DANGKY(MALOP,MAMH,LAN)
);
IF OBJECT_ID(N'dbo.CAUTHI', N'U') IS NULL
CREATE TABLE dbo.CAUTHI (
    MASV nchar(8) NOT NULL, MAMH nchar(5) NOT NULL, LAN smallint NOT NULL,
    STT smallint NOT NULL, CAUHOI int NOT NULL, NOIDUNG nvarchar(500) NOT NULL,
    A nvarchar(200) NOT NULL, B nvarchar(200) NOT NULL, C nvarchar(200) NOT NULL, D nvarchar(200) NOT NULL,
    DAP_AN nchar(1) NOT NULL, DA_CHON nchar(1) NULL,
    CONSTRAINT PK_CAUTHI PRIMARY KEY (MASV,MAMH,LAN,CAUHOI),
    CONSTRAINT UQ_CAUTHI_STT UNIQUE (MASV,MAMH,LAN,STT),
    CONSTRAINT FK_CAUTHI_PHIEN FOREIGN KEY (MASV,MAMH,LAN) REFERENCES dbo.PHIENTHI(MASV,MAMH,LAN),
    CONSTRAINT FK_CAUTHI_BODE FOREIGN KEY (CAUHOI) REFERENCES dbo.BODE(CAUHOI),
    CONSTRAINT CK_CAUTHI_CHON CHECK (DA_CHON IS NULL OR DA_CHON IN (N'A',N'B',N'C',N'D'))
);
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.CAUTHI') AND name = N'IX_CAUTHI_CAUHOI')
    CREATE NONCLUSTERED INDEX IX_CAUTHI_CAUHOI ON dbo.CAUTHI (CAUHOI);
GO
/* Di chuyển dữ liệu nếu còn 2 bảng cũ N2_PhienThi / N2_CauThi và xóa bảng cũ. */
IF OBJECT_ID(N'dbo.N2_PhienThi', N'U') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql N'
        INSERT INTO dbo.PHIENTHI (MASV, MAMH, LAN, MALOP, BATDAU, HANCHOT, SOCAU, DANOP)
        SELECT MASV, MAMH, LAN, MALOP, BATDAU, HANCHOT, SOCAU, DANOP
        FROM dbo.N2_PhienThi s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.PHIENTHI d
            WHERE d.MASV = s.MASV AND d.MAMH = s.MAMH AND d.LAN = s.LAN
        );';
END;
IF OBJECT_ID(N'dbo.N2_CauThi', N'U') IS NOT NULL
BEGIN
    EXEC sys.sp_executesql N'
        INSERT INTO dbo.CAUTHI (MASV, MAMH, LAN, STT, CAUHOI, NOIDUNG, A, B, C, D, DAP_AN, DA_CHON)
        SELECT MASV, MAMH, LAN, STT, CAUHOI, NOIDUNG, A, B, C, D, DAP_AN, DA_CHON
        FROM dbo.N2_CauThi s
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.CAUTHI d
            WHERE d.MASV = s.MASV AND d.MAMH = s.MAMH AND d.LAN = s.LAN AND d.CAUHOI = s.CAUHOI
        );';
    DROP TABLE dbo.N2_CauThi;
END;
IF OBJECT_ID(N'dbo.N2_PhienThi', N'U') IS NOT NULL
    DROP TABLE dbo.N2_PhienThi;
GO
/* Đồng bộ dữ liệu bài thi có sẵn trong BANGDIEM sang PHIENTHI & CAUTHI để Index Seek 100% và hỗ trợ thi lại lần 2 dùng lại đề lần 1. */
INSERT INTO dbo.PHIENTHI (MASV, MAMH, LAN, MALOP, BATDAU, HANCHOT, SOCAU, DANOP)
SELECT
    bd.MASV,
    bd.MAMH,
    bd.LAN,
    sv.MALOP,
    DATEADD(minute, -ISNULL(dk.THOIGIAN, 15), bd.NGAYTHI),
    bd.NGAYTHI,
    CAST(ISNULL(NULLIF(cnt.SO_CAU, 0), dk.SOCAUTHI) AS smallint),
    CAST(1 AS bit)
FROM dbo.BANGDIEM bd
INNER JOIN dbo.SINHVIEN sv ON sv.MASV = bd.MASV
INNER JOIN dbo.GIAOVIEN_DANGKY dk ON dk.MALOP = sv.MALOP AND dk.MAMH = bd.MAMH AND dk.LAN = bd.LAN
OUTER APPLY (
    SELECT COUNT(*) AS SO_CAU
    FROM OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(ISNULL(bd.BAITHI, N''))), N'json'), N';', N'","') + N'"]') j
    WHERE CHARINDEX(N':', j.[value]) > 1
) cnt
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.PHIENTHI p
    WHERE p.MASV = bd.MASV AND p.MAMH = bd.MAMH AND p.LAN = bd.LAN
);

INSERT INTO dbo.CAUTHI (MASV, MAMH, LAN, STT, CAUHOI, NOIDUNG, A, B, C, D, DAP_AN, DA_CHON)
SELECT
    bd.MASV,
    bd.MAMH,
    bd.LAN,
    CAST(ROW_NUMBER() OVER (PARTITION BY bd.MASV, bd.MAMH, bd.LAN ORDER BY CAST(j.[key] AS int)) AS smallint),
    b.CAUHOI,
    b.NOIDUNG,
    b.A,
    b.B,
    b.C,
    b.D,
    b.DAP_AN,
    CASE
        WHEN UPPER(LTRIM(RTRIM(SUBSTRING(j.[value], CHARINDEX(N':', j.[value]) + 1, 10)))) IN (N'A', N'B', N'C', N'D')
        THEN CAST(UPPER(LTRIM(RTRIM(SUBSTRING(j.[value], CHARINDEX(N':', j.[value]) + 1, 10)))) AS nchar(1))
        ELSE NULL
    END
FROM dbo.BANGDIEM bd
INNER JOIN dbo.PHIENTHI p ON p.MASV = bd.MASV AND p.MAMH = bd.MAMH AND p.LAN = bd.LAN
CROSS APPLY OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(ISNULL(bd.BAITHI, N''))), N'json'), N';', N'","') + N'"]') j
INNER JOIN dbo.BODE b
    ON b.CAUHOI = TRY_CAST(LTRIM(RTRIM(LEFT(j.[value], CASE WHEN CHARINDEX(N':', j.[value]) > 1 THEN CHARINDEX(N':', j.[value]) - 1 ELSE 0 END))) AS int)
WHERE bd.BAITHI IS NOT NULL
  AND CHARINDEX(N':', j.[value]) > 1
  AND NOT EXISTS (
      SELECT 1 FROM dbo.CAUTHI c
      WHERE c.MASV = bd.MASV AND c.MAMH = bd.MAMH AND c.LAN = bd.LAN
  );
GO
/* Đồng bộ tự động khi chèn trực tiếp vào BANGDIEM và chặn sửa điểm/bài thi đã nộp. */
CREATE OR ALTER TRIGGER dbo.trg_DongBoBangDiem ON dbo.BANGDIEM AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM deleted)
        THROW 51015, N'Kết quả bài thi đã ghi nhận trong BANGDIEM là bất biến, không được phép chỉnh sửa.', 1;

    IF NOT EXISTS (
        SELECT 1 FROM inserted i
        WHERE NOT EXISTS (SELECT 1 FROM dbo.CAUTHI c WHERE c.MASV = i.MASV AND c.MAMH = i.MAMH AND c.LAN = i.LAN)
    )
        RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        INNER JOIN dbo.SINHVIEN sv ON sv.MASV = i.MASV
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.GIAOVIEN_DANGKY dk
            WHERE dk.MALOP = sv.MALOP AND dk.MAMH = i.MAMH AND dk.LAN = i.LAN
        )
    )
        THROW 51016, N'Lớp của sinh viên chưa được đăng ký lịch thi cho môn học và lần thi này.', 1;

    INSERT INTO dbo.PHIENTHI (MASV, MAMH, LAN, MALOP, BATDAU, HANCHOT, SOCAU, DANOP)
    SELECT
        i.MASV, i.MAMH, i.LAN, sv.MALOP,
        DATEADD(minute, -ISNULL(dk.THOIGIAN, 15), i.NGAYTHI),
        i.NGAYTHI,
        CAST(ISNULL(NULLIF(cnt.SO_CAU, 0), dk.SOCAUTHI) AS smallint),
        CAST(1 AS bit)
    FROM inserted i
    INNER JOIN dbo.SINHVIEN sv ON sv.MASV = i.MASV
    INNER JOIN dbo.GIAOVIEN_DANGKY dk ON dk.MALOP = sv.MALOP AND dk.MAMH = i.MAMH AND dk.LAN = i.LAN
    OUTER APPLY (
        SELECT COUNT(*) AS SO_CAU
        FROM OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(ISNULL(i.BAITHI, N''))), N'json'), N';', N'","') + N'"]') j
        WHERE CHARINDEX(N':', j.[value]) > 1
    ) cnt
    WHERE NOT EXISTS (
        SELECT 1 FROM dbo.PHIENTHI p
        WHERE p.MASV = i.MASV AND p.MAMH = i.MAMH AND p.LAN = i.LAN
    );

    INSERT INTO dbo.CAUTHI (MASV, MAMH, LAN, STT, CAUHOI, NOIDUNG, A, B, C, D, DAP_AN, DA_CHON)
    SELECT
        i.MASV, i.MAMH, i.LAN,
        CAST(ROW_NUMBER() OVER (PARTITION BY i.MASV, i.MAMH, i.LAN ORDER BY CAST(j.[key] AS int)) AS smallint),
        b.CAUHOI, b.NOIDUNG, b.A, b.B, b.C, b.D, b.DAP_AN,
        CASE
            WHEN UPPER(LTRIM(RTRIM(SUBSTRING(j.[value], CHARINDEX(N':', j.[value]) + 1, 10)))) IN (N'A', N'B', N'C', N'D')
            THEN CAST(UPPER(LTRIM(RTRIM(SUBSTRING(j.[value], CHARINDEX(N':', j.[value]) + 1, 10)))) AS nchar(1))
            ELSE NULL
        END
    FROM inserted i
    CROSS APPLY OPENJSON(N'["' + REPLACE(STRING_ESCAPE(LTRIM(RTRIM(ISNULL(i.BAITHI, N''))), N'json'), N';', N'","') + N'"]') j
    INNER JOIN dbo.BODE b
        ON b.CAUHOI = TRY_CAST(LTRIM(RTRIM(LEFT(j.[value], CASE WHEN CHARINDEX(N':', j.[value]) > 1 THEN CHARINDEX(N':', j.[value]) - 1 ELSE 0 END))) AS int)
    WHERE i.BAITHI IS NOT NULL
      AND CHARINDEX(N':', j.[value]) > 1
      AND NOT EXISTS (
          SELECT 1 FROM dbo.CAUTHI c
          WHERE c.MASV = i.MASV AND c.MAMH = i.MAMH AND c.LAN = i.LAN
      );
END;
GO
/* Bảo vệ sinh viên đang có phiên thi (PHIENTHI): không cho xóa hoặc chuyển lớp. */
CREATE OR ALTER TRIGGER dbo.trg_BaoVeSinhVienPhienThi ON dbo.SINHVIEN AFTER UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM deleted d
        LEFT JOIN inserted i ON i.MASV = d.MASV
        WHERE (i.MASV IS NULL OR (d.DAXOA = 0 AND i.DAXOA = 1) OR d.MALOP <> i.MALOP)
          AND EXISTS (SELECT 1 FROM dbo.PHIENTHI p WHERE p.MASV = d.MASV)
    )
        THROW 51013, N'Sinh viên đã phát sinh phiên thi, không thể xóa hoặc chuyển lớp.', 1;
END;
GO
/* Bảo vệ câu hỏi đã phát bằng 100% Index Seek trên IX_CAUTHI_CAUHOI và kiểm soát quyền sở hữu MAGV. */
CREATE OR ALTER TRIGGER dbo.trg_BaoVeCauHoi ON dbo.BODE AFTER UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN dbo.CAUTHI c WITH (INDEX = IX_CAUTHI_CAUHOI)
            ON c.CAUHOI = d.CAUHOI
    )
        THROW 51000, N'Câu hỏi đã được sử dụng, không thể sửa hoặc xóa.', 1;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        INNER JOIN inserted i ON i.CAUHOI = d.CAUHOI
        WHERE i.MAGV <> d.MAGV
    )
        THROW 51014, N'Không được phép thay đổi mã giáo viên biên soạn câu hỏi.', 1;

    IF ISNULL(IS_SRVROLEMEMBER(N'sysadmin'), 0) <> 1
       AND ISNULL(IS_MEMBER(N'db_owner'), 0) <> 1
       AND EXISTS (
           SELECT 1
           FROM deleted d
           WHERE d.MAGV <> CAST(UPPER(LTRIM(RTRIM(SUSER_SNAME()))) AS nchar(8))
       )
        THROW 51014, N'Bạn chỉ được phép sửa hoặc xóa câu hỏi do chính mình biên soạn.', 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LayDanhSachCauHoi @MAMH nchar(5)=NULL,@TRINHDO nchar(1)=NULL,@TIM nvarchar(200)=NULL AS
BEGIN
 SET NOCOUNT ON;
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=SUSER_SNAME()) THROW 51001,N'Chỉ giáo viên được phép.',1;
 SELECT CAUHOI,MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV FROM dbo.BODE
 WHERE (@MAMH IS NULL OR MAMH=@MAMH) AND (@TRINHDO IS NULL OR TRINHDO=@TRINHDO)
 AND (@TIM IS NULL OR CHARINDEX(@TIM,NOIDUNG)>0) ORDER BY CAUHOI DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LuuCauHoi @CAUHOI int=NULL,@MAMH nchar(5),@TRINHDO nchar(1),@NOIDUNG nvarchar(500),@A nvarchar(200),@B nvarchar(200),@C nvarchar(200),@D nvarchar(200),@DAP_AN nchar(1) AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @gvKey nchar(8)=CAST(UPPER(LTRIM(RTRIM(SUSER_SNAME()))) AS nchar(8));
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=@gvKey) THROW 51001,N'Chỉ giáo viên được phép.',1;
 IF @TRINHDO IS NULL OR @TRINHDO NOT IN (N'A',N'B',N'C') OR @DAP_AN IS NULL OR @DAP_AN NOT IN(N'A',N'B',N'C',N'D')
 OR NULLIF(LTRIM(RTRIM(@NOIDUNG)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@A)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@B)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@C)),N'') IS NULL OR NULLIF(LTRIM(RTRIM(@D)),N'') IS NULL
 OR NOT EXISTS(SELECT 1 FROM dbo.MONHOC WHERE MAMH=@MAMH AND DAXOA=0) THROW 51002,N'Dữ liệu câu hỏi không hợp lệ.',1;
 IF @CAUHOI IS NULL BEGIN
  INSERT dbo.BODE(MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV) VALUES(@MAMH,@TRINHDO,@NOIDUNG,@A,@B,@C,@D,@DAP_AN,@gvKey);
  SELECT CONVERT(int,SCOPE_IDENTITY()) AS CAUHOI;
 END ELSE BEGIN
  DECLARE @chuSoHuuLuu nchar(8);
  SELECT @chuSoHuuLuu=MAGV FROM dbo.BODE WHERE CAUHOI=@CAUHOI;
  IF @chuSoHuuLuu IS NULL THROW 51003,N'Không tìm thấy câu hỏi.',1;
  IF @chuSoHuuLuu<>@gvKey AND ISNULL(IS_SRVROLEMEMBER(N'sysadmin'),0)<>1
   THROW 51014,N'Bạn chỉ được phép sửa câu hỏi do chính mình biên soạn.',1;
  UPDATE dbo.BODE SET MAMH=@MAMH,TRINHDO=@TRINHDO,NOIDUNG=@NOIDUNG,A=@A,B=@B,C=@C,D=@D,DAP_AN=@DAP_AN WHERE CAUHOI=@CAUHOI;
  SELECT @CAUHOI AS CAUHOI;
 END
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_XoaCauHoi @CAUHOI int AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @gvKey nchar(8)=CAST(UPPER(LTRIM(RTRIM(SUSER_SNAME()))) AS nchar(8));
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=@gvKey) THROW 51001,N'Chỉ giáo viên được phép.',1;
 DECLARE @chuSoHuuXoa nchar(8);
 SELECT @chuSoHuuXoa=MAGV FROM dbo.BODE WHERE CAUHOI=@CAUHOI;
 IF @chuSoHuuXoa IS NULL THROW 51003,N'Không tìm thấy câu hỏi.',1;
 IF @chuSoHuuXoa<>@gvKey AND ISNULL(IS_SRVROLEMEMBER(N'sysadmin'),0)<>1
  THROW 51014,N'Bạn chỉ được phép xóa câu hỏi do chính mình biên soạn.',1;
 IF EXISTS(SELECT 1 FROM dbo.CAUTHI WITH (INDEX = IX_CAUTHI_CAUHOI) WHERE CAUHOI=@CAUHOI)
  THROW 51000,N'Câu hỏi đã được sử dụng, không thể sửa hoặc xóa.',1;
 DELETE dbo.BODE WHERE CAUHOI=@CAUHOI;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_KiemTraSoLuongDeThi @MAMH nchar(5),@TRINHDO nchar(1),@SOCAU smallint AS
BEGIN
 SET NOCOUNT ON;
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=SUSER_SNAME()) THROW 51001,N'Chỉ giáo viên được phép.',1;
 IF @SOCAU IS NULL OR @SOCAU NOT BETWEEN 10 AND 100 OR @TRINHDO IS NULL OR @TRINHDO NOT IN(N'A',N'B',N'C') OR NOT EXISTS(SELECT 1 FROM dbo.MONHOC WHERE MAMH=@MAMH AND DAXOA=0) THROW 51004,N'Thông số đề không hợp lệ.',1;
 DECLARE @chinh int=0,@thap int=0,@can int=CEILING(@SOCAU*0.7);
 -- Đếm gộp cả câu chính và câu thấp hơn trong 1 lần duyệt duy nhất trên IX_BODE_MaMH_TrinhDo
 SELECT
  @chinh=ISNULL(SUM(CASE WHEN TRINHDO=@TRINHDO THEN 1 ELSE 0 END),0),
  @thap=ISNULL(SUM(CASE WHEN (@TRINHDO=N'A' AND TRINHDO IN(N'B',N'C')) OR (@TRINHDO=N'B' AND TRINHDO=N'C') THEN 1 ELSE 0 END),0)
 FROM dbo.BODE WITH (INDEX=IX_BODE_MaMH_TrinhDo)
 WHERE MAMH=@MAMH;
 SELECT @chinh AS SO_CAU_CHINH,@thap AS SO_CAU_THAP,CAST(CASE WHEN @chinh>=@SOCAU OR (@TRINHDO<>N'C' AND @chinh>=@can AND @thap>=@SOCAU-@can) THEN 1 ELSE 0 END AS bit) AS HOP_LE;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_DangKyThi @MALOP nchar(8),@MAMH nchar(5),@TRINHDO nchar(1),@LAN smallint,@SOCAU smallint,@NGAYTHI datetime,@THOIGIAN smallint AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @gv nvarchar(128)=SUSER_SNAME();
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=@gv) THROW 51001,N'Chỉ giáo viên được phép.',1;
 IF @LAN IS NULL OR @LAN NOT BETWEEN 1 AND 2 OR @SOCAU IS NULL OR @SOCAU NOT BETWEEN 10 AND 100 OR @THOIGIAN IS NULL OR @THOIGIAN NOT BETWEEN 5 AND 60 OR @NGAYTHI IS NULL OR @NGAYTHI<GETDATE() OR @TRINHDO IS NULL OR @TRINHDO NOT IN(N'A',N'B',N'C') OR NOT EXISTS(SELECT 1 FROM dbo.LOP WHERE MALOP=@MALOP) OR NOT EXISTS(SELECT 1 FROM dbo.MONHOC WHERE MAMH=@MAMH AND DAXOA=0) THROW 51004,N'Thông số đăng ký không hợp lệ.',1;
 BEGIN TRAN;
 DECLARE @chinh int=0,@thap int=0,@can int=CEILING(@SOCAU*0.7);
 SELECT
  @chinh=ISNULL(SUM(CASE WHEN TRINHDO=@TRINHDO THEN 1 ELSE 0 END),0),
  @thap=ISNULL(SUM(CASE WHEN (@TRINHDO=N'A' AND TRINHDO IN(N'B',N'C')) OR (@TRINHDO=N'B' AND TRINHDO=N'C') THEN 1 ELSE 0 END),0)
 FROM dbo.BODE WITH (INDEX=IX_BODE_MaMH_TrinhDo, HOLDLOCK)
 WHERE MAMH=@MAMH;
 IF NOT (@chinh>=@SOCAU OR (@TRINHDO<>N'C' AND @chinh>=@can AND @thap>=@SOCAU-@can)) THROW 51005,N'Không đủ câu hỏi.',1;
 INSERT dbo.GIAOVIEN_DANGKY(MAGV,MALOP,MAMH,TRINHDO,NGAYTHI,LAN,SOCAUTHI,THOIGIAN) VALUES(@gv,@MALOP,@MAMH,@TRINHDO,@NGAYTHI,@LAN,@SOCAU,@THOIGIAN);
 COMMIT;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LayDanhSachDangKyThi AS
BEGIN
 SET NOCOUNT ON;
 IF ISNULL(IS_MEMBER(N'role_GiaoVien'),0)<>1 OR NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN WHERE MAGV=SUSER_SNAME()) THROW 51001,N'Chỉ giáo viên được phép.',1;
 SELECT MAGV,MALOP,MAMH,TRINHDO,NGAYTHI,LAN,SOCAUTHI,THOIGIAN FROM dbo.GIAOVIEN_DANGKY ORDER BY NGAYTHI DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LayLichThiCuaSinhVien AS
BEGIN
 SET NOCOUNT ON;
 IF ISNULL(IS_MEMBER(N'role_SinhVien'),0)<>1 OR ISNULL(IS_MEMBER(N'role_GiaoVien'),0)=1 THROW 51006,N'Chỉ sinh viên được phép.',1;
 DECLARE @sv nchar(8),@ho nvarchar(40),@ten nvarchar(10),@lop nchar(8),@tenlop nvarchar(40);
 -- Khử 2 phép kết SINHVIEN và LOP: truy vấn riêng 1 dòng theo khóa chính
 SELECT @sv=MASV,@ho=HO,@ten=TEN,@lop=MALOP FROM dbo.SINHVIEN WHERE MASV=CAST(SUSER_SNAME() AS nchar(8)) AND DAXOA=0;
 IF @sv IS NULL THROW 51006,N'Chỉ sinh viên được phép.',1;
 SELECT @tenlop=TENLOP FROM dbo.LOP WHERE MALOP=@lop;
 -- Chọn/chiếu trước, phép kết thực hiện sau
 SELECT @lop AS MALOP,@tenlop AS TENLOP,@sv AS MASV,@ho AS HO,@ten AS TEN,d.MAMH,m.TENMH,d.TRINHDO,d.NGAYTHI,d.LAN,d.SOCAUTHI,d.THOIGIAN
 FROM (SELECT MAMH,TRINHDO,NGAYTHI,LAN,SOCAUTHI,THOIGIAN FROM dbo.GIAOVIEN_DANGKY WHERE MALOP=@lop) d
 INNER JOIN (SELECT MAMH,TENMH FROM dbo.MONHOC WHERE DAXOA=0) m ON m.MAMH=d.MAMH
 ORDER BY d.NGAYTHI DESC;
END;
GO
/* Internal: caller holds update lock on session in a transaction. Never grant execute. */
CREATE OR ALTER PROCEDURE dbo.sp_ChamDiemNoiBo @MASV nchar(8),@MAMH nchar(5),@LAN smallint AS
BEGIN
 SET NOCOUNT ON;
 DECLARE @count int,@correct int,@bai nvarchar(max),@diem float;
 SELECT @count=SOCAU FROM dbo.PHIENTHI WHERE MASV=@MASV AND MAMH=@MAMH AND LAN=@LAN AND DANOP=0;
 IF @count IS NULL THROW 51007,N'Bài thi đã nộp hoặc không tồn tại.',1;
 IF (SELECT COUNT(*) FROM dbo.CAUTHI WHERE MASV=@MASV AND MAMH=@MAMH AND LAN=@LAN)<>@count THROW 51008,N'Dữ liệu đề không đầy đủ.',1;
 SELECT @correct=COUNT(*) FROM dbo.CAUTHI WHERE MASV=@MASV AND MAMH=@MAMH AND LAN=@LAN AND DA_CHON=DAP_AN;
 SELECT @bai=STUFF((SELECT N';'+CONVERT(nvarchar(11),CAUHOI)+N':'+COALESCE(DA_CHON,N'X') FROM dbo.CAUTHI WHERE MASV=@MASV AND MAMH=@MAMH AND LAN=@LAN ORDER BY STT FOR XML PATH(''),TYPE).value('.','nvarchar(max)'),1,1,N'');
 SET @diem=ROUND(10.0*@correct/@count,2);
 INSERT dbo.BANGDIEM(MASV,MAMH,LAN,NGAYTHI,DIEM,BAITHI) VALUES(@MASV,@MAMH,@LAN,GETDATE(),@diem,@bai);
 UPDATE dbo.PHIENTHI SET DANOP=1 WHERE MASV=@MASV AND MAMH=@MAMH AND LAN=@LAN;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_BatDauThi @MAMH nchar(5),@LAN smallint,@DUNG_LAI bit=0 AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @login nvarchar(128)=SUSER_SNAME(),@sv nchar(8),@lop nchar(8),@trinhdo nchar(1),@n smallint,@phut smallint,@ngay datetime,@han datetime2(3),@done bit,@now datetime2(3)=SYSDATETIME(),@main int,@lower int;
 IF ISNULL(IS_MEMBER(N'role_SinhVien'),0)<>1 OR ISNULL(IS_MEMBER(N'role_GiaoVien'),0)=1 THROW 51006,N'Chỉ sinh viên được phép.',1;
 SELECT @sv=MASV,@lop=MALOP FROM dbo.SINHVIEN WHERE MASV=@login AND DAXOA=0;
 IF @sv IS NULL OR @MAMH IS NULL OR @LAN IS NULL THROW 51006,N'Sinh viên hoặc lịch thi không hợp lệ.',1;
 BEGIN TRAN;
 /* Student row serializes all starts for this student, including missing session rows. */
 SELECT @lop=MALOP FROM dbo.SINHVIEN WITH (UPDLOCK,HOLDLOCK) WHERE MASV=@sv AND DAXOA=0;
 SELECT @han=HANCHOT,@done=DANOP FROM dbo.PHIENTHI WITH (UPDLOCK,HOLDLOCK) WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 IF @han IS NULL BEGIN
  IF EXISTS(SELECT 1 FROM dbo.BANGDIEM WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN) THROW 51007,N'Bài thi đã có điểm.',1;
  SELECT @trinhdo=TRINHDO,@n=SOCAUTHI,@phut=THOIGIAN,@ngay=NGAYTHI FROM dbo.GIAOVIEN_DANGKY WITH (HOLDLOCK) WHERE MALOP=@lop AND MAMH=@MAMH AND LAN=@LAN;
  IF @n IS NULL OR @now<@ngay THROW 51009,N'Chưa đến giờ thi hoặc không có lịch.',1;
  DECLARE @availMain int=0;
  SELECT
   @availMain=ISNULL(SUM(CASE WHEN TRINHDO=@trinhdo THEN 1 ELSE 0 END),0),
   @lower=ISNULL(SUM(CASE WHEN (@trinhdo=N'A' AND TRINHDO IN(N'B',N'C')) OR (@trinhdo=N'B' AND TRINHDO=N'C') THEN 1 ELSE 0 END),0)
  FROM dbo.BODE WITH (INDEX=IX_BODE_MaMH_TrinhDo, HOLDLOCK)
  WHERE MAMH=@MAMH;
  IF @availMain>=@n SET @main=@n;
  ELSE BEGIN SET @main=CEILING(@n*0.7); IF @DUNG_LAI=0 AND (@trinhdo=N'C' OR @lower<@n-@main OR @availMain<@main) THROW 51005,N'Không đủ câu hỏi.',1; END
  SET @han=DATEADD(minute,@phut,@now);
  INSERT dbo.PHIENTHI(MASV,MAMH,LAN,MALOP,BATDAU,HANCHOT,SOCAU) VALUES(@sv,@MAMH,@LAN,@lop,@now,@han,@n);
  DECLARE @selected TABLE (CAUHOI int PRIMARY KEY);
  IF @DUNG_LAI=1 BEGIN
   IF @LAN<>2 OR NOT EXISTS(SELECT 1 FROM dbo.PHIENTHI WHERE MASV=@sv AND MAMH=@MAMH AND LAN=1 AND DANOP=1 AND MALOP=@lop) OR
      (SELECT COUNT(*) FROM dbo.CAUTHI WHERE MASV=@sv AND MAMH=@MAMH AND LAN=1)<>@n OR
      (SELECT COUNT(*) FROM dbo.CAUTHI c JOIN dbo.BODE b ON b.CAUHOI=c.CAUHOI WHERE c.MASV=@sv AND c.MAMH=@MAMH AND c.LAN=1 AND b.MAMH=@MAMH AND b.TRINHDO=@trinhdo) NOT IN (@n,CASE WHEN @trinhdo=N'C' THEN @n ELSE CEILING(@n*0.7) END) OR
      EXISTS(SELECT 1 FROM dbo.CAUTHI c JOIN dbo.BODE b ON b.CAUHOI=c.CAUHOI WHERE c.MASV=@sv AND c.MAMH=@MAMH AND c.LAN=1 AND NOT (b.MAMH=@MAMH AND (b.TRINHDO=@trinhdo OR (@trinhdo=N'A' AND b.TRINHDO IN(N'B',N'C')) OR (@trinhdo=N'B' AND b.TRINHDO=N'C'))))
     THROW 51012,N'Đề lần trước không tương thích với số câu hoặc trình độ lần này.',1;
   INSERT @selected SELECT CAUHOI FROM dbo.CAUTHI WHERE MASV=@sv AND MAMH=@MAMH AND LAN=1;
  END ELSE BEGIN
   INSERT @selected SELECT TOP (@main) CAUHOI FROM dbo.BODE WHERE MAMH=@MAMH AND TRINHDO=@trinhdo ORDER BY NEWID();
   DECLARE @need int=@n-@main;
   INSERT @selected SELECT TOP (@need) CAUHOI FROM dbo.BODE WHERE MAMH=@MAMH AND ((@trinhdo=N'A' AND TRINHDO IN(N'B',N'C')) OR (@trinhdo=N'B' AND TRINHDO=N'C')) ORDER BY NEWID();
  END
  INSERT dbo.CAUTHI(MASV,MAMH,LAN,STT,CAUHOI,NOIDUNG,A,B,C,D,DAP_AN)
  SELECT @sv,@MAMH,@LAN,ROW_NUMBER() OVER(ORDER BY NEWID()),b.CAUHOI,b.NOIDUNG,b.A,b.B,b.C,b.D,b.DAP_AN FROM @selected x JOIN dbo.BODE b ON b.CAUHOI=x.CAUHOI;
 END ELSE IF @done=0 AND SYSDATETIME()>=@han BEGIN
  EXEC dbo.sp_ChamDiemNoiBo @sv,@MAMH,@LAN; SET @done=1;
 END
 SET @now=SYSDATETIME();
 IF @done=0 AND @now>=@han BEGIN EXEC dbo.sp_ChamDiemNoiBo @sv,@MAMH,@LAN; SET @done=1; END
 IF @done=1 BEGIN
  SELECT CAST(1 AS bit) AS DANOP,DIEM,CAST(NULL AS datetime2(3)) AS HANCHOT,SYSDATETIME() AS GIO_SERVER FROM dbo.BANGDIEM WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 END ELSE BEGIN
  SELECT CAST(0 AS bit) AS DANOP,CAST(NULL AS float) AS DIEM,@han AS HANCHOT,SYSDATETIME() AS GIO_SERVER;
  SELECT STT,CAUHOI,NOIDUNG,A,B,C,D,DA_CHON FROM dbo.CAUTHI WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN ORDER BY STT;
 END
 COMMIT;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_LuuDapAnThi @MAMH nchar(5),@LAN smallint,@CAUHOI int,@DAPAN nchar(1)=NULL AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @sv nvarchar(128)=SUSER_SNAME(),@han datetime2(3),@done bit;
 IF ISNULL(IS_MEMBER(N'role_SinhVien'),0)<>1 OR ISNULL(IS_MEMBER(N'role_GiaoVien'),0)=1 OR NOT EXISTS(SELECT 1 FROM dbo.SINHVIEN WHERE MASV=@sv AND DAXOA=0) THROW 51006,N'Chỉ sinh viên được phép.',1;
 IF @DAPAN IS NOT NULL AND @DAPAN NOT IN(N'A',N'B',N'C',N'D') THROW 51010,N'Đáp án không hợp lệ.',1;
 BEGIN TRAN;
 SELECT @han=HANCHOT,@done=DANOP FROM dbo.PHIENTHI WITH(UPDLOCK,HOLDLOCK) WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 IF @han IS NULL OR @done=1 THROW 51007,N'Bài thi đã nộp hoặc không tồn tại.',1;
 IF SYSDATETIME()>=@han BEGIN
  EXEC dbo.sp_ChamDiemNoiBo @sv,@MAMH,@LAN;
  SELECT CAST(1 AS bit) AS DANOP,DIEM FROM dbo.BANGDIEM WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 END ELSE BEGIN
  UPDATE dbo.CAUTHI SET DA_CHON=@DAPAN WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN AND CAUHOI=@CAUHOI AND SYSDATETIME()<@han;
  IF @@ROWCOUNT=0 BEGIN
   IF SYSDATETIME()>=@han BEGIN
    EXEC dbo.sp_ChamDiemNoiBo @sv,@MAMH,@LAN;
    SELECT CAST(1 AS bit) AS DANOP,DIEM FROM dbo.BANGDIEM WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
   END ELSE THROW 51011,N'Câu hỏi không thuộc đề.',1;
  END ELSE SELECT CAST(0 AS bit) AS DANOP,CAST(NULL AS float) AS DIEM;
 END
 COMMIT;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_NopBaiThi @MAMH nchar(5),@LAN smallint AS
BEGIN
 SET NOCOUNT ON; SET XACT_ABORT ON;
 DECLARE @sv nvarchar(128)=SUSER_SNAME(),@done bit;
 IF ISNULL(IS_MEMBER(N'role_SinhVien'),0)<>1 OR ISNULL(IS_MEMBER(N'role_GiaoVien'),0)=1 OR NOT EXISTS(SELECT 1 FROM dbo.SINHVIEN WHERE MASV=@sv AND DAXOA=0) THROW 51006,N'Chỉ sinh viên được phép.',1;
 BEGIN TRAN;
 SELECT @done=DANOP FROM dbo.PHIENTHI WITH(UPDLOCK,HOLDLOCK) WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 IF @done IS NULL THROW 51007,N'Bài thi không tồn tại.',1;
 IF @done=0 EXEC dbo.sp_ChamDiemNoiBo @sv,@MAMH,@LAN;
 SELECT DIEM,NGAYTHI FROM dbo.BANGDIEM WHERE MASV=@sv AND MAMH=@MAMH AND LAN=@LAN;
 COMMIT;
END;
GO
/* Phân quyền tối thiểu cho role_SinhVien và role_GiaoVien */
DENY SELECT,INSERT,UPDATE,DELETE ON dbo.BODE TO role_SinhVien;
DENY INSERT,UPDATE,DELETE ON dbo.GIAOVIEN_DANGKY TO role_SinhVien;
DENY SELECT,INSERT,UPDATE,DELETE ON dbo.BANGDIEM TO role_SinhVien;
DENY SELECT,INSERT,UPDATE,DELETE ON dbo.PHIENTHI TO role_SinhVien;
DENY SELECT,INSERT,UPDATE,DELETE ON dbo.CAUTHI TO role_SinhVien;
DENY EXECUTE ON dbo.sp_ChamDiemNoiBo TO role_SinhVien;
DENY EXECUTE ON dbo.sp_ChamDiemNoiBo TO role_GiaoVien;
REVOKE SELECT ON dbo.PHIENTHI FROM role_GiaoVien;
DENY INSERT,UPDATE,DELETE ON dbo.PHIENTHI TO role_GiaoVien;
IF DATABASE_PRINCIPAL_ID(N'user_Cert_QuanLyTaiKhoan') IS NOT NULL
    GRANT SELECT ON dbo.PHIENTHI TO [user_Cert_QuanLyTaiKhoan];
IF CERT_ID(N'cert_QuanLyTaiKhoan_TracNghiem') IS NOT NULL
BEGIN
    IF OBJECT_ID(N'dbo.sp_CapNhatSinhVien', N'P') IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM sys.crypt_properties WHERE major_id = OBJECT_ID(N'dbo.sp_CapNhatSinhVien'))
        ADD SIGNATURE TO dbo.sp_CapNhatSinhVien BY CERTIFICATE [cert_QuanLyTaiKhoan_TracNghiem] WITH PASSWORD = N'Ptit_Cert_TracNghiem#2026!';
    IF OBJECT_ID(N'dbo.sp_XoaSinhVien', N'P') IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM sys.crypt_properties WHERE major_id = OBJECT_ID(N'dbo.sp_XoaSinhVien'))
        ADD SIGNATURE TO dbo.sp_XoaSinhVien BY CERTIFICATE [cert_QuanLyTaiKhoan_TracNghiem] WITH PASSWORD = N'Ptit_Cert_TracNghiem#2026!';
END;
DENY SELECT,INSERT,UPDATE,DELETE ON dbo.CAUTHI TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_LayDanhSachCauHoi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_LuuCauHoi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_XoaCauHoi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_KiemTraSoLuongDeThi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_DangKyThi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_LayDanhSachDangKyThi TO role_GiaoVien;
GRANT EXECUTE ON dbo.sp_LayLichThiCuaSinhVien TO role_SinhVien;
GRANT EXECUTE ON dbo.sp_BatDauThi TO role_SinhVien;
GRANT EXECUTE ON dbo.sp_LuuDapAnThi TO role_SinhVien;
GRANT EXECUTE ON dbo.sp_NopBaiThi TO role_SinhVien;
GO
