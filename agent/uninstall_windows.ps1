# Gỡ cài đặt hợp pháp: yêu cầu mật khẩu phụ huynh (xác thực với máy chủ) rồi hoàn tác DNS/firewall/dịch vụ.
# Chạy bằng PowerShell "Run as Administrator".
$data = Join-Path $env:ProgramData "OpenGuardKids"; $exe = Join-Path $data "ogk-agent.exe"
if (-not (Test-Path $exe)) { throw "Không tìm thấy $exe" }
& $exe uninstall
if ($LASTEXITCODE -eq 0) {
  Stop-Service OpenGuardKids -ErrorAction SilentlyContinue
  & $exe service remove
  Remove-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "OpenGuardKidsTray" -ErrorAction SilentlyContinue
  Get-Process -Name "ogk-agent" -ErrorAction SilentlyContinue | Stop-Process -Force
  Write-Host "Đã gỡ. Dữ liệu còn lại ở $data (có thể xóa)."
}
