#include-once
#include <WindowsConstants.au3>

Global $g_bCleanActive = False
Global $g_rCleanX = 0.0
Global $g_iCleanDir = 1
Global $g_iCleanType = 0
Global $g_iCleanLastType = 1
Global $g_rCleanSpeed = 240.0
Global $g_rCleanBaseY = 0.0
Global $g_iCleanSlot = -1
Global $g_hCleanCooldown = TimerInit()
Global $g_hSayGui = 0
Global $g_hSayTimer = 0
Global $g_hSayMoveTimer = TimerInit()

Global $g_hBrBody = 0, $g_hBrCab = 0, $g_hBrWin = 0, $g_hBrWheel = 0
Global $g_hBrHub = 0, $g_hBrBlade = 0, $g_hBrBristle = 0, $g_hBrSnow = 0
Global $g_hBrHandle = 0

Global Const $g_aCleanPhrases[3] = [ _
      "Запарил уже этот снег", _
      "Понаставили тут своих ярлыков|не пройти не проехать", _
      "Когда уже весна"]

Func Cleaner_Init()
   $g_hBrBody    = _GDIPlus_BrushCreateSolid(0xFFD0342C)
   $g_hBrCab     = _GDIPlus_BrushCreateSolid(0xFFB02A22)
   $g_hBrWin     = _GDIPlus_BrushCreateSolid(0xFFCFE8FF)
   $g_hBrWheel   = _GDIPlus_BrushCreateSolid(0xFF222222)
   $g_hBrHub     = _GDIPlus_BrushCreateSolid(0xFF999999)
   $g_hBrBlade   = _GDIPlus_BrushCreateSolid(0xFFCCCCCC)
   $g_hBrBristle = _GDIPlus_BrushCreateSolid(0xFFE0A030)
   $g_hBrSnow    = _GDIPlus_BrushCreateSolid(0xFFFFFFFF)
   $g_hBrHandle  = _GDIPlus_BrushCreateSolid(0xFF8B5A2B)
EndFunc

Func Cleaner_Shutdown()
   _SayHide()
   If $g_hBrBody <> 0 Then _GDIPlus_BrushDispose($g_hBrBody)
   If $g_hBrCab <> 0 Then _GDIPlus_BrushDispose($g_hBrCab)
   If $g_hBrWin <> 0 Then _GDIPlus_BrushDispose($g_hBrWin)
   If $g_hBrWheel <> 0 Then _GDIPlus_BrushDispose($g_hBrWheel)
   If $g_hBrHub <> 0 Then _GDIPlus_BrushDispose($g_hBrHub)
   If $g_hBrBlade <> 0 Then _GDIPlus_BrushDispose($g_hBrBlade)
   If $g_hBrBristle <> 0 Then _GDIPlus_BrushDispose($g_hBrBristle)
   If $g_hBrSnow <> 0 Then _GDIPlus_BrushDispose($g_hBrSnow)
   If $g_hBrHandle <> 0 Then _GDIPlus_BrushDispose($g_hBrHandle)
   $g_hBrBody = 0
   $g_hBrCab = 0
   $g_hBrWin = 0
   $g_hBrWheel = 0
   $g_hBrHub = 0
   $g_hBrBlade = 0
   $g_hBrBristle = 0
   $g_hBrSnow = 0
   $g_hBrHandle = 0
EndFunc

Func _ClRect($x, $y, $w, $h, $brush)
   If $w <= 0 Or $h <= 0 Then Return
   Local $p[5][2]
   $p[0][0] = 4
   $p[1][0] = $x
   $p[1][1] = $y
   $p[2][0] = $x + $w
   $p[2][1] = $y
   $p[3][0] = $x + $w
   $p[3][1] = $y + $h
   $p[4][0] = $x
   $p[4][1] = $y + $h
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $p, $brush)
EndFunc

Func _ClRectBack($X, $Y, $m, $a, $b, $top, $h, $brush)
   Local $x1 = $X - $m * $a
   Local $x2 = $X - $m * $b
   Local $left = _MinF($x1, $x2)
   _ClRect($left, $Y - $top, $b - $a, $h, $brush)
EndFunc

; ---- окошко реплики (не блокирует анимацию, само гаснет через 5 сек) ----
Func _SayShow($sText)
   _SayHide()
   $g_hSayGui = GUICreate("Тракторист", 280, 70, 100, 100, $WS_POPUP, _
         BitOR($WS_EX_TOPMOST, $WS_EX_TOOLWINDOW, $WS_EX_NOACTIVATE))
   GUISetBkColor(0xFFFFE1, $g_hSayGui)
   Local $lbl = GUICtrlCreateLabel($sText, 10, 8, 260, 54)
   GUICtrlSetBkColor($lbl, 0xFFFFE1)
   GUISetState(@SW_SHOWNOACTIVATE, $g_hSayGui)
   $g_hSayTimer = TimerInit()
   $g_hSayMoveTimer = TimerInit()
   _SayMove()
