#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");
  std::vector<std::string> command_line_arguments = GetCommandLineArguments();
  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);

  // Kích thước cửa sổ
  Win32Window::Size size(1280, 720);

  // 🔑 Lấy màn hình chính (primary monitor)
  HMONITOR monitor = MonitorFromWindow(nullptr, MONITOR_DEFAULTTOPRIMARY);
  MONITORINFO mi;
  mi.cbSize = sizeof(mi);
  GetMonitorInfo(monitor, &mi);

  int screenWidth = mi.rcWork.right - mi.rcWork.left;
  int screenHeight = mi.rcWork.bottom - mi.rcWork.top;

  // Tính tọa độ trung tâm
  int posX = mi.rcWork.left + (screenWidth - size.width) / 2;
  int posY = mi.rcWork.top + (screenHeight - size.height) / 2;

  // Dùng origin ngay từ đầu
  Win32Window::Point origin(posX, posY);

  // Tạo cửa sổ ở giữa màn hình
  if (!window.Create(L"Quản lí cơ sở vật chất", origin, size)) {
    return EXIT_FAILURE;
  }

  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
