"""Isolated SQL Server integration test. Creates/drops only a random N2TEST_* database.
Uses existing server logins sv and GV01 via EXECUTE AS LOGIN; never changes server principals.
Requires local Windows sysadmin plus sqlcmd. No live application database access.
"""
import pathlib, subprocess, uuid, sys, re

ROOT = pathlib.Path(__file__).resolve().parent.parent
DB = 'N2TEST_' + uuid.uuid4().hex[:16].upper()
assert re.fullmatch(r'N2TEST_[A-F0-9]{16}', DB)

def sql(query, database='master'):
    result = subprocess.run(['sqlcmd', '-S', 'localhost', '-E', '-b', '-r', '1', '-d', database, '-Q', query], capture_output=True, text=True, encoding='utf-8', errors='replace')
    if result.returncode:
        raise RuntimeError(result.stdout + result.stderr)
    return result.stdout

def run_script(text, database):
    import tempfile
    with tempfile.NamedTemporaryFile(mode='w', encoding='utf-8', suffix='.sql', delete=False) as f:
        f.write('SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON;\nGO\n' + text)
        path = f.name
    try:
        result = subprocess.run(['sqlcmd', '-S', 'localhost', '-E', '-b', '-r', '1', '-d', database, '-f', '65001', '-i', path], capture_output=True, text=True, encoding='utf-8', errors='replace')
        if result.returncode: raise RuntimeError(result.stdout + result.stderr)
        return result.stdout + result.stderr
    finally:
        pathlib.Path(path).unlink()

