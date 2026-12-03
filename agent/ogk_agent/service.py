"""Dịch vụ Windows (LocalSystem). Cài: ogk-agent.exe service install (hoặc python -m ogk_agent service install khi chạy từ mã nguồn).
KHÔNG ẩn dịch vụ: hiển thị bình thường trong services.msc."""
import logging, os, servicemanager, subprocess, sys, time, win32event, win32service, win32serviceutil
from . import config as C


class OGKService(win32serviceutil.ServiceFramework):
    _svc_name_ = "OpenGuardKids"
    _svc_display_name_ = "OpenGuard Kids – hỗ trợ quản lý thời gian dùng máy"
    _svc_description_ = "Công cụ đồng hành giúp phụ huynh và trẻ thống nhất thời gian dùng máy. Biểu tượng khay hệ thống luôn hiển thị."

    def __init__(self, args):
        super().__init__(args)
        self.hStop = win32event.CreateEvent(None, 0, 0, None)
        self.rt = None

    def SvcStop(self):
        self.ReportServiceStatus(win32service.SERVICE_STOP_PENDING)
        if self.rt:
            self.rt.stop.set()
        win32event.SetEvent(self.hStop)

    def SvcDoRun(self):
        os.makedirs(C.home(), exist_ok=True)
        logging.basicConfig(
            filename=str(C.home() / "agent.log"),
            level=logging.INFO,
            format="%(asctime)s %(name)s %(message)s",
        )
        servicemanager.LogMsg(
            servicemanager.EVENTLOG_INFORMATION_TYPE,
            servicemanager.PYS_SERVICE_STARTED,
            (self._svc_name_, ""),
        )
        from .runtime import AgentRuntime
        self.rt = AgentRuntime()
        self.rt.run()


def host():
    """Chạy bên trong Service Control Manager (ImagePath = ogk-agent.exe service-run)."""
    servicemanager.Initialize()
    servicemanager.PrepareToHostSingle(OGKService)
    servicemanager.StartServiceCtrlDispatcher()


def _sc(*args, check=True):
    return subprocess.run(["sc.exe", *args], check=check)


def control(action: str):
    """install | start | stop | remove | restart.
    - Chạy từ ogk-agent.exe (PyInstaller): không có pythonservice.exe nên đăng ký dịch vụ bằng sc.exe
      với lệnh `ogk-agent.exe service-run`.
    - Chạy từ mã nguồn Python: dùng win32serviceutil như thông thường."""
    name = OGKService._svc_name_
    if not getattr(sys, "frozen", False):
        win32serviceutil.HandleCommandLine(OGKService, argv=[sys.executable, action])
        return
    if action == "install":
        _sc("create", name, "binPath=", f'"{sys.executable}" service-run', "start=", "auto",
            "DisplayName=", OGKService._svc_display_name_)
        _sc("description", name, OGKService._svc_description_, check=False)
    elif action == "start":
        _sc("start", name)
    elif action == "stop":
        _sc("stop", name, check=False)
    elif action == "restart":
        _sc("stop", name, check=False); time.sleep(2); _sc("start", name)
    elif action == "remove":
        _sc("stop", name, check=False); time.sleep(1); _sc("delete", name)
