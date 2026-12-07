#include-once

Global Const $MAX_FLAKES = 1600
Global Const $GROUND_MAX = 28.0
Global Const $F_X = 0, $F_Y = 1, $F_VX = 2, $F_VY = 3, $F_TERM = 4, _
      $F_SPR = 5, $F_PH = 6, $F_AMP = 7, $F_SW = 8, $F_FIELDS = 9

Global $g_aFlake[$MAX_FLAKES][$F_FIELDS]
Global $g_iCount = 0
Global $g_aGround[$MAX_COLS]
Global $g_iGroundCols = 1
Global $g_rGroundCW = 8.0
Global $g_bGroundAct = False
Global $g_rWind = 0.0, $g_rWindTarget = 0.0
Global $g_hTimerWind = TimerInit()
Global $g_hTickRelax = TimerInit()

Func _MinF($a, $b)
   If $a < $b Then Return $a
   Return $b
EndFunc

Func Engine_Init()
   $g_iCount = 0
   $g_iGroundCols = Int($g_VW / $COL_W) + 1
   If $g_iGroundCols > $MAX_COLS Then $g_iGroundCols = $MAX_COLS
   $g_rGroundCW = $g_VW / $g_iGroundCols
   For $c = 0 To $MAX_COLS - 1
      $g_aGround[$c] = 0
   Next
   $g_bGroundAct = False
   Local $iTarget = $g_aIntensityCount[$g_iIntensity]
   For $i = 1 To $iTarget
      _SpawnFlake($g_iCount, True)
      $g_iCount += 1
   Next
   $g_rWind = 0
   Engine_RefreshWind()
EndFunc

Func Engine_RefreshWind()
   $g_rWindTarget = (Random() * 2.0 - 1.0) * $g_aWindPower[$g_iWind]
   $g_hTimerWind = TimerInit()
EndFunc

Func _SpawnFlake($i, $bAnywhere)
   Local $sz = Random(0, 2, 1)
   Local $op = Random(0, 2, 1)
   $g_aFlake[$i][$F_SPR] = $op * 3 + $sz
   Local $d = $g_aSprSize[$sz]
   $g_aFlake[$i][$F_X] = Random(0, $g_VW, 0)
   If $bAnywhere Then
      $g_aFlake[$i][$F_Y] = Random(-20, $g_VH, 0)
   Else
      $g_aFlake[$i][$F_Y] = -10 - Random(0, 60, 0)
   EndIf
   $g_aFlake[$i][$F_VX] = 0
   Local $term = 35 + $d * 9 + Random(0, 35, 0)
   $g_aFlake[$i][$F_TERM] = $term
   $g_aFlake[$i][$F_VY] = $term
   $g_aFlake[$i][$F_PH] = Random(0, 6.283, 0)
   $g_aFlake[$i][$F_AMP] = 8 + Random(0, 26, 0)
   $g_aFlake[$i][$F_SW] = 0.6 + Random(0, 1.6, 0)
EndFunc

Func Engine_SpawnChunk($x, $y, $vx, $vy)
   If $g_iCount >= $MAX_FLAKES Then Return
   Local $i = $g_iCount
   $g_iCount += 1
   $g_aFlake[$i][$F_SPR] = Random(1, 2, 1) * 3 + 2
   $g_aFlake[$i][$F_X] = $x
   $g_aFlake[$i][$F_Y] = $y
   $g_aFlake[$i][$F_VX] = $vx
   $g_aFlake[$i][$F_VY] = $vy
   $g_aFlake[$i][$F_TERM] = 55 + Random(0, 50, 0)
   $g_aFlake[$i][$F_PH] = Random(0, 6.283, 0)
   $g_aFlake[$i][$F_AMP] = 5 + Random(0, 15, 0)
   $g_aFlake[$i][$F_SW] = 1.0
EndFunc

