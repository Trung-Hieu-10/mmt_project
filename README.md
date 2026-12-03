# OpenGuard Kids — hướng dẫn cài đặt, chạy và kiểm thử

OpenGuard Kids là ứng dụng đồng hành quản lý thời gian sử dụng máy Windows theo mô hình **Server – Agent – Dashboard**. Agent có giao diện Tray hiển thị cho người dùng máy; đây không phải công cụ theo dõi ẩn. Chỉ cài trên thiết bị mà phụ huynh/người quản lý có quyền quản trị và trẻ đã được thông báo rõ ràng.

> **Phân biệt môi trường:** GitHub Codespaces chạy Linux. Bạn có thể chạy Server, Dashboard và bộ test trong Codespaces, nhưng không thể chạy Windows Service, cấu hình DNS/Firewall Windows hoặc kiểm thử Tray của Agent tại đó. File cài đặt `.exe` phải được build trên Windows hoặc bằng GitHub Actions dùng runner Windows.

## 1. Cấu trúc thư mục

- `common/`: chính sách, chữ ký HMAC, sự kiện và dữ liệu phân loại dùng chung.
- `server/`: FastAPI, SQLite, xác thực phụ huynh, API và Dashboard.
- `agent/`: Agent Windows, DNS proxy, Tray, Windows Service và script cài/gỡ.
- `tests/`: kiểm thử unit, tích hợp Agent và API Server.
- `docs/`: tài liệu kỹ thuật, quyền riêng tư và mô hình đe doạ.
- `.github/workflows/build-exe.yml`: tự động kiểm thử và build bộ cài Windows.

Không sử dụng thư mục `.venv` được tạo trên máy khác. Hãy tạo môi trường mới theo hướng dẫn bên dưới.

## 2. Yêu cầu

| Thành phần | Yêu cầu |
|---|---|
| Server | Python 3.11 trở lên; Windows, Linux hoặc Codespaces |
| Agent | Windows 10/11 x64; quyền Administrator khi cài dịch vụ và cấu hình mạng |
| Build `.exe` | Windows 10/11 hoặc GitHub Actions Windows runner; PyInstaller và Inno Setup 6 |
| Trình duyệt | Chrome, Edge hoặc trình duyệt hiện đại để mở Dashboard |

## 3. Chạy trên GitHub Codespaces (Server + Dashboard + test)

### 3.1 Mở dự án

1. Đưa repository lên GitHub (hoặc mở repository hiện có).
2. Chọn **Code → Codespaces → Create codespace**.
3. Trong terminal, vào thư mục dự án:

```bash
cd OpenGuardKids
python --version
```

Nếu Codespace đã mở ở thư mục gốc repository, lệnh `cd OpenGuardKids` là cần thiết theo cấu trúc kho mã này.

### 3.2 Tạo môi trường và cài thư viện

```bash
python -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r server/requirements.txt
pip install -e ./common
```

Không cần cài `agent/requirements.txt` để chỉ chạy Server/Dashboard. Nếu muốn chạy kiểm thử Agent mô phỏng, có thể cài thêm:

```bash
pip install -r agent/requirements.txt
```

### 3.3 Chạy kiểm thử

```bash
python -m unittest discover -s tests -v
```

Hoặc chạy riêng:

```bash
python -m unittest discover -s tests -p 'test_unit.py' -v
python -m unittest discover -s tests -p 'test_integration_agent.py' -v
python -m unittest discover -s tests -p 'test_server_api.py' -v
python -m unittest discover -s tests -p 'test_server_security.py' -v
```

Một số test Windows thực tế (Service, Tray, DNS/Firewall của Windows) không thể được xác nhận trên Linux/Codespaces.

### 3.4 Chạy Server chế độ phát triển

```bash
export OGK_DEV=1
python server/seed.py
uvicorn ogk_server.main:app --app-dir server --host 0.0.0.0 --port 8000
```

Nếu terminal hiện tại chưa có `ogk_server` do chưa cấu hình đường dẫn, dùng cách chạy từ thư mục `server`:

```bash
cd server
uvicorn ogk_server.main:app --host 0.0.0.0 --port 8000
```

Trong Codespaces, mở tab **PORTS**, tìm cổng `8000`, chọn **Open in Browser**. Nếu cần truy cập từ máy Windows khác, đặt visibility phù hợp và chỉ chia sẻ URL cho người được phép. Chế độ HTTP `OGK_DEV=1` chỉ dùng để thử nghiệm; không nhập mật khẩu thật hoặc dùng qua mạng công cộng.

Tài khoản demo do `seed.py` tạo:

- Email: `phuhuynh@demo.vn`
- Mật khẩu: `MatKhauDemo2026`

Đây là thông tin công khai trong mã nguồn, chỉ dùng demo cục bộ. Không dùng tài khoản/mật khẩu này trong môi trường thật.

