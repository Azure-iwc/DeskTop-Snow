#include-once
; ============================================================
;  Событие "Оттепель": сосульки, капли, ведро на колёсиках
; ============================================================

Global Const $MAX_ICE = 28
Global Const $MAX_DROP = 140

; сосулька: 0 x, 1 len, 2 w, 3 state(0нет/1висит/2падает/3лежит), 4 y, 5 vy, 6 drip
Global $g_aIce[$MAX_ICE][7]
Global $g_aDrop[$MAX_DROP][4]

Global $g_iThawPhase = 0
Global $g_bSnowPaused = False
Global $g_hThawTimer = TimerInit()
Global $g_rThawNext = 240000
Global $g_rThawDur = 60000
Global $g_rIceBaseY = 0

Global $g_rBucketX = 100.0
Global $g_rBucketTarget = 100.0
Global $g_hBucketTimer = TimerInit()
Global $g_iCaught = 0

Global $g_bIceHits = True
Global $g_aIceHits[$MAX_WIN]
Global $g_aIceHitsHwnd[$MAX_WIN]

Global $g_hBrIce = 0, $g_hBrIce2 = 0, $g_hBrWater = 0
Global $g_hBrBucket = 0, $g_hBrBucket2 = 0, $g_hBrTyre = 0

Func Thaw_Init()
   $g_hBrIce     = _GDIPlus_BrushCreateSolid(0xFFD8F0FF)
   $g_hBrIce2    = _GDIPlus_BrushCreateSolid(0xFFBFE4F7)
   $g_hBrWater   = _GDIPlus_BrushCreateSolid(0xFF6FC4F0)
   $g_hBrBucket  = _GDIPlus_BrushCreateSolid(0xFF9AA4AD)
   $g_hBrBucket2 = _GDIPlus_BrushCreateSolid(0xFF6E7780)
   $g_hBrTyre    = _GDIPlus_BrushCreateSolid(0xFF222222)
   For $i = 0 To $MAX_ICE - 1
      $g_aIce[$i][3] = 0
   Next
   For $i = 0 To $MAX_DROP - 1
      $g_aDrop[$i][3] = 0
   Next
   Thaw_ResetHits()
   $g_bIceHits = (IniRead($g_sIniFile, "General", "IceHits", "1") = "1")
   $g_iThawPhase = 0
   $g_bSnowPaused = False
   $g_hThawTimer = TimerInit()
   $g_rThawNext = 180000 + Random() * 240000
EndFunc

Func Thaw_ResetHits()
   For $i = 0 To $MAX_WIN - 1
      $g_aIceHits[$i] = 0
      $g_aIceHitsHwnd[$i] = 0
   Next
EndFunc

Func Thaw_ToggleHits()
   $g_bIceHits = Not $g_bIceHits
   IniWrite($g_sIniFile, "General", "IceHits", _B2I($g_bIceHits))
EndFunc

Func Thaw_Shutdown()
   If $g_hBrIce <> 0 Then _GDIPlus_BrushDispose($g_hBrIce)
   If $g_hBrIce2 <> 0 Then _GDIPlus_BrushDispose($g_hBrIce2)
   If $g_hBrWater <> 0 Then _GDIPlus_BrushDispose($g_hBrWater)
   If $g_hBrBucket <> 0 Then _GDIPlus_BrushDispose($g_hBrBucket)
   If $g_hBrBucket2 <> 0 Then _GDIPlus_BrushDispose($g_hBrBucket2)
   If $g_hBrTyre <> 0 Then _GDIPlus_BrushDispose($g_hBrTyre)
   $g_hBrIce = 0
   $g_hBrIce2 = 0
   $g_hBrWater = 0
   $g_hBrBucket = 0
   $g_hBrBucket2 = 0
   $g_hBrTyre = 0
EndFunc

Func _ThawTri($x1, $y1, $x2, $y2, $x3, $y3, $brush)
   Local $p[4][2]
   $p[0][0] = 3
   $p[1][0] = $x1
   $p[1][1] = $y1
   $p[2][0] = $x2
   $p[2][1] = $y2
   $p[3][0] = $x3
   $p[3][1] = $y3
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $p, $brush)
EndFunc