Func Engine_Update($dt)
   If TimerDiff($g_hTimerWind) > 6000 Then Engine_RefreshWind()
   $g_rWind += ($g_rWindTarget - $g_rWind) * _MinF(1.0, $dt * 0.5)

   Local $iTarget = $g_aIntensityCount[$g_iIntensity]
   Local $iAdded = 0
   While $g_iCount < $iTarget And $iAdded < 40
      _SpawnFlake($g_iCount, False)
      $g_iCount += 1
      $iAdded += 1
   WEnd

   Local $i = 0
   While $i < $g_iCount
      Local $iSpr = $g_aFlake[$i][$F_SPR]
      Local $d = $g_aSprSize[Mod($iSpr, 3)]
      Local $vx = $g_aFlake[$i][$F_VX]
      Local $vy = $g_aFlake[$i][$F_VY]
      $vy += ($g_aFlake[$i][$F_TERM] - $vy) * _MinF(1.0, $dt * 2.5)
      $vx *= (1.0 - _MinF(1.0, $dt * 1.8))
      Local $ph = $g_aFlake[$i][$F_PH] + $g_aFlake[$i][$F_SW] * $dt
      Local $py = $g_aFlake[$i][$F_Y]
      Local $nx = $g_aFlake[$i][$F_X] + ($vx + $g_rWind + Sin($ph) * $g_aFlake[$i][$F_AMP]) * $dt
      Local $ny = $py + $vy * $dt
      If $nx < -12 Then $nx += $g_VW + 24
      If $nx > $g_VW + 12 Then $nx -= $g_VW + 24

      Local $bLanded = False
      If $g_bPiles Then
         For $s = 0 To $MAX_WIN - 1
            If $g_aWin[$s][$W_HWND] = 0 Then ContinueLoop
            Local $T = $g_aWin[$s][$W_T]
            If $T < 2 Then ContinueLoop
            If $ny < $T - $WIN_PILE_MAX Then ContinueLoop
            If $py > $T Then ContinueLoop
            Local $cw = $g_aWin[$s][$W_CW]
            Local $col = Int(($nx - $g_aWin[$s][$W_L]) / $cw)
            If $col < 0 Or $col >= $g_aWin[$s][$W_COLS] Then ContinueLoop
            Local $surf = $T - $g_aPile[$s][$col]
            If $py <= $surf And $ny >= $surf Then
               _LandOnWin($s, $col, $d)
               $bLanded = True
               ExitLoop
            EndIf
         Next
         If Not $bLanded Then
            Local $gc = Int($nx / $g_rGroundCW)
            If $gc >= 0 And $gc < $g_iGroundCols Then
               Local $gs = $g_VH - $g_aGround[$gc]
               If $py <= $gs And $ny >= $gs Then
                  _LandOnGround($gc, $d)
                  $bLanded = True
               EndIf
            EndIf
         EndIf
      EndIf

      If $bLanded Or $ny > $g_VH + 12 Then
         If $g_iCount > $iTarget Then
            $g_iCount -= 1
            For $f = 0 To $F_FIELDS - 1
               $g_aFlake[$i][$f] = $g_aFlake[$g_iCount][$f]
            Next
            ContinueLoop
         Else
            _SpawnFlake($i, False)
         EndIf
      Else
         $g_aFlake[$i][$F_X] = $nx
         $g_aFlake[$i][$F_Y] = $ny
         $g_aFlake[$i][$F_VX] = $vx
         $g_aFlake[$i][$F_VY] = $vy
         $g_aFlake[$i][$F_PH] = $ph
      EndIf
      $i += 1
   WEnd
EndFunc

Func _LandOnWin($s, $col, $d)
   Local $a = 0.45 + $d * 0.22
   Local $cols = $g_aWin[$s][$W_COLS]
   Local $h = $g_aPile[$s][$col] + $a
   If $h > $WIN_PILE_MAX Then $h = $WIN_PILE_MAX
   $g_aPile[$s][$col] = $h
   If $col > 0 Then
      $h = $g_aPile[$s][$col - 1] + $a * 0.35
      If $h > $WIN_PILE_MAX Then $h = $WIN_PILE_MAX
      $g_aPile[$s][$col - 1] = $h
   EndIf
   If $col < $cols - 1 Then
      $h = $g_aPile[$s][$col + 1] + $a * 0.35
      If $h > $WIN_PILE_MAX Then $h = $WIN_PILE_MAX
      $g_aPile[$s][$col + 1] = $h
   EndIf
   $g_aWin[$s][$W_ACT] = 1