### 3.5 Codespaces và Agent Windows

Codespaces không thể cài Windows Service hoặc điều khiển DNS/Firewall trên máy Windows của bạn. Để thử toàn bộ ứng dụng:

- Chạy Server ở Codespaces hoặc trên máy chủ riêng.
- Build/cài Agent trên máy Windows 10/11 x64.
- Máy Windows phải kết nối được tới URL Server và cổng Server phải được mở phù hợp.
- Không dùng HTTP demo để ghép Agent qua Internet. Dùng HTTPS và certificate pinning như mục 4.

Codespaces có thể tạm dừng hoặc thay đổi URL khi tạo lại môi trường. **Lưu ý TLS:** URL port-forward của Codespaces thường kết thúc TLS tại proxy của GitHub; chứng chỉ `server.crt` tự tạo bên trong Codespace không nhất thiết là chứng chỉ mà Agent nhìn thấy ở URL công khai. Vì vậy, không lấy PIN từ `gen_cert.py` để ghép Agent qua URL `app.github.dev` trừ khi bạn đã xác minh fingerprint của đúng chứng chỉ TLS đang được trình bày cho Agent. Để chạy Agent thật, khuyến nghị đặt Server trên máy Windows/Linux hoặc máy chủ riêng với HTTPS trực tiếp và chứng chỉ do bạn kiểm soát.

## 4. Chạy Server HTTPS và tạo mã PIN chứng chỉ

Mã PIN ở đây **không phải mật khẩu đăng nhập**. Đây là dấu vân tay SHA-256 của chứng chỉ TLS, dùng để Agent xác nhận đúng Server.

Tại thư mục `OpenGuardKids`, cài dependencies nếu chưa cài:

```bash
pip install -r server/requirements.txt
```

Tạo chứng chỉ. Thay `server.example.local` bằng hostname hoặc địa chỉ IP mà Agent sẽ dùng để truy cập:

```bash
python server/gen_cert.py server.example.local
```

Lệnh tạo hai tệp trong `server/data/`:

- `server.crt`: chứng chỉ công khai.
- `server.key`: khóa riêng của Server — **không gửi cho Agent, không commit lên GitHub, không chia sẻ công khai**.

Terminal in ra **Mã ghim SHA-256**. Sao chép nguyên chuỗi hex đó (không kèm dấu cách) để nhập vào trình cài Agent. Giữ lại mã này; nếu tạo lại chứng chỉ mới thì mã PIN cũng đổi.

Khởi tạo tài khoản demo và mã ghép:

```bash
python server/seed.py
```

Chạy HTTPS Server:

```bash
cd server
uvicorn ogk_server.main:app --host 0.0.0.0 --port 8443 --ssl-keyfile data/server.key --ssl-certfile data/server.crt
```

Mở `https://server.example.local:8443/login` (thay bằng hostname/IP thực tế). Agent phải dùng đúng hostname/IP và port đang chạy. Đây là cách triển khai HTTPS trực tiếp trên máy chủ; nếu đặt sau reverse proxy/load balancer, PIN phải là fingerprint của chứng chỉ mà Agent thực sự kết nối tới.

### Biến môi trường cho môi trường thật

- `OGK_SECRET`: khóa ký token của Server.
- `OGK_DATA_KEY`: khóa AES-GCM dạng base64 URL-safe, giải mã được bởi hàm `unb64` trong `server/ogk_server/security.py`.
- `OGK_ALLOW_REGISTRATION=0`: tắt đăng ký công khai sau khi tạo tài khoản quản trị/phụ huynh.
- Không đặt `OGK_DEV=1` trong môi trường thật.

Hãy sao lưu an toàn thư mục dữ liệu và hai khóa bí mật. Mất khóa có thể khiến token/dữ liệu đã mã hóa không còn sử dụng được. Không đưa các khóa bí mật vào repository hoặc log.

## 5. Lấy mã ghép, mã PIN và mã máy

Ba thông tin này có ý nghĩa khác nhau:

### 5.1 Mã PIN chứng chỉ (SHA-256)

- Tạo bằng lệnh `python server/gen_cert.py <hostname-hoặc-IP>` ở mục 4.
- PIN được in ngay trên terminal sau khi tạo chứng chỉ.
- Dùng PIN này khi nhập thông tin cài Agent.
- Không lấy PIN từ Windows, BIOS, CMD hoặc Device Manager.
- Không tạo lại chứng chỉ sau khi đã ghép Agent, trừ khi bạn dự định cập nhật PIN cho Agent.

### 5.2 Mã ghép thiết bị (8 ký tự)

