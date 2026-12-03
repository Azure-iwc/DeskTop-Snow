#include-once

Global Const $MAX_WIN      = 24
Global Const $MAX_COLS     = 640
Global Const $COL_W        = 8.0
Global Const $WIN_PILE_MAX = 16.0
Global Const $SHAKE_SPEED  = 550.0

Global Const $W_HWND = 0, $W_L = 1, $W_T = 2, $W_W = 3, $W_H = 4, _
      $W_PL = 5, $W_PT = 6, $W_PW = 7, $W_COLS = 8, $W_CW = 9, _
      $W_ACT = 10, $W_VX = 11, $W_VY = 12, $W_FIELDS = 13

Global $g_aWin[$MAX_WIN][$W_FIELDS]
Global $g_aPile[$MAX_WIN][$MAX_COLS]

Func WinTrack_Init()
   For $s = 0 To $MAX_WIN - 1
      $g_aWin[$s][$W_HWND] = 0
      $g_aWin[$s][$W_ACT] = 0
      $g_aWin[$s][$W_COLS] = 1
      $g_aWin[$s][$W_CW] = $COL_W
   Next
EndFunc

Func _GetClass($hWnd)
   Local $t = DllStructCreate("wchar[128]")
   DllCall("user32.dll", "int", "GetClassNameW", "hwnd", $hWnd, "struct*", $t, "int", 128)
   If @error Then Return ""
   Return DllStructGetData($t, 1)
EndFunc

Func _IsCloaked($hWnd)
   Local $t = DllStructCreate("dword")
   DllCall("dwmapi.dll", "long", "DwmGetWindowAttribute", "hwnd", $hWnd, "dword", 14, "struct*", $t, "dword", 4)
   If @error Then Return False
   Return (DllStructGetData($t, 1) <> 0)
EndFunc

Func _GetRect($hWnd)
   Local $tR = DllStructCreate("long;long;long;long")
   Local $a = DllCall("dwmapi.dll", "long", "DwmGetWindowAttribute", "hwnd", $hWnd, "dword", 9, "struct*", $tR, "dword", 16)
   If Not @error And $a[0] = 0 Then
      Local $l = DllStructGetData($tR, 1), $t = DllStructGetData($tR, 2)
      Local $r = DllStructGetData($tR, 3), $b = DllStructGetData($tR, 4)
      If $r > $l And $b > $t Then
         Local $aOut[4] = [$l, $t, $r - $l, $b - $t]
         Return $aOut
      EndIf
   EndIf
   Local $aP = WinGetPos($hWnd)
   If @error Then Return 0
   Return $aP
EndFunc

Func _WinSetCols($s, $w)
   Local $cols = Int($w / $COL_W) + 1
   If $cols > $MAX_COLS Then $cols = $MAX_COLS
   If $cols < 1 Then $cols = 1
   Local $old = $g_aWin[$s][$W_COLS]
   $g_aWin[$s][$W_COLS] = $cols
   $g_aWin[$s][$W_CW] = $w / $cols
   If $old > $cols Then
      For $c = $cols To $old - 1
         $g_aPile[$s][$c] = 0
      Next
   EndIf
EndFunc

Func _WinInitSlot($s, $hWnd, $aR)
   $g_aWin[$s][$W_HWND] = $hWnd
   $g_aWin[$s][$W_L] = $aR[0]
   $g_aWin[$s][$W_T] = $aR[1]
   $g_aWin[$s][$W_W] = $aR[2]
   $g_aWin[$s][$W_H] = $aR[3]
   $g_aWin[$s][$W_PL] = $aR[0]
   $g_aWin[$s][$W_PT] = $aR[1]
   $g_aWin[$s][$W_PW] = $aR[2]
   $g_aWin[$s][$W_VX] = 0
   $g_aWin[$s][$W_VY] = 0
   $g_aWin[$s][$W_ACT] = 0
   For $c = 0 To $MAX_COLS - 1
      $g_aPile[$s][$c] = 0
   Next
   _WinSetCols($s, $aR[2])
EndFunc

Func WinTrack_Enumerate()
   Local $aList = WinList()
   Local $aSeen[$MAX_WIN]
   For $i = 1 To $aList[0][0]
      Local $hWnd = $aList[$i][1]
      If $hWnd = $g_hOverlay Then ContinueLoop
      Local $iState = WinGetState($hWnd)
      If @error Then ContinueLoop
      If Not BitAND($iState, 2) Then ContinueLoop
      If BitAND($iState, 16) Then ContinueLoop
      Local $sClass = _GetClass($hWnd)
      If $sClass = "Progman" Or $sClass = "WorkerW" Then ContinueLoop
      If _IsCloaked($hWnd) Then ContinueLoop
      Local $aR = _GetRect($hWnd)
      If Not IsArray($aR) Then ContinueLoop
      Local $L = $aR[0] - $g_VX
      Local $T = $aR[1] - $g_VY
      If $aR[2] < 60 Or $aR[3] < 24 Then ContinueLoop
      If $T < 2 Or $T > $g_VH - 8 Then ContinueLoop
      If $L > $g_VW - 20 Or $L + $aR[2] < 20 Then ContinueLoop

      Local $slot = -1, $free = -1
      For $s = 0 To $MAX_WIN - 1
         If $g_aWin[$s][$W_HWND] = $hWnd Then
            $slot = $s
            ExitLoop
         EndIf
         If $free = -1 And $g_aWin[$s][$W_HWND] = 0 Then $free = $s
      Next
      If $slot = -1 Then
         If $free = -1 Then ContinueLoop
         $slot = $free
         Local $aLocal[4] = [$L, $T, $aR[2], $aR[3]]
         _WinInitSlot($slot, $hWnd, $aLocal)
      EndIf
      $aSeen[$slot] = 1
   Next
   For $s = 0 To $MAX_WIN - 1
      If $g_aWin[$s][$W_HWND] <> 0 And $aSeen[$s] <> 1 Then
         WinTrack_ShedAll($s)
         $g_aWin[$s][$W_HWND] = 0
      EndIf
   Next
