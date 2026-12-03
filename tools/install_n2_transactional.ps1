param([Parameter(Mandatory=$true)][string]$VerifiedBackup)
$ErrorActionPreference = 'Stop'
if ($VerifiedBackup -notmatch '^C:\\Program Files\\Microsoft SQL Server\\MSSQL16\.MSSQLSERVER\\MSSQL\\Backup\\TRAC_NGHIEM_N2_[0-9_]+\.bak$') { throw 'Unexpected backup path' }
$scriptPath = Join-Path $PSScriptRoot '..\sql\07_Nguoi2_HoanThien.sql'
$script = [IO.File]::ReadAllText((Resolve-Path $scriptPath), [Text.Encoding]::UTF8)
if ($script -match '(?im)^\s*USE\s+') { throw 'Unexpected USE' }
$conn = New-Object System.Data.SqlClient.SqlConnection 'Server=localhost;Database=TRAC_NGHIEM;Integrated Security=true;Application Name=N2_Transactional_Install;'
$conn.Open()
function Execute([string]$q, $tx) { $cmd=$conn.CreateCommand(); $cmd.CommandTimeout=120; $cmd.Transaction=$tx; $cmd.CommandText=$q; $cmd.ExecuteNonQuery() | Out-Null; $cmd.Dispose() }
function Snapshot($tx) {
  $names=@('LOP','MONHOC','SINHVIEN','GIAOVIEN','BODE','GIAOVIEN_DANGKY','BANGDIEM'); $rows=@()
  foreach($n in $names) { $cmd=$conn.CreateCommand(); $cmd.Transaction=$tx; $cmd.CommandText="SELECT COUNT_BIG(*), CHECKSUM_AGG(BINARY_CHECKSUM(*)) FROM dbo.[$n] WITH (HOLDLOCK, TABLOCK)"; $r=$cmd.ExecuteReader(); [void]$r.Read(); $rows += "$n count=$($r.GetValue(0)) checksum=$($r.GetValue(1))"; $r.Close(); $cmd.Dispose() }
  return $rows
}
try {
  $p=$conn.CreateCommand(); $p.CommandText='RESTORE VERIFYONLY FROM DISK=@path WITH CHECKSUM'; [void]$p.Parameters.Add('@path',[System.Data.SqlDbType]::NVarChar,4000); $p.Parameters['@path'].Value=$VerifiedBackup; $p.CommandTimeout=120; [void]$p.ExecuteNonQuery(); $p.Dispose()
  $tx=$conn.BeginTransaction([System.Data.IsolationLevel]::Serializable)
  try {
    Execute "SET XACT_ABORT ON; SET ANSI_NULLS ON; SET QUOTED_IDENTIFIER ON; IF DB_NAME() <> N'TRAC_NGHIEM' THROW 51000,'wrong DB',1; IF EXISTS(SELECT 1 FROM sys.objects WHERE name LIKE 'N2[_]%') THROW 51000,'N2 objects already exist',1; IF EXISTS(SELECT 1 FROM (VALUES('sp_LayDeThi'),('sp_NopBaiVaChamDiem'),('sp_ThemCauHoi'),('sp_SuaCauHoi'),('sp_XoaCauHoi'),('sp_LayDanhSachBoDe'),('sp_DangKyThi'),('sp_LayThongTinThi'),('sp_KiemTraChiTietSoLuongDeThi')) x(n) WHERE OBJECT_ID('dbo.'+n,'P') IS NULL) THROW 51000,'missing legacy procedure',1; IF DATABASE_PRINCIPAL_ID('role_GiaoVien') IS NULL OR DATABASE_PRINCIPAL_ID('role_SinhVien') IS NULL THROW 51000,'missing role',1;" $tx
    $before=Snapshot $tx; Write-Output 'BEFORE'; $before | Write-Output
    foreach($batch in [regex]::Split($script,'(?im)^\s*GO\s*(?:--[^\r\n]*)?$')) { if(-not [string]::IsNullOrWhiteSpace($batch)) { Execute $batch $tx } }
    $after=Snapshot $tx; Write-Output 'AFTER'; $after | Write-Output
    if (($before -join "`n") -cne ($after -join "`n")) { throw 'Data checksum changed; rolling back' }
    $tx.Commit(); Write-Output 'INSTALL COMMITTED'
  } catch { if ($tx.Connection) { $tx.Rollback() }; throw }
} finally { $conn.Dispose() }