EndFunc

Func _SayMove()
   If $g_hSayGui = 0 Then Return
   Local $x = $g_rCleanX - $g_iCleanDir * 30 - 140 + $g_VX
   Local $y = $g_rCleanBaseY - 95 + $g_VY
   If $x < 8 Then $x = 8
   If $x > $g_VW - 288 Then $x = $g_VW - 288
   If $y < 8 Then $y = 8
   WinMove($g_hSayGui, "", Int($x), Int($y))
EndFunc

Func _SayHide()
   If $g_hSayGui <> 0 Then
      GUIDelete($g_hSayGui)
      $g_hSayGui = 0
   EndIf
EndFunc

Func _CleanerFindTaskbar()
   Local $best = -1
   Local $bestW = 0
   For $s = 0 To $MAX_WIN - 1
      If $g_aWin[$s][$W_HWND] = 0 Then ContinueLoop
      If $g_aWin[$s][$W_T] >= $g_VH - 80 Then
         If $g_aWin[$s][$W_W] > $bestW Then
            $bestW = $g_aWin[$s][$W_W]
            $best = $s
         EndIf
      EndIf
   Next
   Return $best
EndFunc

Func _CleanerSlotValid()
   If $g_iCleanSlot < 0 Then Return False
   If $g_iCleanSlot >= $MAX_WIN Then Return False
   If $g_aWin[$g_iCleanSlot][$W_HWND] = 0 Then Return False
   If $g_aWin[$g_iCleanSlot][$W_COLS] < 1 Then Return False
   Return True
EndFunc

Func _CleanerStart()
   $g_iCleanSlot = _CleanerFindTaskbar()
   $g_rCleanBaseY = $g_VH
   If _CleanerSlotValid() Then $g_rCleanBaseY = $g_aWin[$g_iCleanSlot][$W_T]
   If $g_rCleanBaseY < 40 Then $g_rCleanBaseY = $g_VH

   $g_iCleanDir = 1
   If Random() < 0.5 Then $g_iCleanDir = -1

   ; чередуем: трактор -> метла -> трактор ...
   $g_iCleanType = 1 - $g_iCleanLastType
   $g_iCleanLastType = $g_iCleanType

   If $g_iCleanType = 0 Then
      Local $idx = Random(0, UBound($g_aCleanPhrases) - 1, 1)
      _SayShow("*" & StringReplace($g_aCleanPhrases[$idx], "|", @CRLF) & "*")
   Else
      _SayHide()
   EndIf

   If $g_iCleanDir = 1 Then
      $g_rCleanX = -80
   Else
      $g_rCleanX = $g_VW + 80
   EndIf
   $g_bCleanActive = True
EndFunc

; ручной вызов из трея
Func Cleaner_Force()
   If $g_bCleanActive Then Return
   _CleanerStart()
EndFunc

Func _CleanerClearPassed()
   For $c = 0 To $g_iGroundCols - 1
      Local $gx = ($c + 0.5) * $g_rGroundCW
      If $g_iCleanDir = 1 Then
         If $gx < $g_rCleanX Then $g_aGround[$c] = 0
      Else
         If $gx > $g_rCleanX Then $g_aGround[$c] = 0
      EndIf
   Next
   If _CleanerSlotValid() Then
      Local $L = $g_aWin[$g_iCleanSlot][$W_L]
      Local $cw = $g_aWin[$g_iCleanSlot][$W_CW]
      Local $cols = $g_aWin[$g_iCleanSlot][$W_COLS]
      For $c = 0 To $cols - 1
         Local $wx = $L + ($c + 0.5) * $cw
         If $g_iCleanDir = 1 Then
            If $wx < $g_rCleanX Then $g_aPile[$g_iCleanSlot][$c] = 0
         Else
            If $wx > $g_rCleanX Then $g_aPile[$g_iCleanSlot][$c] = 0
         EndIf
      Next
   Else
      $g_iCleanSlot = -1
   EndIf
EndFunc

Func _CleanerFinish()
   $g_bCleanActive = False
   $g_hCleanCooldown = TimerInit()
   _SayHide()
   For $c = 0 To $g_iGroundCols - 1
      $g_aGround[$c] = 0
   Next
   $g_bGroundAct = False
   If _CleanerSlotValid() Then
      Local $cols = $g_aWin[$g_iCleanSlot][$W_COLS]
      For $c = 0 To $cols - 1
         $g_aPile[$g_iCleanSlot][$c] = 0
      Next
      $g_aWin[$g_iCleanSlot][$W_ACT] = 0
   EndIf
   $g_iCleanSlot = -1
EndFunc