Func _ThawBaseY()
   Local $s = _CleanerFindTaskbar()
   Local $y = $g_VH
   If $s >= 0 Then $y = $g_aWin[$s][$W_T]
   If $y < 60 Then $y = $g_VH
   Return $y
EndFunc

Func Thaw_HasDebris()
   For $i = 0 To $MAX_ICE - 1
      If $g_aIce[$i][3] = 3 Then Return True
   Next
   Return False
EndFunc

Func _ThawSpawnDrop($x, $y)
   For $i = 0 To $MAX_DROP - 1
      If $g_aDrop[$i][3] = 0 Then
         $g_aDrop[$i][0] = $x
         $g_aDrop[$i][1] = $y
         $g_aDrop[$i][2] = 20 + Random() * 30
         $g_aDrop[$i][3] = 1
         Return
      EndIf
   Next
EndFunc

Func _ThawRandomIceX()
   For $k = 1 To 12
      Local $i = Random(0, $MAX_ICE - 1, 1)
      If $g_aIce[$i][3] = 1 Then Return $g_aIce[$i][0]
   Next
   Return Random() * $g_VW
EndFunc

; попадание сосульки в окно
Func _ThawHitWindow($k, $x, $y)
   Local $h = $g_aWin[$k][$W_HWND]
   For $j = 1 To 4
      Engine_SpawnChunk($x, $y - 6, (Random() - 0.5) * 200, -50 - Random() * 70)
   Next
   ; свои окна и безымянные не трогаем
   If _GetClass($h) = "AutoIt v3 GUI" Then Return
   If WinGetTitle($h) = "" Then Return

   If $g_aIceHitsHwnd[$k] <> $h Then
      $g_aIceHitsHwnd[$k] = $h
      $g_aIceHits[$k] = 0
   EndIf
   $g_aIceHits[$k] += 1

   WinTrack_ShedAll($k)

   If $g_aIceHits[$k] >= 5 Then
      WinClose($h)
   Else
      WinSetState($h, "", @SW_MINIMIZE)
   EndIf
EndFunc

Func Thaw_Start()
   If $g_iThawPhase = 1 Then Return
   $g_rIceBaseY = _ThawBaseY()
   Thaw_ResetHits()
   For $i = 0 To $MAX_ICE - 1
      $g_aIce[$i][3] = 0
   Next
   Local $n = 14 + Random(0, 10, 1)
   If $n > $MAX_ICE Then $n = $MAX_ICE
   For $i = 0 To $n - 1
      $g_aIce[$i][0] = ($i + 0.5) * ($g_VW / $n) + (Random() - 0.5) * 18
      $g_aIce[$i][1] = 22 + Random() * 40
      $g_aIce[$i][2] = 7 + Random() * 8
      $g_aIce[$i][3] = 1
      $g_aIce[$i][4] = 0
      $g_aIce[$i][5] = 0
      $g_aIce[$i][6] = Random() * 2.0
   Next
   For $i = 0 To $MAX_DROP - 1
      $g_aDrop[$i][3] = 0
   Next
   $g_bSnowPaused = True
   $g_iCount = 0
   $g_rBucketX = Random() * $g_VW
   $g_rBucketTarget = $g_rBucketX
   $g_hBucketTimer = TimerInit()
   $g_iCaught = 0
   $g_rThawDur = 45000 + Random() * 35000
   $g_iThawPhase = 1
   $g_hThawTimer = TimerInit()
EndFunc

Func Thaw_Stop()
   If $g_iThawPhase <> 1 Then Return
   $g_iThawPhase = 2
   $g_bSnowPaused = False
   $g_hThawTimer = TimerInit()
EndFunc

Func Thaw_DropIce()
   Local $any = False
   For $i = 0 To $MAX_ICE - 1
      If $g_aIce[$i][3] = 1 Then
         $g_aIce[$i][3] = 2
         $g_aIce[$i][4] = 0
         $g_aIce[$i][5] = 0
         $any = True
      EndIf
   Next
   $g_bSnowPaused = False
   If $any Then
      $g_iThawPhase = 3
   Else
      $g_iThawPhase = 0
      $g_hThawTimer = TimerInit()
      $g_rThawNext = 180000 + Random() * 240000
   EndIf
EndFunc