1. Khởi động Server và đăng nhập Dashboard bằng tài khoản phụ huynh.
2. Tạo hồ sơ trẻ nếu chưa có.
3. Mở mục **Thiết bị** của hồ sơ trẻ và chọn tạo mã ghép.
4. Sao chép mã ghép 8 ký tự vừa hiển thị.
5. Nhập mã này khi cài Agent. Mã ghép chỉ dùng một lần và hết hạn sau **10 phút**; nếu hết hạn/đã sử dụng, tạo mã mới trong Dashboard.

Khi chạy `python server/seed.py`, terminal cũng in mã ghép demo cho hồ sơ trẻ mẫu. Mã này cũng có hạn 10 phút.

### 5.3 Mã máy / Machine ID

Ứng dụng **tự tạo dấu vân tay thiết bị**, không yêu cầu bạn tự tra hoặc nhập MachineGuid. Trên Windows, Agent đọc MachineGuid và hostname rồi băm SHA-256; giá trị thô không được gửi/lưu dưới dạng MachineGuid. Khi ghép đôi, Agent tự gửi dấu vân tay này cùng hostname cho Server.

Vì vậy, người cài đặt không cần chạy lệnh lấy MachineGuid, không cần sửa Registry và không cần tự nhập mã máy. Nếu Dashboard hiển thị ID thiết bị, đó là ID do Server cấp sau khi ghép đôi thành công, khác với dấu vân tay máy.

## 6. Cài Agent và chạy file `.exe` trên Windows

### 6.1 Tạo file cài đặt bằng GitHub Actions

Cách phù hợp khi bạn phát triển trong Codespaces:

1. Commit và push mã nguồn lên GitHub.
2. Mở repository → tab **Actions**.
3. Chọn workflow **Build OpenGuardKids Windows Installer**.
4. Chọn **Run workflow** (hoặc push lên nhánh `main`).
5. Chờ các bước test, build `ogk-agent.exe` và đóng gói Inno Setup hoàn tất.
6. Mở run vừa hoàn thành, tải artifact **Setup_OpenGuardKids** về máy Windows.

Artifact chứa `Setup_OpenGuardKids.exe`. Workflow sử dụng runner Windows; Codespaces không tự build được `.exe` Windows native.

### 6.2 Cài đặt

1. Trên Windows 10/11 x64, tải `Setup_OpenGuardKids.exe`.
2. Chạy bằng quyền Administrator.
3. Nhập:
   - **Server URL**: ví dụ `https://server.example.local:8443`.
   - **Mã PIN SHA-256**: chuỗi in bởi `server/gen_cert.py`.
   - **Mã ghép**: mã 8 ký tự tạo từ Dashboard, còn hạn và chưa dùng.
4. Hoàn tất trình cài đặt. Agent sẽ ghép với Server, cài Windows Service và cấu hình các thành phần mạng mà ứng dụng hỗ trợ.
5. Đăng nhập Windows bằng tài khoản người dùng thông thường (không thuộc nhóm Administrators). Biểu tượng OpenGuard Kids sẽ xuất hiện ở khay hệ thống.

Cài đặt có thể thay đổi DNS, Firewall và chính sách DNS-over-HTTPS của trình duyệt. Chỉ thực hiện trên thiết bị bạn có quyền quản trị; đọc `docs/PRIVACY.md`, `docs/PRIVACY_TRE_EM.md` và `docs/THREATMODEL.md` trước khi triển khai.

### 6.3 Những gì xảy ra khi `.exe` hoạt động

- `OpenGuardKids` chạy như Windows Service để đồng bộ chính sách, tính thời gian sử dụng và thực thi các quy tắc đã cấu hình.
- Ứng dụng Tray hiển thị biểu tượng OpenGuard Kids trong phiên người dùng; người dùng có thể mở trang minh bạch để xem thông tin ứng dụng ghi nhận, thời gian và yêu cầu hỗ trợ.
- Agent định kỳ gửi heartbeat và sự kiện tối thiểu về Server; khi mất mạng, sự kiện được lưu cục bộ để đồng bộ lại.
- DNS proxy cục bộ thực hiện phân loại/chặn tên miền theo chính sách; không giải mã nội dung HTTPS.
- Dashboard cho phụ huynh quản lý hồ sơ, thiết bị, lịch/quota và xem báo cáo/audit.
- Máy chủ lưu dữ liệu sự kiện theo chính sách lưu trữ trong ứng dụng (mặc định tác vụ dọn dữ liệu cũ sau 90 ngày).

**Giới hạn cần biết:** đây không phải bộ lọc toàn diện. Truy cập bằng IP trực tiếp, VPN, DNS-over-HTTPS ngoài phạm vi chính sách, IPv6 hoặc quyền Administrator cục bộ có thể làm giảm hiệu lực lọc. Mức hỗ trợ DNS/IPv6 phụ thuộc cấu hình hệ điều hành và mạng. Hãy xem `docs/THREATMODEL.md` trước khi coi đây là giải pháp bảo vệ duy nhất.