Func Cleaner_Update($dt)
   If $g_bCleanActive Then
      $g_rCleanX += $g_iCleanDir * $g_rCleanSpeed * $dt
      _CleanerClearPassed()
      If Random() < 0.4 Then
         Engine_SpawnChunk($g_rCleanX, $g_rCleanBaseY - 8, _
               $g_iCleanDir * (130 + Random() * 130), -30 - Random() * 50)
      EndIf

      ; реплика тракториста: едет вместе и гаснет через 5 сек
      If $g_iCleanType = 0 And $g_hSayGui <> 0 Then
         If TimerDiff($g_hSayTimer) > 5000 Then
            _SayHide()
         ElseIf TimerDiff($g_hSayMoveTimer) > 150 Then
            $g_hSayMoveTimer = TimerInit()
            _SayMove()
         EndIf
      EndIf

      If $g_iCleanDir = 1 Then
         If $g_rCleanX > $g_VW + 90 Then _CleanerFinish()
      Else
         If $g_rCleanX < -90 Then _CleanerFinish()
      EndIf
      Return
   EndIf

   If TimerDiff($g_hCleanCooldown) < 5000 Then Return

   Local $sum = 0
   Local $mx = 0
   For $c = 0 To $g_iGroundCols - 1
      Local $h = $g_aGround[$c]
      $sum += $h
      If $h > $mx Then $mx = $h
   Next
   Local $avg = 0
   If $g_iGroundCols > 0 Then $avg = ($sum / $g_iGroundCols) / $GROUND_MAX
   Local $mxf = $mx / $GROUND_MAX
   Local $go = False
   If $avg >= 0.5 Then $go = True
   If $mxf >= 0.95 Then $go = True

   Local $slot = _CleanerFindTaskbar()
   If $slot >= 0 Then
      Local $cols = $g_aWin[$slot][$W_COLS]
      If $cols > 0 Then
         Local $s2 = 0
         Local $m2 = 0
         For $c = 0 To $cols - 1
            Local $h2 = $g_aPile[$slot][$c]
            $s2 += $h2
            If $h2 > $m2 Then $m2 = $h2
         Next
         Local $avg2 = ($s2 / $cols) / $WIN_PILE_MAX
         Local $mxf2 = $m2 / $WIN_PILE_MAX
         If $avg2 >= 0.5 Then $go = True
         If $mxf2 >= 0.95 Then $go = True
      EndIf
   EndIf

   If Not $go Then Return
   Local $chance = 0.015
   If $mxf >= 0.99 Or $slot >= 0 Then $chance = 0.05
   If Random() < $chance Then _CleanerStart()
EndFunc

Func Cleaner_Render()
   If Not $g_bCleanActive Then Return
   Local $m = $g_iCleanDir
   Local $X = $g_rCleanX
   Local $Y = $g_rCleanBaseY
   If $Y < 40 Then $Y = $g_VH

   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $X - 9, $Y - 14, 18, 14, $g_hBrSnow)
   If $g_iCleanType = 0 Then
      _CleanerTractor($X, $Y, $m)
   Else
      _CleanerBroom($X, $Y, $m)
   EndIf
EndFunc

Func _CleanerTractor($X, $Y, $m)
   Local $b[5][2]
   $b[0][0] = 4
   $b[1][0] = $X
   $b[1][1] = $Y
   $b[2][0] = $X - $m * 7
   $b[2][1] = $Y - 18
   $b[3][0] = $X - $m * 12
   $b[3][1] = $Y - 16
   $b[4][0] = $X - $m * 5
   $b[4][1] = $Y
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $b, $g_hBrBlade)

   _ClRectBack($X, $Y, $m, 12, 50, 22, 15, $g_hBrBody)
   _ClRectBack($X, $Y, $m, 31, 48, 35, 13, $g_hBrCab)
   _ClRectBack($X, $Y, $m, 34, 45, 32, 8, $g_hBrWin)

   Local $rx = $X - $m * 42
   Local $fx = $X - $m * 17
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $rx - 10, $Y - 19, 20, 20, $g_hBrWheel)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $rx - 4, $Y - 13, 8, 8, $g_hBrHub)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $fx - 7, $Y - 13, 14, 14, $g_hBrWheel)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $fx - 3, $Y - 9, 6, 6, $g_hBrHub)
EndFunc

Func _CleanerBroom($X, $Y, $m)
   Local $h[5][2]
   $h[0][0] = 4
   $h[1][0] = $X - $m * 46
   $h[1][1] = $Y - 44
   $h[2][0] = $X - $m * 42
   $h[2][1] = $Y - 47
   $h[3][0] = $X - $m * 6
   $h[3][1] = $Y - 13
   $h[4][0] = $X - $m * 10
   $h[4][1] = $Y - 10
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $h, $g_hBrHandle)

   Local $p[6][2]
   $p[0][0] = 5
   $p[1][0] = $X - $m * 9
   $p[1][1] = $Y - 14
   $p[2][0] = $X - $m * 2
   $p[2][1] = $Y - 9
   $p[3][0] = $X + $m * 2
   $p[3][1] = $Y
   $p[4][0] = $X - $m * 16
   $p[4][1] = $Y
   $p[5][0] = $X - $m * 14
   $p[5][1] = $Y - 9
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $p, $g_hBrBristle)
EndFunc