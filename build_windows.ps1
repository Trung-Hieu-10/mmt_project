# Build OpenGuard Kids Windows installer from the OpenGuardKids project root.
$ErrorActionPreference = 'Stop'

if (-not (Get-Command py -ErrorAction SilentlyContinue)) {
    throw 'Chua tim thay Python Launcher (py). Cai Python 3.11 x64 truoc.'
}
$pythonVersion = & py -3.11 -c 'import sys; print(sys.version_info[:2] >= (3,11))'
if ($pythonVersion.Trim() -ne 'True') { throw 'Can Python 3.11 tro len.' }

if (-not (Test-Path '.venv')) { & py -3.11 -m venv .venv }
& .\.venv\Scripts\python.exe -m pip install --upgrade pip
& .\.venv\Scripts\python.exe -m pip install -r server/requirements.txt
& .\.venv\Scripts\python.exe -m pip install -r agent/requirements.txt pyinstaller
& .\.venv\Scripts\python.exe -m unittest discover -s tests -v

$issc = 'C:\Program Files (x86)\Inno Setup 6\ISCC.exe'
if (-not (Test-Path $issc)) { throw 'Khong tim thay Inno Setup 6. Hay cai Inno Setup 6 truoc.' }

& .\.venv\Scripts\pyinstaller.exe --noconfirm --clean --onefile --name ogk-agent `
  --paths common `
  --paths agent `
  --add-data 'common/ogk_common/data/classification.csv;ogk_common/data' `
  --hidden-import win32timezone `
  --hidden-import servicemanager `
  --hidden-import win32serviceutil `
  --hidden-import win32service `
  --hidden-import win32event `
  --hidden-import win32ts `
  --hidden-import win32profile `
  --hidden-import win32security `
  --hidden-import pystray._win32 `
  agent/entrypoint.py
if ($LASTEXITCODE -ne 0) { throw 'PyInstaller build failed.' }

& $issc agent\setup_child.iss
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup build failed.' }
Write-Host 'Build completed: dist\Setup_OpenGuardKids.exe'
