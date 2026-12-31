//go:build windows

// TimeAtmosphere 的 Windows 外壳：无边框全屏窗口，里面用 WebView2 显示 web/index.html
package main

import (
	"net/url"
	"os"
	"path/filepath"
	"runtime"
	"strconv"
	"unsafe"

	"github.com/jchv/go-webview2/pkg/edge"
	"github.com/jchv/go-webview2/webviewloader"
	"golang.org/x/sys/windows"
)

const (
	title  = "TimeAtmosphere"
	night  = 0x1C0A05                // 窗口底色 050A1C，按 BGR 排列，启动时不闪白
	wsMain = 0x80000000 | 0x02000000 // WS_POPUP | WS_CLIPCHILDREN

	wmDestroy, wmSize, wmSetFocus, wmClose = 0x0002, 0x0005, 0x0007, 0x0010
)

var (
	user32   = windows.NewLazySystemDLL("user32.dll")
	gdi32    = windows.NewLazySystemDLL("gdi32.dll")
	kernel32 = windows.NewLazySystemDLL("kernel32.dll")

	setDpiAwareness   = user32.NewProc("SetProcessDpiAwarenessContext")
	enumMonitors      = user32.NewProc("EnumDisplayMonitors")
	registerClass     = user32.NewProc("RegisterClassExW")
	createWindow      = user32.NewProc("CreateWindowExW")
	defWindowProc     = user32.NewProc("DefWindowProcW")
	showWindow        = user32.NewProc("ShowWindow")
	updateWindow      = user32.NewProc("UpdateWindow")
	setForeground     = user32.NewProc("SetForegroundWindow")
	postMessage       = user32.NewProc("PostMessageW")
	postQuit          = user32.NewProc("PostQuitMessage")
	getMessage        = user32.NewProc("GetMessageW")
	translateMessage  = user32.NewProc("TranslateMessage")
	dispatchMessage   = user32.NewProc("DispatchMessageW")
	loadImage         = user32.NewProc("LoadImageW")
	loadCursor        = user32.NewProc("LoadCursorW")
	createSolidBrush  = gdi32.NewProc("CreateSolidBrush")
	setExecutionState = kernel32.NewProc("SetThreadExecutionState")

	view *edge.Chromium
)

type rect struct{ left, top, right, bottom int32 }

type point struct{ x, y int32 }

type message struct {
	hwnd           uintptr
	id             uint32
	wParam, lParam uintptr
	time           uint32
	pt             point
}

type windowClass struct {
	size, style                        uint32
	wndProc                            uintptr
	clsExtra, wndExtra                 int32
	instance, icon, cursor, background uintptr
	menuName, className                *uint16
	iconSm                             uintptr
}

func init() { runtime.LockOSThread() }

func alert(text string) {
	windows.MessageBox(0, windows.StringToUTF16Ptr(text), windows.StringToUTF16Ptr(title), windows.MB_OK|windows.MB_ICONINFORMATION)
}

// 默认用最宽的那块屏；--screen 2 可以指定第几块
func pickScreen(args []string) rect {
	var all []rect
	enumMonitors.Call(0, 0, windows.NewCallback(func(_, _ uintptr, r *rect, _ uintptr) uintptr {
		all = append(all, *r)
		return 1
	}), 0)
	if len(all) == 0 {
		return rect{0, 0, 1280, 720}
	}
	for i, a := range args {
		if a == "--screen" && i+1 < len(args) {
			if n, err := strconv.Atoi(args[i+1]); err == nil && n >= 1 && n <= len(all) {
				return all[n-1]
			}
		}
	}
	ratio := func(r rect) float64 { return float64(r.right-r.left) / float64(r.bottom-r.top) }
	best := all[0]
	for _, r := range all[1:] {
		if ratio(r) > ratio(best) {
			best = r
		}
	}
	return best
}

func wndProc(hwnd, msg, wParam, lParam uintptr) uintptr {
	switch msg {
	case wmSize:
		if view != nil {
			view.Resize()
		}
	case wmSetFocus:
		if view != nil {
			view.Focus()
		}
	case wmDestroy:
		postQuit.Call(0)
		return 0
	}
	r, _, _ := defWindowProc.Call(hwnd, msg, wParam, lParam)
	return r
}