minimal_setup_unused = r'''
CREATE ROLE role_GiaoVien; CREATE ROLE role_SinhVien;
CREATE USER [sv] FOR LOGIN [sv]; CREATE USER [GV01] FOR LOGIN [GV01];
ALTER ROLE role_SinhVien ADD MEMBER [sv]; ALTER ROLE role_GiaoVien ADD MEMBER [GV01];
CREATE TABLE dbo.LOP(MALOP nchar(8) PRIMARY KEY,TENLOP nvarchar(40));
CREATE TABLE dbo.MONHOC(MAMH nchar(5) PRIMARY KEY,TENMH nvarchar(40),DAXOA bit NOT NULL);
CREATE TABLE dbo.SINHVIEN(MASV nchar(8) PRIMARY KEY,HO nvarchar(40),TEN nvarchar(10),MALOP nchar(8),DAXOA bit NOT NULL);
CREATE TABLE dbo.GIAOVIEN(MAGV nchar(8) PRIMARY KEY,HO nvarchar(40),TEN nvarchar(10));
CREATE TABLE dbo.BODE(CAUHOI int IDENTITY PRIMARY KEY,MAMH nchar(5) NOT NULL,TRINHDO nchar(1) NOT NULL,NOIDUNG nvarchar(500) NOT NULL,A nvarchar(200) NOT NULL,B nvarchar(200) NOT NULL,C nvarchar(200) NOT NULL,D nvarchar(200) NOT NULL,DAP_AN nchar(1) NOT NULL,MAGV nchar(8) NOT NULL);
CREATE TABLE dbo.GIAOVIEN_DANGKY(MAGV nchar(8) NOT NULL,MALOP nchar(8) NOT NULL,MAMH nchar(5) NOT NULL,TRINHDO nchar(1) NOT NULL,NGAYTHI datetime NOT NULL,LAN smallint NOT NULL,SOCAUTHI smallint NOT NULL,THOIGIAN smallint NOT NULL,PRIMARY KEY(MALOP,MAMH,LAN));
CREATE TABLE dbo.BANGDIEM(MASV nchar(8) NOT NULL,MAMH nchar(5) NOT NULL,LAN smallint NOT NULL,NGAYTHI datetime NOT NULL,DIEM float NOT NULL,BAITHI nvarchar(max),PRIMARY KEY(MASV,MAMH,LAN));
INSERT dbo.LOP VALUES(N'L1',N'Lop 1');
INSERT dbo.MONHOC VALUES(N'M1',N'Mon 1',0),(N'M2',N'Mon 2',0),(N'M3',N'Mon 3',0);
INSERT dbo.GIAOVIEN VALUES(N'GV01',N'Teacher',N'One');
INSERT dbo.SINHVIEN VALUES(N'sv',N'Student',N'One',N'L1',0);
DECLARE @i int=0; WHILE @i<60 BEGIN
 INSERT dbo.BODE(MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV)
 VALUES(CASE WHEN @i<20 THEN N'M1' WHEN @i<40 THEN N'M2' ELSE N'M3' END,
 CASE WHEN @i%20<7 THEN N'A' ELSE N'C' END,N'Question',N'a',N'b',N'c',N'd',N'A',N'GV01'); SET @i+=1; END;
INSERT dbo.GIAOVIEN_DANGKY VALUES(N'GV01',N'L1',N'M1',N'A',DATEADD(day,-1,GETDATE()),1,10,5),(N'GV01',N'L1',N'M2',N'A',DATEADD(day,-1,GETDATE()),1,10,5),(N'GV01',N'L1',N'M3',N'A',DATEADD(day,-1,GETDATE()),1,10,5);
'''
# Extract only database-local schema, views, triggers and procedures; no setup seed or server administration.
source01 = (ROOT / 'sql' / '01_Setup_TRAC_NGHIEM.sql').read_text(encoding='utf-8-sig')
local_schema = source01[source01.index('CREATE TABLE dbo.LOP'):source01.index('/*==============================================================================\n  PHẦN 8:')]
assert not re.search(r'^\s*(?:USE|CREATE\s+DATABASE|DROP\s+DATABASE|CREATE\s+LOGIN|ALTER\s+LOGIN)\b', local_schema, re.I | re.M)
setup_users = "CREATE USER [sv] FOR LOGIN [sv]; CREATE USER [GV01] FOR LOGIN [GV01]; ALTER ROLE role_SinhVien ADD MEMBER [sv]; ALTER ROLE role_GiaoVien ADD MEMBER [GV01];"
seed = r'''
INSERT dbo.LOP VALUES(N'L1',N'Lop 1');
INSERT dbo.MONHOC VALUES(N'M1',N'Mon 1',0),(N'M2',N'Mon 2',0),(N'M3',N'Mon 3',0);
INSERT dbo.GIAOVIEN(MAGV,HO,TEN) VALUES(N'GV01',N'Teacher',N'One');
INSERT dbo.SINHVIEN(MASV,HO,TEN,MALOP,DAXOA) VALUES(N'SV',N'Student',N'One',N'L1',0);
DECLARE @i int=0; WHILE @i<60 BEGIN
 INSERT dbo.BODE(MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV)
 VALUES(CASE WHEN @i<20 THEN N'M1' WHEN @i<40 THEN N'M2' ELSE N'M3' END, CASE WHEN @i%20<7 THEN N'A' ELSE N'C' END,N'Question',N'a',N'b',N'c',N'd',N'A',N'GV01'); SET @i+=1; END;
INSERT dbo.GIAOVIEN_DANGKY VALUES(N'GV01',N'L1',N'M1',N'A',DATEADD(day,-1,GETDATE()),1,10,5),(N'GV01',N'L1',N'M2',N'A',DATEADD(day,-1,GETDATE()),1,10,5),(N'GV01',N'L1',N'M3',N'A',DATEADD(day,-1,GETDATE()),1,10,5),(N'GV01',N'L1',N'M1',N'A',DATEADD(day,-1,GETDATE()),2,10,5),(N'GV01',N'L1',N'M2',N'A',DATEADD(day,-1,GETDATE()),2,11,5);
'''
# The preserved migration is compiled as-is in the isolated database, without its USE statement.
legacy = (ROOT / 'sql' / '04_NghiepVu_Nguoi2.sql').read_text(encoding='utf-8-sig')
legacy = re.sub(r'^USE\s+\[TRAC_NGHIEM\]\s*;\s*$', '', legacy, flags=re.I | re.M)
assert not re.search(r'\bUSE\s+\[', legacy, re.I)
migration = (ROOT / 'sql' / '07_Nguoi2_HoanThien.sql').read_text(encoding='utf-8-sig')
assert not re.search(r'^\s*USE\s+', migration, re.I | re.M)
test = r'''
SET NOCOUNT ON;
EXECUTE AS LOGIN = 'sv';
BEGIN TRY SELECT TOP 1 DAP_AN FROM dbo.BODE; THROW 52000,'bank readable',1; END TRY BEGIN CATCH IF ERROR_NUMBER()=52000 THROW; END CATCH;
BEGIN TRY EXEC dbo.sp_LayDanhSachBoDe; THROW 52001,'legacy accessible',1; END TRY BEGIN CATCH IF ERROR_NUMBER()=52001 THROW; END CATCH;
BEGIN TRY EXEC dbo.N2_ChamNoiBo N'sv',N'M1',1; THROW 52002,'internal accessible',1; END TRY BEGIN CATCH IF ERROR_NUMBER()=52002 THROW; END CATCH;
BEGIN TRY EXEC dbo.N2_DanhSachCauHoi; THROW 52003,'teacher API accessible',1; END TRY BEGIN CATCH IF ERROR_NUMBER()=52003 THROW; END CATCH;
EXEC dbo.N2_BatDau N'M1',1;
EXEC dbo.N2_BatDau N'M1',1;
REVERT;
IF (SELECT COUNT(*) FROM dbo.N2_PhienThi WHERE MASV=N'sv' AND MAMH=N'M1')<>1 THROW 52004,'resume session',1;
IF (SELECT COUNT(*) FROM dbo.N2_CauThi WHERE MASV=N'sv' AND MAMH=N'M1')<>10 THROW 52005,'paper size',1;
IF (SELECT COUNT(*) FROM dbo.N2_CauThi c JOIN dbo.BODE b ON b.CAUHOI=c.CAUHOI WHERE c.MAMH=N'M1' AND b.TRINHDO=N'A')<>7 THROW 52006,'ratio',1;
DECLARE @id int=(SELECT MIN(CAUHOI) FROM dbo.N2_CauThi WHERE MAMH=N'M1');
EXECUTE AS LOGIN = 'sv';
EXEC dbo.N2_LuuDapAn N'M1',1,@id,N'A';
EXEC dbo.N2_NopBai N'M1',1;
EXEC dbo.N2_NopBai N'M1',1;
REVERT;
IF (SELECT DIEM FROM dbo.BANGDIEM WHERE MAMH=N'M1')<>1 THROW 52007,'partial score',1;
IF (SELECT LEN(BAITHI)-LEN(REPLACE(BAITHI,';','')) FROM dbo.BANGDIEM WHERE MAMH=N'M1')<>9 THROW 52008,'report format',1;
IF (SELECT COUNT(*) FROM dbo.BANGDIEM WHERE MAMH=N'M1')<>1 THROW 52009,'duplicate submit',1;
EXECUTE AS LOGIN = 'sv'; EXEC dbo.N2_BatDau N'M2',1; EXEC dbo.N2_NopBai N'M2',1; REVERT;
IF (SELECT DIEM FROM dbo.BANGDIEM WHERE MAMH=N'M2')<>0 THROW 52010,'blank score',1;
EXECUTE AS LOGIN = 'sv'; EXEC dbo.N2_BatDau N'M3',1; REVERT;
UPDATE dbo.N2_PhienThi SET HANCHOT=DATEADD(second,-1,SYSDATETIME()) WHERE MAMH=N'M3';
EXECUTE AS LOGIN = 'sv'; EXEC dbo.N2_BatDau N'M3',1; REVERT;
IF (SELECT DIEM FROM dbo.BANGDIEM WHERE MAMH=N'M3')<>0 THROW 52011,'deadline',1;
EXECUTE AS LOGIN = 'sv'; EXEC dbo.N2_BatDau N'M1',2,1; REVERT;
IF EXISTS(SELECT CAUHOI FROM dbo.N2_CauThi WHERE MASV=N'sv' AND MAMH=N'M1' AND LAN=1 EXCEPT SELECT CAUHOI FROM dbo.N2_CauThi WHERE MASV=N'sv' AND MAMH=N'M1' AND LAN=2) THROW 52013,'reuse mismatch',1;
IF (SELECT DIEM FROM dbo.BANGDIEM WHERE MAMH=N'M1' AND LAN=1)<>1 THROW 52014,'previous grade changed',1;
BEGIN TRY EXECUTE AS LOGIN='sv'; EXEC dbo.N2_BatDau N'M2',2,1; REVERT; THROW 52015,'incompatible reuse accepted',1; END TRY BEGIN CATCH IF XACT_STATE()<>0 ROLLBACK; IF ERROR_NUMBER()=52015 THROW; REVERT; END CATCH;
IF EXISTS(SELECT 1 FROM dbo.N2_PhienThi WHERE MAMH=N'M2' AND LAN=2) THROW 52016,'failed reuse persisted',1;
CREATE TABLE #reportN2(STT bigint,CAUHOI int,TRINHDO nvarchar(1),NOIDUNG nvarchar(500),A nvarchar(200),B nvarchar(200),C nvarchar(200),D nvarchar(200),NOIDUNG_VA_LUA_CHON nvarchar(max),DA_CHON nvarchar(10),DAP_AN nvarchar(1),KET_QUA nvarchar(10));
EXECUTE AS LOGIN='sv'; INSERT #reportN2 EXEC dbo.sp_XemKetQuaBaiThi N'sv',N'M2',1; REVERT;
IF (SELECT COUNT(*) FROM #reportN2 WHERE DA_CHON=N'X')<>10 THROW 52017,'blank report',1;
EXECUTE AS LOGIN='GV01'; EXEC dbo.sp_BaoCaoBangDiemMonHoc N'L1',N'M2',1; REVERT;
PRINT 'N2 RUNTIME PASS';
'''
created = False
try:
    sql('CREATE DATABASE [' + DB + ']'); created = True
    run_script(local_schema, DB)
    sql(setup_users, DB)
    grants = source01[source01.index('GRANT SELECT ON dbo.LOP TO [role_GiaoVien]'):source01.index('GRANT BACKUP DATABASE TO [role_GiaoVien]')]
    sql(grants, DB)
    sql('GRANT EXECUTE ON dbo.sp_XemKetQuaBaiThi TO role_SinhVien; GRANT EXECUTE ON dbo.sp_LayKetQuaThiCaNhan TO role_SinhVien; GRANT EXECUTE ON dbo.sp_BaoCaoBangDiemMonHoc TO role_GiaoVien;', DB)
    sql(seed, DB)
    for script in (legacy, migration):
        run_script(script, DB)
    output = run_script(test, DB)
    if 'N2 RUNTIME PASS' not in output: raise RuntimeError('Missing completion marker: ' + output)
    print('N2 RUNTIME PASS')
    protected = sql("BEGIN TRY UPDATE dbo.BODE SET A=N'changed' WHERE CAUHOI=(SELECT MIN(CAUHOI) FROM dbo.N2_CauThi); END TRY BEGIN CATCH SELECT ERROR_NUMBER() AS ERR; END CATCH", DB)
    if '51000' not in protected: raise RuntimeError('History protection failed: ' + protected)
    print('HISTORY PROTECTION PASS')
finally:
    if created:
        # Only the generated, validated name can be used here.
        sql('ALTER DATABASE [' + DB + '] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [' + DB + ']')
        print('Removed isolated database ' + DB)
