#include-once
#include <GDIPlus.au3>
#include <WindowsConstants.au3>

Global $g_hOverlay = 0, $g_hScreenDC = 0, $g_hMemDC = 0, $g_hGuiDC = 0, $g_hDIB = 0
Global $g_hGraphics = 0, $g_hBrushPile = 0
Global $g_VX = 0, $g_VY = 0, $g_VW = 0, $g_VH = 0

Global $g_aSprite[9]
Global Const $g_aSprSize[3] = [3, 5, 7]

Func _SM($i)
   Local $a = DllCall("user32.dll", "int", "GetSystemMetrics", "int", $i)
   Return $a[0]
EndFunc

Func Overlay_GetMetrics()
   $g_VX = _SM(76)
   $g_VY = _SM(77)
   $g_VW = _SM(78)
   $g_VH = _SM(79)
   If $g_VW < 100 Then $g_VW = @DesktopWidth
   If $g_VH < 100 Then $g_VH = @DesktopHeight
EndFunc

Func Overlay_Init()
   _GDIPlus_Startup()
   Overlay_GetMetrics()
   $g_hOverlay = GUICreate("DesktopSnowOverlay", $g_VW, $g_VH, $g_VX, $g_VY, $WS_POPUP, _
         BitOR($WS_EX_LAYERED, $WS_EX_TOPMOST, $WS_EX_TOOLWINDOW, $WS_EX_TRANSPARENT, $WS_EX_NOACTIVATE))
   GUISetBkColor(0x000000, $g_hOverlay)
   GUISetState(@SW_SHOWNOACTIVATE, $g_hOverlay)
   DllCall("user32.dll", "bool", "SetLayeredWindowAttributes", "hwnd", $g_hOverlay, _
         "dword", 0x000000, "byte", 0, "dword", 1)
   Overlay_CreateSurface()
   Overlay_MakeSprites()
   $g_hBrushPile = _GDIPlus_BrushCreateSolid(0xFFFFFFFF)
   WinSetOnTop($g_hOverlay, "", 1)
   Overlay_Present()
EndFunc

Func Overlay_CreateSurface()
   Local $aTmp = DllCall("user32.dll", "ptr", "GetDC", "ptr", 0)
   $g_hScreenDC = $aTmp[0]
   $aTmp = DllCall("user32.dll", "ptr", "GetDC", "hwnd", $g_hOverlay)
   $g_hGuiDC = $aTmp[0]
   $aTmp = DllCall("gdi32.dll", "ptr", "CreateCompatibleDC", "ptr", $g_hScreenDC)
   $g_hMemDC = $aTmp[0]

   Local $tBI = DllStructCreate("dword;long;long;ushort;ushort;dword;dword;long;long;dword;dword")
   DllStructSetData($tBI, 1, 40)
   DllStructSetData($tBI, 2, $g_VW)
   DllStructSetData($tBI, 3, -$g_VH)
   DllStructSetData($tBI, 4, 1)
   DllStructSetData($tBI, 5, 32)
   Local $aRet = DllCall("gdi32.dll", "ptr", "CreateDIBSection", "ptr", $g_hScreenDC, _
         "struct*", $tBI, "uint", 0, "ptr*", 0, "ptr", 0, "dword", 0)
   If @error Or $aRet[0] = 0 Then
      MsgBox(16, "DesktopSnow", "CreateDIBSection failed.")
      Exit
   EndIf
   $g_hDIB = $aRet[0]
   DllCall("gdi32.dll", "ptr", "SelectObject", "ptr", $g_hMemDC, "ptr", $g_hDIB)

   ; GDI+ рисует прямо в DIB-поверхность (быстро, без конвертации каждый кадр)
   $g_hGraphics = _GDIPlus_GraphicsCreateFromHDC($g_hMemDC)
   _GDIPlus_GraphicsSetSmoothingMode($g_hGraphics, 2)
   _GDIPlus_GraphicsClear($g_hGraphics, 0xFF000000)
