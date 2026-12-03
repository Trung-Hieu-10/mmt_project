[Setup]
AppName=OpenGuard Kids
AppVersion=1.0
DefaultDirName={commonappdata}\OpenGuardKids
DisableDirPage=yes
DisableProgramGroupPage=yes
PrivilegesRequired=admin
Uninstallable=no
OutputDir=..\dist
OutputBaseFilename=Setup_OpenGuardKids
Compression=lzma2
SolidCompression=yes

[Files]
Source: "..\dist\ogk-agent.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "install_windows.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "uninstall_windows.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Registry]
Root: HKLM; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "OpenGuardKidsTray"; ValueData: """{app}\ogk-agent.exe"" tray"; Flags: uninsdeletevalue

[Code]
var
  InputPage: TInputQueryWizardPage;

procedure InitializeWizard;
begin
  InputPage := CreateInputQueryPage(wpWelcome,
    'Kết nối máy chủ OpenGuard Kids',
    'Nhập thông tin ghép đôi từ trang quản lý của phụ huynh',
    'Vui lòng điền đầy đủ thông tin dưới đây để kích hoạt đồng hành trên máy của trẻ:');
  InputPage.Add('Địa chỉ Server (VD: https://192.168.1.10:8443):', False);
  InputPage.Add('Mã PIN chứng chỉ SHA-256:', False);
  InputPage.Add('Mã ghép 8 ký tự:', False);
end;

function NextButtonClick(CurPageID: Integer): Boolean;
var
  I: Integer;
  ServerValue, PinValue, CodeValue: String;
begin
  Result := True;
  if CurPageID = InputPage.ID then
  begin
    ServerValue := Trim(InputPage.Values[0]);
    PinValue := Trim(InputPage.Values[1]);
    CodeValue := Uppercase(Trim(InputPage.Values[2]));
    if (Pos('https://', Lowercase(ServerValue)) <> 1) or
       (Pos('"', ServerValue) > 0) or (Pos(' ', ServerValue) > 0) then
    begin
      MsgBox('Server URL phải bắt đầu bằng https:// và không chứa dấu cách/ngoặc kép.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    if Length(PinValue) <> 64 then
    begin
      MsgBox('Mã PIN phải gồm đúng 64 ký tự hex SHA-256.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    for I := 1 to Length(PinValue) do
      if not ((PinValue[I] >= '0') and (PinValue[I] <= '9')) and
         not ((Lowercase(PinValue[I]) >= 'a') and (Lowercase(PinValue[I]) <= 'f')) then
      begin
        MsgBox('Mã PIN chỉ được chứa ký tự 0-9 và a-f.', mbError, MB_OK);
        Result := False;
        Exit;
      end;
    if Length(CodeValue) <> 8 then
    begin
      MsgBox('Mã ghép phải gồm đúng 8 ký tự.', mbError, MB_OK);
      Result := False;
      Exit;
    end;
    for I := 1 to Length(CodeValue) do
      if Pos(CodeValue[I], 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789') = 0 then
      begin
        MsgBox('Mã ghép chứa ký tự không hợp lệ. Hãy tạo mã mới trong Dashboard.', mbError, MB_OK);
        Result := False;
        Exit;
      end;
  end;
end;

function GetServer(Param: String): String; begin Result := Trim(InputPage.Values[0]); end;
function GetPin(Param: String): String;    begin Result := Lowercase(Trim(InputPage.Values[1])); end;
function GetCode(Param: String): String;   begin Result := Uppercase(Trim(InputPage.Values[2])); end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  Params: String;
begin
  if CurStep = ssPostInstall then
  begin
    Params := '-NoProfile -ExecutionPolicy Bypass -File "' + ExpandConstant('{app}\install_windows.ps1') +
      '" -Server "' + GetServer('') + '" -Pin "' + GetPin('') + '" -Code "' + GetCode('') + '"';
    if not Exec(ExpandConstant('{sys}\WindowsPowerShell\v1.0\powershell.exe'), Params, '', SW_HIDE,
      ewWaitUntilTerminated, ResultCode) then
      RaiseException('Không thể khởi chạy PowerShell để cài đặt Agent.');
    if ResultCode <> 0 then
      RaiseException('Cài đặt Agent thất bại. Hãy kiểm tra quyền Administrator và kết nối Server, sau đó xem lại log.');
  end;
end;
