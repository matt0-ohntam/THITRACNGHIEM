# Local classroom accounts only. Explicit operator approval required for server-trigger toggle.
param([switch]$ApproveTriggerToggle)
$ErrorActionPreference='Stop'
if(-not $ApproveTriggerToggle) { throw 'Requires -ApproveTriggerToggle after operator approval.' }
$conn=New-Object System.Data.SqlClient.SqlConnection 'Server=localhost;Database=TRAC_NGHIEM;Integrated Security=true'
$conn.Open()
function Exec([string]$sql) { $cmd=$conn.CreateCommand(); $cmd.CommandText=$sql; $cmd.CommandTimeout=60; try { [void]$cmd.ExecuteNonQuery() } finally { $cmd.Dispose() } }
$disabled=$false
try {
 $cmd=$conn.CreateCommand(); $cmd.CommandText="SELECT is_disabled FROM sys.server_triggers WHERE name=N'trg_login_audit_add'"; $state=$cmd.ExecuteScalar(); $cmd.Dispose()
 if($null -ne $state -and -not [bool]$state) { Exec 'DISABLE TRIGGER [trg_login_audit_add] ON ALL SERVER'; $disabled=$true }
 Exec @"
IF SUSER_ID(N'GV001') IS NULL
 EXEC dbo.sp_TaoTaiKhoanGiaoVien @MaGV=N'GV001',@TenDangNhap=N'GV001',@MatKhauPlain=N'ThiTN!2026-Gv001';
IF SUSER_ID(N'SV001') IS NULL
 EXEC dbo.sp_CapTaiKhoanSinhVien @MaSV=N'SV001',@MatKhauPlain=N'ThiTN!2026-Sv001';
"@
 Write-Output 'Demo accounts provisioned; existing passwords unchanged.'
} finally {
 try { if($disabled) { Exec 'ENABLE TRIGGER [trg_login_audit_add] ON ALL SERVER'; Write-Output 'Server trigger re-enabled.' } } finally { $conn.Dispose() }
}