EndFunc

Func Overlay_DestroySurface()
   If $g_hGraphics <> 0 Then
      _GDIPlus_GraphicsDispose($g_hGraphics)
      $g_hGraphics = 0
   EndIf
   If $g_hDIB <> 0 Then
      DllCall("gdi32.dll", "bool", "DeleteObject", "ptr", $g_hDIB)
      $g_hDIB = 0
   EndIf
   If $g_hMemDC <> 0 Then
      DllCall("gdi32.dll", "bool", "DeleteDC", "ptr", $g_hMemDC)
      $g_hMemDC = 0
   EndIf
   If $g_hGuiDC <> 0 Then
      DllCall("user32.dll", "int", "ReleaseDC", "hwnd", $g_hOverlay, "ptr", $g_hGuiDC)
      $g_hGuiDC = 0
   EndIf
   If $g_hScreenDC <> 0 Then
      DllCall("user32.dll", "int", "ReleaseDC", "ptr", 0, "ptr", $g_hScreenDC)
      $g_hScreenDC = 0
   EndIf
EndFunc

Func Overlay_MakeSprites()
   Local $aColor[3] = [0xFFAAAAAA, 0xFFDDDDDD, 0xFFFFFFFF]
   For $sz = 0 To 2
      Local $d = $g_aSprSize[$sz]
      For $op = 0 To 2
         Local $hBmp = _GDIPlus_BitmapCreateFromScan0($d, $d)
         Local $hG = _GDIPlus_ImageGetGraphicsContext($hBmp)
         _GDIPlus_GraphicsSetSmoothingMode($hG, 2)
         _GDIPlus_GraphicsClear($hG, 0x00000000)
         Local $hBr = _GDIPlus_BrushCreateSolid($aColor[$op])
         _GDIPlus_GraphicsFillEllipse($hG, 0, 0, $d - 1, $d - 1, $hBr)
         _GDIPlus_BrushDispose($hBr)
         _GDIPlus_GraphicsDispose($hG)
         $g_aSprite[$op * 3 + $sz] = $hBmp
      Next
   Next
EndFunc

Func Overlay_Present()
   If $g_hGraphics = 0 Then Return
   DllCall("gdiplus.dll", "int", "GdipFlush", "handle", $g_hGraphics, "int", 0)
   DllCall("gdi32.dll", "bool", "BitBlt", "ptr", $g_hGuiDC, "int", 0, "int", 0, _
         "int", $g_VW, "int", $g_VH, "ptr", $g_hMemDC, "int", 0, "int", 0, "dword", 0x00CC0020)
EndFunc

Func Overlay_CheckResize()
   Local $x = _SM(76), $y = _SM(77), $w = _SM(78), $h = _SM(79)
   If $x = $g_VX And $y = $g_VY And $w = $g_VW And $h = $g_VH Then Return False
   Overlay_DestroySurface()
   $g_VX = $x
   $g_VY = $y
   $g_VW = $w
   $g_VH = $h
   WinMove($g_hOverlay, "", $x, $y, $w, $h)
   Overlay_CreateSurface()
   DllCall("user32.dll", "bool", "SetLayeredWindowAttributes", "hwnd", $g_hOverlay, _
         "dword", 0x000000, "byte", 0, "dword", 1)
   Return True
EndFunc

Func Overlay_Shutdown()
   Overlay_DestroySurface()
   For $i = 0 To 8
      If $g_aSprite[$i] <> 0 Then
         _GDIPlus_ImageDispose($g_aSprite[$i])
         $g_aSprite[$i] = 0
      EndIf
   Next
   If $g_hBrushPile <> 0 Then
      _GDIPlus_BrushDispose($g_hBrushPile)
      $g_hBrushPile = 0
   EndIf
   If $g_hOverlay <> 0 Then
      GUIDelete($g_hOverlay)
      $g_hOverlay = 0
   EndIf
   _GDIPlus_Shutdown()
EndFunc