## 7. Build `.exe` trực tiếp trên Windows bằng VS Code

1. Cài Python 3.11 x64, Git và Visual Studio Code.
2. Cài **Inno Setup 6**.
3. Mở thư mục `OpenGuardKids` trong VS Code.
4. Mở Terminal PowerShell và chạy:

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r agent/requirements.txt
pip install pyinstaller
python -m unittest discover -s tests -v
```

5. Build Agent:

```powershell
pyinstaller --noconfirm --clean --onefile --name ogk-agent `
  --paths common `
  --paths agent `
  --add-data "common/ogk_common/data/classification.csv;ogk_common/data" `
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
```

6. Build bộ cài bằng Inno Setup Compiler:

```powershell
& "C:\Program Files (x86)\Inno Setup 6\ISCC.exe" agent\setup_child.iss
```

7. File đầu ra nằm tại `dist\Setup_OpenGuardKids.exe`.

Nếu Inno Setup được cài ở vị trí khác, thay đúng đường dẫn `ISCC.exe`. Nếu build lỗi thiếu module, kiểm tra đã kích hoạt `.venv` và cài `agent/requirements.txt`.

## 8. Chạy Server trên máy khác bằng VS Code

Các bước gần giống Codespaces nhưng dùng terminal của máy:

### Windows PowerShell

```powershell
cd OpenGuardKids
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r server/requirements.txt
pip install -e ./common
$env:OGK_DEV = "1"
python server/seed.py
cd server
uvicorn ogk_server.main:app --host 127.0.0.1 --port 8000
```

Mở `http://127.0.0.1:8000/login`. Đây là chế độ phát triển trên máy cục bộ. Muốn Agent từ máy khác kết nối, cần chạy HTTPS, đặt `--host 0.0.0.0`, cấu hình firewall/router và dùng hostname/IP có thể truy cập được; không dùng HTTP demo qua Internet.

### Linux / macOS

```bash
cd OpenGuardKids
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
pip install -r server/requirements.txt
pip install -e ./common
export OGK_DEV=1
python server/seed.py
cd server
uvicorn ogk_server.main:app --host 127.0.0.1 --port 8000
```

## 9. Gỡ cài đặt Agent trên Windows

Dùng script đi kèm trong thư mục cài đặt `%ProgramData%\OpenGuardKids` hoặc thư mục chứa script, mở PowerShell **Run as Administrator**, rồi chạy:

```powershell
.\uninstall_windows.ps1
```

Script yêu cầu email và mật khẩu phụ huynh để xác thực với Server, sau đó hoàn tác DNS/Firewall và gỡ Windows Service. Bộ cài hiện không đăng ký một mục gỡ tự động trong Windows Apps; hãy dùng script này để tránh xóa ứng dụng mà bỏ sót cấu hình mạng. Cần kết nối được tới Server để xác thực; không xóa thủ công thư mục dữ liệu trước khi quy trình gỡ hoàn tất.

## 10. Nhật ký, dữ liệu và xử lý lỗi

- Server database mặc định: `server/data/ogk.db`.
- Khóa và chứng chỉ Server: `server/data/.secret`, `server/data/.datakey`, `server/data/server.key`, `server/data/server.crt`.
- Agent Windows: `%ProgramData%\OpenGuardKids\` (cấu hình, secrets, database, log).
- Nếu Agent báo PIN không khớp: kiểm tra đúng URL/hostname/port và PIN SHA-256 của chứng chỉ hiện tại; nếu chứng chỉ đã tạo lại, cập nhật PIN tương ứng.
- Nếu mã ghép không hợp lệ: tạo mã mới trong Dashboard, kiểm tra đúng hồ sơ trẻ và dùng trong 10 phút.
- Nếu Agent không hiện Tray: kiểm tra tài khoản Windows đã đăng nhập và quyền chạy ứng dụng; xem log Agent và Windows Event Viewer.
- Nếu không có Internet sau cài đặt: không xóa cấu hình bằng tay; dùng quy trình gỡ được xác thực ở mục 9 để hoàn tác DNS/Firewall.
- Nếu Server không mở được: kiểm tra terminal uvicorn, port, firewall, URL được Codespaces forward và trạng thái Codespace.

## 11. Kiểm chứng hiện tại

Tại thời điểm chỉnh sửa gói mã nguồn này:

- `python -m unittest discover -s tests -v`: **58/58 test đạt** trong môi trường Linux của phiên kiểm tra.
- `python -m compileall -q common agent server tests`: thành công.
- Các test trên không thay thế kiểm thử thực tế Windows 10/11. Windows Service, Tray, DNS, Firewall, Inno Setup và file `.exe` cần được xác minh trên máy Windows sạch.

