package main

import (
	"runtime"
	"syscall"
	"unsafe"
)

func confirm(msg string) bool {
	body, err := syscall.UTF16PtrFromString(msg)
	if err != nil {
		return false
	}
	title, _ := syscall.UTF16PtrFromString("絕龍詩模擬器 · GitHub 更新")
	// Yes/No, default No. Closing or failing to show the dialog never consents.
	result, _, _ := syscall.NewLazyDLL("user32.dll").NewProc("MessageBoxW").Call(0, uintptr(unsafe.Pointer(body)), uintptr(unsafe.Pointer(title)), 0x104|0x40|0x10000)
	runtime.KeepAlive(body)
	runtime.KeepAlive(title)
	return result == 6
}