func main() {
	// 只能同时开一个
	if _, err := windows.CreateMutex(nil, true, windows.StringToUTF16Ptr("TimeAtmosphere.Windows")); err != nil {
		return
	}
	if setDpiAwareness.Find() == nil {
		setDpiAwareness.Call(^uintptr(3)) // 每块屏各用自己的缩放比例（PerMonitorV2，值为 -4）
	}
	windows.CoInitializeEx(0, windows.COINIT_APARTMENTTHREADED)

	if v, err := webviewloader.GetInstalledVersion(); err != nil || v == "" {
		alert("缺少 Microsoft Edge WebView2 运行时，请先从微软官网安装。")
		return
	}
	exe, err := os.Executable()
	if err != nil {
		alert("找不到程序所在的文件夹。")
		return
	}
	dir := filepath.Dir(exe)
	web := filepath.Join(dir, "web")
	if _, err := os.Stat(filepath.Join(web, "index.html")); err != nil {
		alert("缺少画面文件 web\\index.html，请重新安装。")
		return
	}

	var instance windows.Handle
	windows.GetModuleHandleEx(0, nil, &instance)
	icon, _, _ := loadImage.Call(0, uintptr(unsafe.Pointer(windows.StringToUTF16Ptr(filepath.Join(dir, "app.ico")))), 1, 0, 0, 0x10|0x40)
	arrow, _, _ := loadCursor.Call(0, 32512)
	brush, _, _ := createSolidBrush.Call(night)
	name := windows.StringToUTF16Ptr("TimeAtmosphereWindow")
	wc := windowClass{wndProc: windows.NewCallback(wndProc), instance: uintptr(instance), icon: icon, iconSm: icon, cursor: arrow, background: brush, className: name}
	wc.size = uint32(unsafe.Sizeof(wc))
	registerClass.Call(uintptr(unsafe.Pointer(&wc)))

	s := pickScreen(os.Args[1:])
	hwnd, _, _ := createWindow.Call(0, uintptr(unsafe.Pointer(name)), uintptr(unsafe.Pointer(windows.StringToUTF16Ptr(title))), wsMain,
		uintptr(s.left), uintptr(s.top), uintptr(s.right-s.left), uintptr(s.bottom-s.top), 0, 0, uintptr(instance), 0)
	if hwnd == 0 {
		alert("窗口创建失败。")
		return
	}
	showWindow.Call(hwnd, 5)
	updateWindow.Call(hwnd)
	setForeground.Call(hwnd)

	c := edge.NewChromium()
	c.DataPath = filepath.Join(os.Getenv("LOCALAPPDATA"), title)
	c.MessageCallback = func(m string) {
		if m == "exit" {
			postMessage.Call(hwnd, wmClose, 0, 0)
		}
	}
	if !c.Embed(hwnd) || c.GetController() == nil {
		alert("WebView2 启动失败，请更新 Microsoft Edge WebView2 运行时后再试。")
		return
	}
	view = c
	if c2 := c.GetController().GetICoreWebView2Controller2(); c2 != nil {
		c2.PutDefaultBackgroundColor(edge.COREWEBVIEW2_COLOR{A: 255, R: 5, G: 10, B: 28})
	}
	if set, err := c.GetSettings(); err == nil && set != nil {
		set.PutAreDefaultContextMenusEnabled(false)
		set.PutIsStatusBarEnabled(false)
		set.PutIsZoomControlEnabled(false)
	}
	c.Resize()

	// ES_CONTINUOUS | ES_DISPLAY_REQUIRED：运行时屏幕不休眠，退出时恢复
	setExecutionState.Call(0x80000000 | 0x2)
	defer setExecutionState.Call(0x80000000)

	if v3 := c.GetICoreWebView2_3(); v3 != nil {
		v3.SetVirtualHostNameToFolderMapping("clock.example", web, edge.COREWEBVIEW2_HOST_RESOURCE_ACCESS_KIND_DENY)
		c.Navigate("https://clock.example/index.html")
	} else { // 旧版运行时没有文件夹映射，直接打开本地文件
		c.Navigate((&url.URL{Scheme: "file", Path: "/" + filepath.ToSlash(filepath.Join(web, "index.html"))}).String())
	}
	c.Focus()

	var m message
	for {
		r, _, _ := getMessage.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0)
		if int32(r) <= 0 {
			return
		}
		translateMessage.Call(uintptr(unsafe.Pointer(&m)))
		dispatchMessage.Call(uintptr(unsafe.Pointer(&m)))
	}
}
