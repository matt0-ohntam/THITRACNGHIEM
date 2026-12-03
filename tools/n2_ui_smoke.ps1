$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$exe=(Resolve-Path (Join-Path $PSScriptRoot '..\TRAC_NGHIEM\bin\Debug\TRAC_NGHIEM.exe')).Path
$assembly=[Reflection.Assembly]::LoadFrom($exe)
$account=New-Object TRAC_NGHIEM.Models.TaiKhoan
$account.TenDangNhap='mock'; $account.Quyen='SINHVIEN'; $account.HoTen='Mock'; $account.MaLop='L1'; $account.TenLop='Test'
[TRAC_NGHIEM.Helpers.SessionManager]::StartSession($account)
foreach($name in @('TRAC_NGHIEM.Forms.FrmBoDe','TRAC_NGHIEM.Forms.FrmDangKyThi','TRAC_NGHIEM.Forms.FrmThi')) {
 if ($name -eq 'TRAC_NGHIEM.Forms.FrmThi') { $account.Quyen='SINHVIEN' } else { $account.Quyen='GIANGVIEN' }
 $type=$assembly.GetType($name,$true)
 $form=[Activator]::CreateInstance($type)
 foreach($size in @((New-Object Drawing.Size 800,600),(New-Object Drawing.Size 1100,680))) { $form.Size=$size; $form.CreateControl(); $form.PerformLayout() }
 if ($name -eq 'TRAC_NGHIEM.Forms.FrmThi') {
  $flags=[Reflection.BindingFlags]'Instance,NonPublic'
  $options=$type.GetField('options',$flags).GetValue($form)
  foreach($option in $options) { if($option.Enabled) { throw 'Answers enabled before exam start' } }
 }
 $form.Dispose(); if(-not $form.IsDisposed) { throw 'Form not disposed' }; Write-Output "UI CONSTRUCT/LAYOUT PASS $name"
}