EndFunc

Func _LandOnGround($col, $d)
   Local $a = 0.45 + $d * 0.22
   Local $h = $g_aGround[$col] + $a
   If $h > $GROUND_MAX Then $h = $GROUND_MAX
   $g_aGround[$col] = $h
   If $col > 0 Then
      $h = $g_aGround[$col - 1] + $a * 0.35
      If $h > $GROUND_MAX Then $h = $GROUND_MAX
      $g_aGround[$col - 1] = $h
   EndIf
   If $col < $g_iGroundCols - 1 Then
      $h = $g_aGround[$col + 1] + $a * 0.35
      If $h > $GROUND_MAX Then $h = $GROUND_MAX
      $g_aGround[$col + 1] = $h
   EndIf
   $g_bGroundAct = True
EndFunc

Func Engine_UpdatePiles($dt)
   Local $bRelax = False
   If TimerDiff($g_hTickRelax) > 250 Then
      $bRelax = True
      $g_hTickRelax = TimerInit()
   EndIf
   Local $rMelt = 0
   If $g_bMelt Then $rMelt = 0.03 * $dt

   For $s = 0 To $MAX_WIN - 1
      If $g_aWin[$s][$W_HWND] = 0 Or Not $g_aWin[$s][$W_ACT] Then ContinueLoop
      Local $cols = $g_aWin[$s][$W_COLS]
      If $bRelax Then
         Local $prev = $g_aPile[$s][0]
         For $c = 1 To $cols - 2
            Local $cur = $g_aPile[$s][$c]
            $g_aPile[$s][$c] = ($prev + $cur * 2.0 + $g_aPile[$s][$c + 1]) * 0.25
            $prev = $cur
         Next
      EndIf
      Local $max = 0
      For $c = 0 To $cols - 1
         Local $h = $g_aPile[$s][$c]
         If $rMelt > 0 Then
            $h -= $rMelt * (0.3 + $h * 0.5)
            If $h < 0 Then $h = 0
            $g_aPile[$s][$c] = $h
         EndIf
         If $h > $max Then $max = $h
      Next
      If $max < 0.08 Then
         For $c = 0 To $cols - 1
            $g_aPile[$s][$c] = 0
         Next
         $g_aWin[$s][$W_ACT] = 0
      EndIf
   Next

   If $g_bGroundAct Then
      If $bRelax Then
         Local $prev2 = $g_aGround[0]
         For $c = 1 To $g_iGroundCols - 2
            Local $cur2 = $g_aGround[$c]
            $g_aGround[$c] = ($prev2 + $cur2 * 2.0 + $g_aGround[$c + 1]) * 0.25
            $prev2 = $cur2
         Next
      EndIf
      Local $max2 = 0
      For $c = 0 To $g_iGroundCols - 1
         Local $h2 = $g_aGround[$c]
         If $rMelt > 0 Then
            $h2 -= $rMelt * (0.3 + $h2 * 0.5)
            If $h2 < 0 Then $h2 = 0
            $g_aGround[$c] = $h2
         EndIf
         If $h2 > $max2 Then $max2 = $h2
      Next
      If $max2 < 0.08 Then
         For $c = 0 To $g_iGroundCols - 1
            $g_aGround[$c] = 0
         Next
         $g_bGroundAct = False
      EndIf
   EndIf
EndFunc