EndFunc

Func WinTrack_Update($dt)
   For $s = 0 To $MAX_WIN - 1
      If $g_aWin[$s][$W_HWND] = 0 Then ContinueLoop
      ; свернули/закрыли/скрыли — снег сразу осыпается
      Local $iState = WinGetState($g_aWin[$s][$W_HWND])
      If @error Or Not BitAND($iState, 2) Or BitAND($iState, 16) Then
         WinTrack_ShedAll($s)
         $g_aWin[$s][$W_HWND] = 0
         ContinueLoop
      EndIf
      Local $aR = _GetRect($g_aWin[$s][$W_HWND])
      If Not IsArray($aR) Then ContinueLoop
      Local $L = $aR[0] - $g_VX
      Local $T = $aR[1] - $g_VY
      Local $W = $aR[2]
      Local $dx = $L - $g_aWin[$s][$W_PL]
      Local $dy = $T - $g_aWin[$s][$W_PT]
      $g_aWin[$s][$W_VX] = $dx / $dt
      $g_aWin[$s][$W_VY] = $dy / $dt
      $g_aWin[$s][$W_L] = $L
      $g_aWin[$s][$W_T] = $T
      $g_aWin[$s][$W_W] = $W
      $g_aWin[$s][$W_H] = $aR[3]
      If Abs($W - $g_aWin[$s][$W_PW]) > 1 Then _WinSetCols($s, $W)
      $g_aWin[$s][$W_PW] = $W
      $g_aWin[$s][$W_PL] = $L
      $g_aWin[$s][$W_PT] = $T

      If $g_bPiles And $g_aWin[$s][$W_ACT] Then
         Local $v = Sqrt($dx * $dx + $dy * $dy) / $dt
         If $v > $SHAKE_SPEED Then
            Local $p = ($v - $SHAKE_SPEED) / 1500.0
            $p *= $dt * 30.0
            If $p > 1 Then $p = 1
            WinTrack_Shed($s, $p)
         EndIf
      EndIf
   Next
EndFunc

Func WinTrack_Shed($s, $p)
   Local $cols = $g_aWin[$s][$W_COLS]
   Local $cw = $g_aWin[$s][$W_CW]
   Local $L = $g_aWin[$s][$W_L]
   Local $T = $g_aWin[$s][$W_T]
   Local $vx = $g_aWin[$s][$W_VX] * 0.25
   Local $iSpawned = 0
   For $c = 0 To $cols - 1
      Local $h = $g_aPile[$s][$c]
      If $h > 0.2 Then
         $g_aPile[$s][$c] = $h * (1.0 - $p)
         If $iSpawned < 40 And Mod($c, 2) = 0 And Random() < 0.55 Then
            Engine_SpawnChunk($L + ($c + 0.5) * $cw, $T - $h, _
                  $vx + (Random() - 0.5) * 60.0, 40.0 + Random() * 120.0)
            $iSpawned += 1
         EndIf
      EndIf
   Next
EndFunc

Func WinTrack_ShedAll($s)
   If $g_aWin[$s][$W_ACT] Then WinTrack_Shed($s, 1.0)
   For $c = 0 To $g_aWin[$s][$W_COLS] - 1
      $g_aPile[$s][$c] = 0
   Next
   $g_aWin[$s][$W_ACT] = 0
EndFunc
; Активное окно развёрнуто на весь экран? (для авто-паузы снега)
Func WinTrack_IsFullscreenForeground()
   Local $a = DllCall("user32.dll", "hwnd", "GetForegroundWindow")
   Local $hFg = $a[0]
   If $hFg = 0 Or $hFg = $g_hOverlay Then Return False
   Local $sClass = _GetClass($hFg)
   If $sClass = "Progman" Or $sClass = "WorkerW" Then Return False
   Local $iState = WinGetState($hFg)
   If @error Then Return False
   If BitAND($iState, 16) Then Return False          ; свёрнутое — не пауза
   If BitAND($iState, 32) Then Return True           ; максимизировано
   Local $aR = _GetRect($hFg)
   If Not IsArray($aR) Then Return False
   If $aR[2] >= $g_VW - 8 And $aR[3] >= $g_VH - 8 Then Return True  ; borderless fullscreen
   Return False
EndFunc