"""Restore only missing subjects/questions/schedule from teammate's seed; never grades/logins."""
from pathlib import Path
import re
import subprocess
import tempfile

root = Path(__file__).resolve().parents[1]
source = (root / 'sql/01_Setup_TRAC_NGHIEM.sql').read_text(encoding='utf-8-sig')

def values(table, columns):
    match = re.search(r'INSERT INTO dbo\.' + table + r' \(' + re.escape(columns) + r'\) VALUES\s*(.*?);', source, re.S)
    if not match:
        raise RuntimeError('Missing seed: ' + table)
    return match.group(1)

subjects = values('MONHOC', 'MAMH, TENMH, DAXOA')
questions = values('BODE', 'MAMH, TRINHDO, NOIDUNG, A, B, C, D, DAP_AN, MAGV')
schedule = values('GIAOVIEN_DANGKY', 'MAGV, MALOP, MAMH, TRINHDO, NGAYTHI, LAN, SOCAUTHI, THOIGIAN')
sql = f"""
SET NOCOUNT ON; SET XACT_ABORT ON;
IF DB_NAME()<>N'TRAC_NGHIEM' THROW 52000,'Wrong database',1;
DECLARE @backup nvarchar(4000)=CONVERT(nvarchar(4000),SERVERPROPERTY('InstanceDefaultBackupPath'))+N'\\TRAC_NGHIEM_BEFORE_SAMPLE_'+REPLACE(CONVERT(nvarchar(36),NEWID()),'-','')+N'.bak';
BACKUP DATABASE [TRAC_NGHIEM] TO DISK=@backup WITH COPY_ONLY,CHECKSUM;
RESTORE VERIFYONLY FROM DISK=@backup WITH CHECKSUM;
SELECT @backup AS VERIFIED_BACKUP;
BEGIN TRANSACTION;
BEGIN TRY
INSERT dbo.MONHOC(MAMH,TENMH,DAXOA)
SELECT s.* FROM (VALUES {subjects}) s(MAMH,TENMH,DAXOA)
WHERE NOT EXISTS(SELECT 1 FROM dbo.MONHOC m WITH(UPDLOCK,HOLDLOCK) WHERE m.MAMH=s.MAMH);
INSERT dbo.BODE(MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV)
SELECT s.* FROM (VALUES {questions}) s(MAMH,TRINHDO,NOIDUNG,A,B,C,D,DAP_AN,MAGV)
WHERE NOT EXISTS(SELECT 1 FROM dbo.BODE b WITH(UPDLOCK,HOLDLOCK) WHERE b.MAMH=s.MAMH AND b.NOIDUNG=s.NOIDUNG);
INSERT dbo.GIAOVIEN_DANGKY(MAGV,MALOP,MAMH,TRINHDO,NGAYTHI,LAN,SOCAUTHI,THOIGIAN)
SELECT s.* FROM (VALUES {schedule}) s(MAGV,MALOP,MAMH,TRINHDO,NGAYTHI,LAN,SOCAUTHI,THOIGIAN)
WHERE NOT EXISTS(SELECT 1 FROM dbo.GIAOVIEN_DANGKY d WITH(UPDLOCK,HOLDLOCK) WHERE d.MALOP=s.MALOP AND d.MAMH=s.MAMH AND d.LAN=s.LAN);
COMMIT;
END TRY BEGIN CATCH
IF @@TRANCOUNT>0 ROLLBACK;
THROW;
END CATCH;
SELECT (SELECT COUNT(*) FROM dbo.MONHOC) AS MONHOC,(SELECT COUNT(*) FROM dbo.BODE) AS BODE,(SELECT COUNT(*) FROM dbo.GIAOVIEN_DANGKY) AS LICHTHI,(SELECT COUNT(*) FROM dbo.BANGDIEM) AS BANGDIEM;
"""
# One atomic seed transaction; repeated runs only insert missing natural keys.
with tempfile.TemporaryDirectory(prefix='n2_seed_') as tmp:
    path = Path(tmp) / 'seed.sql'
    path.write_text(sql, encoding='utf-8-sig')
    subprocess.run(['sqlcmd', '-S', 'localhost', '-E', '-d', 'TRAC_NGHIEM', '-b', '-f', '65001', '-i', str(path)], check=True)
