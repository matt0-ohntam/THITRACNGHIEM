# Read-only live UI loading; never starts or submits an exam.
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$exe=(Resolve-Path (Join-Path $PSScriptRoot '..\TRAC_NGHIEM\bin\Release\TRAC_NGHIEM.exe')).Path
$assembly=[Reflection.Assembly]::LoadFrom($exe)
$field=[TRAC_NGHIEM.DAL.DatabaseConnection].GetField('_activeUserConnectionString',[Reflection.BindingFlags]'Static,NonPublic')
function Account($login,$password,$role) {
 $builder=New-Object System.Data.SqlClient.SqlConnectionStringBuilder
 $builder['Data Source']='localhost'; $builder['Initial Catalog']='TRAC_NGHIEM'; $builder['User ID']=$login; $builder['Password']=$password; $builder['TrustServerCertificate']=$true
 $field.SetValue($null,$builder.ConnectionString)
 $table=[TRAC_NGHIEM.DAL.DatabaseConnection]::ExecuteQuery('dbo.sp_LayThongTinDangNhapHienTai',[System.Data.CommandType]::StoredProcedure,@())
 if($table.Rows.Count -ne 1) { throw 'Login information missing' }
 $row=$table.Rows[0]; $user=New-Object TRAC_NGHIEM.Models.TaiKhoan
 $user.TenDangNhap=$login; $user.Quyen=$role; $user.HoTen=[string]$row.HOTEN; $user.MaLop=[string]$row.MALOP; $user.TenLop=[string]$row.TENLOP
 [TRAC_NGHIEM.Helpers.SessionManager]::StartSession($user)
}
try {
 Account 'GV001' 'ThiTN!2026-Gv001' 'GIANGVIEN'
 foreach($name in @('TRAC_NGHIEM.Forms.FrmBoDe','TRAC_NGHIEM.Forms.FrmDangKyThi')) {
  $form=[Activator]::CreateInstance($assembly.GetType($name,$true))
  try {
   $form.Size=New-Object Drawing.Size 1100,680; $form.Show(); [Windows.Forms.Application]::DoEvents()
   $flags=[Reflection.BindingFlags]'Instance,NonPublic'
   $subject=$form.GetType().GetField('mon',$flags).GetValue($form)
   $grid=$form.GetType().GetField('grid',$flags).GetValue($form)
   if($subject.Items.Count -lt 5 -or $grid.Rows.Count -lt 1) { throw "Missing live data $name" }
   Write-Output "LIVE UI LOAD PASS $name rows=$($grid.Rows.Count) subjects=$($subject.Items.Count)"
  } finally { $form.Close(); $form.Dispose() }
 }
 Account 'SV001' 'ThiTN!2026-Sv001' 'SINHVIEN'
 $form=New-Object TRAC_NGHIEM.Forms.FrmThi
 try {
  $form.Size=New-Object Drawing.Size 1100,680; $form.Show(); [Windows.Forms.Application]::DoEvents()
  $schedule=$form.GetType().GetField('schedule',[Reflection.BindingFlags]'Instance,NonPublic').GetValue($form)
  if($schedule.Rows.Count -lt 1) { throw 'Student schedule missing' }
  Write-Output "LIVE UI LOAD PASS FrmThi schedules=$($schedule.Rows.Count)"
 } finally { $form.Close(); $form.Dispose() }
} finally { [TRAC_NGHIEM.Helpers.SessionManager]::ClearSession() }