; Рисуем сугроб только на НЕ перекрытых участках кромки
Func _DrawPile($s, $L, $T, $W, $cols, $cw)
   Local $z = 999999
   If $s >= 0 Then $z = $g_aWin[$s][$W_Z]

   ; окна, которые лежат ВЫШЕ и пересекают полосу сугроба
   Local $oL[$MAX_WIN], $oT[$MAX_WIN], $oR[$MAX_WIN], $oB[$MAX_WIN]
   Local $oN = 0
   For $k = 0 To $MAX_WIN - 1
      If $k = $s Then ContinueLoop
      If $g_aWin[$k][$W_HWND] = 0 Then ContinueLoop
      If $g_aWin[$k][$W_Z] >= $z Then ContinueLoop
      Local $kl = $g_aWin[$k][$W_L]
      Local $kt = $g_aWin[$k][$W_T]
      Local $kr = $kl + $g_aWin[$k][$W_W]
      Local $kb = $kt + $g_aWin[$k][$W_H]
      If $kr <= $L Or $kl >= $L + $W Then ContinueLoop
      If $kb <= $T - 40 Or $kt >= $T + 2 Then ContinueLoop
      $oL[$oN] = $kl
      $oT[$oN] = $kt
      $oR[$oN] = $kr
      $oB[$oN] = $kb
      $oN += 1
   Next

   Local $step = 1
   If $cols > 150 Then $step = Int($cols / 150) + 1
   Local $half = $cw * $step / 2

   Local $aPts[$cols + 3][2]
   Local $n = 0
   Local $bOpen = False
   Local $lastX = 0

   For $c = 0 To $cols - 1 Step $step
      Local $h
      If $s = -1 Then
         $h = $g_aGround[$c]
      Else
         $h = $g_aPile[$s][$c]
      EndIf
      Local $x = $L + ($c + 0.5) * $cw

      Local $vis = True
      For $k = 0 To $oN - 1
         If $x >= $oL[$k] And $x <= $oR[$k] Then
            If ($T >= $oT[$k] And $T <= $oB[$k]) Or ($T - $h >= $oT[$k] And $T - $h <= $oB[$k]) Then
               $vis = False
               ExitLoop
            EndIf
         EndIf
      Next

      If $vis Then
         If Not $bOpen Then
            $n = 0
            Local $lx = $x - $half
            If $lx < $L Then $lx = $L
            $n += 1
            $aPts[$n][0] = $lx
            $aPts[$n][1] = $T + 1
            $bOpen = True
         EndIf
         $n += 1
         $aPts[$n][0] = $x
         $aPts[$n][1] = $T - $h
         $lastX = $x + $half
         If $lastX > $L + $W Then $lastX = $L + $W
      Else
         If $bOpen Then
            $n += 1
            $aPts[$n][0] = $lastX
            $aPts[$n][1] = $T + 1
            $aPts[0][0] = $n
            _GDIPlus_GraphicsFillPolygon($g_hGraphics, $aPts, $g_hBrushPile)
            $bOpen = False
         EndIf
      EndIf
   Next

   If $bOpen Then
      $n += 1
      $aPts[$n][0] = $lastX
      $aPts[$n][1] = $T + 1
      $aPts[0][0] = $n
      _GDIPlus_GraphicsFillPolygon($g_hGraphics, $aPts, $g_hBrushPile)
   EndIf
EndFunc

Func Engine_Render()
   _GDIPlus_GraphicsClear($g_hGraphics, 0x00000000)
   If $g_bPiles Then
      For $s = 0 To $MAX_WIN - 1
         If $g_aWin[$s][$W_HWND] <> 0 And $g_aWin[$s][$W_ACT] Then
            _DrawPile($s, $g_aWin[$s][$W_L], $g_aWin[$s][$W_T], _
                  $g_aWin[$s][$W_W], $g_aWin[$s][$W_COLS], $g_aWin[$s][$W_CW])
         EndIf
      Next
      If $g_bGroundAct Then _DrawPile(-1, 0, $g_VH, $g_VW, $g_iGroundCols, $g_rGroundCW)
   EndIf
   For $i = 0 To $g_iCount - 1
      Local $spr = $g_aFlake[$i][$F_SPR]
      Local $d = $g_aSprSize[Mod($spr, 3)]
      _GDIPlus_GraphicsDrawImage($g_hGraphics, $g_aSprite[$spr], _
            Int($g_aFlake[$i][$F_X] - $d / 2), Int($g_aFlake[$i][$F_Y] - $d / 2))
   Next
EndFunc

Func Engine_ResetPiles()
   For $s = 0 To $MAX_WIN - 1
      If $g_aWin[$s][$W_HWND] <> 0 Then
         For $c = 0 To $g_aWin[$s][$W_COLS] - 1
            $g_aPile[$s][$c] = 0
         Next
         $g_aWin[$s][$W_ACT] = 0
      EndIf
   Next
   For $c = 0 To $MAX_COLS - 1
      $g_aGround[$c] = 0
   Next
   $g_bGroundAct = False
EndFunc