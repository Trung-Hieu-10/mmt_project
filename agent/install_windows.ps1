# OpenGuard Kids – cài đặt agent từ file .exe (chạy bằng PowerShell "Run as Administrator").
# Điều kiện: Windows 10/11 x64, tài khoản của trẻ KHÔNG thuộc nhóm Administrators, file ogk-agent.exe nằm cùng thư mục script này.
param(
    [Parameter(Mandatory)][string]$Server,
    [Parameter(Mandatory)][string]$Pin,
    [Parameter(Mandatory)][string]$Code
)
$ErrorActionPreference = "Stop"

function Invoke-OGK {
    param([string]$Name, [string[]]$Arguments)
    & $Name @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Lệnh $Name thất bại (exit code $LASTEXITCODE). Dừng cài đặt để tránh cấu hình dở dang." }
}

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole("Administrators")) {
    throw "Cần quyền Administrator"
}

$srcExe = Join-Path $PSScriptRoot "ogk-agent.exe"
if (-not (Test-Path $srcExe)) {
    throw "Không tìm thấy file ogk-agent.exe tại $PSScriptRoot"
}

$data = Join-Path $env:ProgramData "OpenGuardKids"
New-Item -ItemType Directory -Force $data | Out-Null

# ACL: chỉ SYSTEM + Administrators được ghi; Users chỉ đọc và chạy (Tray cần đọc local_token)
Invoke-OGK "icacls.exe" @($data, "/inheritance:r", "/grant:r", "SYSTEM:(OI)(CI)F", "Administrators:(OI)(CI)F", "Users:(OI)(CI)RX") | Out-Null

# Copy file exe vào thư mục hệ thống được bảo vệ
$exe = Join-Path $data "ogk-agent.exe"
if ([System.IO.Path]::GetFullPath($srcExe) -ne [System.IO.Path]::GetFullPath($exe)) {
    Copy-Item -Force $srcExe $exe
}

# Ghép đôi thiết bị với máy chủ
Invoke-OGK $exe @("enroll", "--server", $Server, "--pin", $Pin, "--code", $Code)

# Cài đặt Windows Service và cấu hình tự khởi động lại khi bị tắt
Invoke-OGK $exe @("service", "install")
Invoke-OGK "sc.exe" @("failure", "OpenGuardKids", "reset=", "86400", "actions=", "restart/5000/restart/5000/restart/30000") | Out-Null
Invoke-OGK "sc.exe" @("config", "OpenGuardKids", "start=", "auto") | Out-Null

# Tray tự chạy khi trẻ đăng nhập (hiển thị rõ ràng – KHÔNG ẩn)
Set-ItemProperty -Path "HKLM:\Software\Microsoft\Windows\CurrentVersion\Run" -Name "OpenGuardKidsTray" -Value "`"$exe`" tray"

# Cấu hình chính sách DoH trình duyệt, trỏ DNS về 127.0.0.1 và bật Firewall chặn cổng 53 ra ngoài
Invoke-OGK $exe @("net-setup")

# Khởi động dịch vụ và mở Tray ngay cho phiên đăng nhập hiện tại
Start-Service OpenGuardKids
if ((Get-Service OpenGuardKids).Status -ne "Running") { throw "Dịch vụ OpenGuardKids chưa khởi động được." }
Start-Process -FilePath $exe -ArgumentList "tray"

Write-Host "Đã cài đặt. Hãy báo cho con biết: biểu tượng OGK ở khay hệ thống cho em xem chương trình ghi nhận gì."