Func Thaw_Reset()
   For $i = 0 To $MAX_ICE - 1
      $g_aIce[$i][3] = 0
   Next
   For $i = 0 To $MAX_DROP - 1
      $g_aDrop[$i][3] = 0
   Next
   Thaw_ResetHits()
   $g_bSnowPaused = False
   $g_iThawPhase = 0
   $g_hThawTimer = TimerInit()
   $g_rThawNext = 180000 + Random() * 240000
EndFunc

Func Thaw_CallTractor()
   If $g_bCleanActive Then Return
   $g_iCleanLastType = 1
   _CleanerStart()
EndFunc

Func Thaw_CallBroom()
   If $g_bCleanActive Then Return
   If Thaw_HasDebris() Then
      Thaw_CallTractor()
      Return
   EndIf
   $g_iCleanLastType = 0
   _CleanerStart()
EndFunc

Func _ThawClearPassed($x, $dir)
   For $i = 0 To $MAX_ICE - 1
      If $g_aIce[$i][3] <> 3 Then ContinueLoop
      Local $ix = $g_aIce[$i][0]
      Local $pass = False
      If $dir = 1 Then
         If $ix < $x Then $pass = True
      Else
         If $ix > $x Then $pass = True
      EndIf
      If $pass Then
         $g_aIce[$i][3] = 0
         For $k = 1 To 2
            Engine_SpawnChunk($ix, $g_rIceBaseY - 6, $dir * (120 + Random() * 120), -40 - Random() * 60)
         Next
      EndIf
   Next
EndFunc

Func Thaw_Update($dt)
   If $g_iThawPhase = 1 Then $g_hCleanCooldown = TimerInit()

   Switch $g_iThawPhase
      Case 0
         If TimerDiff($g_hThawTimer) > $g_rThawNext Then Thaw_Start()

               For $i = 0 To $MAX_ICE - 1
            If $g_aIce[$i][3] <> 1 Then ContinueLoop
            ; сосульки не тают — только капают, длина сохраняется
            $g_aIce[$i][6] -= $dt
            If $g_aIce[$i][6] <= 0 Then
               $g_aIce[$i][6] = 0.6 + Random() * 1.8
               _ThawSpawnDrop($g_aIce[$i][0], $g_aIce[$i][1])
            EndIf
         Next

         If TimerDiff($g_hBucketTimer) > 2200 Then
            $g_hBucketTimer = TimerInit()
            $g_rBucketTarget = _ThawRandomIceX()
         EndIf
         Local $d = $g_rBucketTarget - $g_rBucketX
         If Abs($d) > 3 Then
            Local $step = 170 * $dt
            If Abs($d) < $step Then
               $g_rBucketX = $g_rBucketTarget
            Else
               If $d > 0 Then
                  $g_rBucketX += $step
               Else
                  $g_rBucketX -= $step
               EndIf
            EndIf
         EndIf

         If TimerDiff($g_hThawTimer) > $g_rThawDur Then Thaw_Stop()

      Case 2
         If TimerDiff($g_hThawTimer) > 120000 Then Thaw_DropIce()

      Case 3
         Local $any = False
         For $i = 0 To $MAX_ICE - 1
            Local $st = $g_aIce[$i][3]
            If $st = 0 Then ContinueLoop
            $any = True
            If $st = 2 Then
               $g_aIce[$i][5] += 520 * $dt
               $g_aIce[$i][4] += $g_aIce[$i][5] * $dt
               Local $tip = $g_aIce[$i][4] + $g_aIce[$i][1]
               Local $prevTip = $tip - $g_aIce[$i][5] * $dt
               Local $hitWin = False

               If $g_bIceHits Then
                  For $k = 0 To $MAX_WIN - 1
                     If $g_aWin[$k][$W_HWND] = 0 Then ContinueLoop
                     Local $wt = $g_aWin[$k][$W_T]
                     If $wt < 2 Then ContinueLoop
                     If $wt >= $g_VH - 80 Then ContinueLoop   ; панель задач защищена
                     If $prevTip > $wt Then ContinueLoop
                     If $tip < $wt Then ContinueLoop
                     Local $wl = $g_aWin[$k][$W_L]
                     If $g_aIce[$i][0] < $wl Then ContinueLoop
                     If $g_aIce[$i][0] > $wl + $g_aWin[$k][$W_W] Then ContinueLoop
                     _ThawHitWindow($k, $g_aIce[$i][0], $wt)
                     $g_aIce[$i][3] = 0
                     $hitWin = True
                     ExitLoop
                  Next
               EndIf

               If Not $hitWin Then
                  If $tip >= $g_rIceBaseY Then
                     $g_aIce[$i][3] = 3
                     $g_aIce[$i][4] = $g_rIceBaseY
                     For $k = 1 To 3
                        Engine_SpawnChunk($g_aIce[$i][0], $g_rIceBaseY - 6, _
                              (Random() - 0.5) * 160, -40 - Random() * 60)
                     Next
                  EndIf
               EndIf
            EndIf
         Next
         If Not $any Then
            $g_iThawPhase = 0
            $g_hThawTimer = TimerInit()
            $g_rThawNext = 180000 + Random() * 240000
         EndIf
   EndSwitch

   For $i = 0 To $MAX_DROP - 1
      If $g_aDrop[$i][3] = 0 Then ContinueLoop
      $g_aDrop[$i][2] += 420 * $dt
      $g_aDrop[$i][1] += $g_aDrop[$i][2] * $dt
      If $g_iThawPhase = 1 Then
         If Abs($g_aDrop[$i][0] - $g_rBucketX) < 20 Then
            If $g_aDrop[$i][1] >= $g_rIceBaseY - 24 And $g_aDrop[$i][1] <= $g_rIceBaseY - 4 Then
               $g_aDrop[$i][3] = 0
               $g_iCaught += 1
               ContinueLoop
            EndIf
         EndIf
      EndIf
      If $g_aDrop[$i][1] >= $g_rIceBaseY Then $g_aDrop[$i][3] = 0
   Next

   If Thaw_HasDebris() Then
      If $g_bCleanActive Then
         If $g_iCleanType <> 0 Then $g_iCleanType = 0
         _ThawClearPassed($g_rCleanX, $g_iCleanDir)
      Else
         If TimerDiff($g_hCleanCooldown) > 5000 Then Thaw_CallTractor()
      EndIf
   EndIf
EndFunc

Func _ThawBucket($x, $y)
   Local $p[5][2]
   $p[0][0] = 4
   $p[1][0] = $x - 21
   $p[1][1] = $y - 26
   $p[2][0] = $x + 21
   $p[2][1] = $y - 26
   $p[3][0] = $x + 15
   $p[3][1] = $y - 6
   $p[4][0] = $x - 15
   $p[4][1] = $y - 6
   _GDIPlus_GraphicsFillPolygon($g_hGraphics, $p, $g_hBrBucket)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $x - 19, $y - 29, 38, 7, $g_hBrBucket2)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $x - 15, $y - 27, 30, 4, $g_hBrWater)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $x - 14, $y - 8, 9, 9, $g_hBrTyre)
   _GDIPlus_GraphicsFillEllipse($g_hGraphics, $x + 5, $y - 8, 9, 9, $g_hBrTyre)
EndFunc

Func Thaw_Render()
   If $g_iThawPhase = 0 Then Return
   For $i = 0 To $MAX_ICE - 1
      Local $st = $g_aIce[$i][3]
      If $st = 0 Then ContinueLoop
      Local $x = $g_aIce[$i][0]
      Local $w = $g_aIce[$i][2]
      Local $l = $g_aIce[$i][1]
      If $st = 1 Then
         _ThawTri($x - $w / 2, 0, $x + $w / 2, 0, $x, $l, $g_hBrIce)
      ElseIf $st = 2 Then
         Local $y = $g_aIce[$i][4]
         _ThawTri($x - $w / 2, $y, $x + $w / 2, $y, $x, $y + $l, $g_hBrIce)
      Else
         Local $yb = $g_aIce[$i][4]
         _ThawTri($x - $l / 2, $yb, $x + $l / 2, $yb, $x, $yb - $w, $g_hBrIce2)
      EndIf
   Next
   For $i = 0 To $MAX_DROP - 1
      If $g_aDrop[$i][3] = 0 Then ContinueLoop
      _GDIPlus_GraphicsFillEllipse($g_hGraphics, $g_aDrop[$i][0] - 1.5, $g_aDrop[$i][1] - 3, 3, 6, $g_hBrWater)
   Next
   If $g_iThawPhase = 1 Then _ThawBucket($g_rBucketX, $g_rIceBaseY)
EndFunc