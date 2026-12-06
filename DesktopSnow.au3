#Region ;**** Directives created by AutoIt3Wrapper_GUI ****
#AutoIt3Wrapper_Icon=..\Users\User\Downloads\Lumo-generated-2026-12-03-20.46.ico
#AutoIt3Wrapper_Res_Description=Снег на рабочем столе
#AutoIt3Wrapper_Res_Fileversion=1.4.0.0
#AutoIt3Wrapper_Res_ProductName=DesktopSnow
#EndRegion ;**** Directives created by AutoIt3Wrapper_GUI ****
#Region ;**** Параметры сборки ****
#AutoIt3Wrapper_Res_Description=Снег на рабочем столе
#AutoIt3Wrapper_Res_Fileversion=1.4.0.0
#AutoIt3Wrapper_Res_ProductName=DesktopSnow
#EndRegion

#include <Misc.au3>
#include <TrayConstants.au3>
#include "Include\SnConfig.au3"
#include "Include\SnOverlay.au3"
#include "Include\SnWindows.au3"
#include "Include\SnEngine.au3"
#include "Include\SnCleaner.au3"
#include "Include\SnThaw.au3"
#include "Include\SnSDK.au3"

Opt("MustDeclareVars", 1)
Opt("TrayAutoPause", 0)
Opt("TrayMenuMode", 3)
Opt("TrayOnEventMode", 0)

Global $g_idToggle, $g_idPiles, $g_idMelt, $g_idPauseFS, $g_idCall, $g_idSDK, $g_idAuto, $g_idReset, $g_idAbout, $g_idExit
Global $g_idInt[4], $g_idWind[3], $g_idFPS[3]
Global $g_hPrev = TimerInit()
Global $g_hTickEnum = TimerInit()
Global $g_hTickSlow = TimerInit()
Global $g_hTickFull = TimerInit()
Global $g_bFullscreen = False
Global $g_bOverlayShown = True

If _Singleton($APP_NAME & "_Mutex", 1) = 0 Then Exit

DllCall("user32.dll", "bool", "SetProcessDPIAware")
DllCall("winmm.dll", "long", "timeBeginPeriod", "long", 1)
OnAutoItExitRegister("_Cleanup")

Config_Load()
Overlay_Init()
WinTrack_Init()
Engine_Init()
Cleaner_Init()
Thaw_Init()
SDK_Init()
Tray_Build()
WinTrack_Enumerate()

If $g_bFirstRun Then TrayTip($APP_NAME, "Снег поселился в трее и добавлен в автозапуск." & @CRLF & _
      "SDK-меню: Win+Alt+F11", 6, 1)

Func Tray_Build()
   TraySetToolTip("Снег на рабочем столе (Win+Alt+F11 — SDK)")
   $g_idToggle = TrayCreateItem("Снег: включён")
   TrayCreateItem("")
   Local $mInt = TrayCreateMenu("Интенсивность")
   For $i = 0 To 3
      $g_idInt[$i] = TrayCreateItem($g_aIntensityName[$i], $mInt)
   Next
   Local $mWind = TrayCreateMenu("Ветер")
   For $i = 0 To 2
      $g_idWind[$i] = TrayCreateItem($g_aWindName[$i], $mWind)
   Next
   $g_idPiles = TrayCreateItem("Сугробы на окнах")
   $g_idMelt = TrayCreateItem("Плавное таяние")
   $g_idPauseFS = TrayCreateItem("Пауза поверх полноэкранных")
   Local $mFPS = TrayCreateMenu("Частота кадров")
   $g_idFPS[0] = TrayCreateItem("20 FPS (экономно)", $mFPS)
   $g_idFPS[1] = TrayCreateItem("30 FPS (обычно)", $mFPS)
   $g_idFPS[2] = TrayCreateItem("60 FPS (плавно)", $mFPS)
   TrayCreateItem("")
   $g_idCall = TrayCreateItem("Позвать уборщика")
   $g_idSDK = TrayCreateItem("SDK-меню (Win+Alt+F11)")
   $g_idAuto = TrayCreateItem("Запускать с Windows")
   $g_idReset = TrayCreateItem("Сбросить сугробы")
   TrayCreateItem("")
   $g_idAbout = TrayCreateItem("О программе")
   $g_idExit = TrayCreateItem("Выход")
   Tray_Refresh()
EndFunc

Func _State($b)
   If $b Then Return $TRAY_CHECKED
   Return $TRAY_UNCHECKED
EndFunc

Func Tray_Refresh()
   TrayItemSetState($g_idToggle, _State($g_bEnabled))
   If $g_bEnabled Then
      TrayItemSetText($g_idToggle, "Снег: включён")
   Else
      TrayItemSetText($g_idToggle, "Снег: выключен")
   EndIf
   For $i = 0 To 3
      TrayItemSetState($g_idInt[$i], _State($g_iIntensity = $i))
   Next
   For $i = 0 To 2
      TrayItemSetState($g_idWind[$i], _State($g_iWind = $i))
      TrayItemSetState($g_idFPS[$i], _State($g_iFPS = $g_aFPS[$i]))
   Next
   TrayItemSetState($g_idPiles, _State($g_bPiles))
   TrayItemSetState($g_idMelt, _State($g_bMelt))
   TrayItemSetState($g_idPauseFS, _State($g_bPauseFS))
   TrayItemSetState($g_idAuto, _State(Autostart_IsOn()))
EndFunc

Func Tray_Handle()
   Local $msg = TrayGetMsg()
   If $msg = 0 Then Return
   For $i = 0 To 3
      If $msg = $g_idInt[$i] Then
         $g_iIntensity = $i
         Config_Save()
         Tray_Refresh()
         Return
      EndIf
   Next
   For $i = 0 To 2
      If $msg = $g_idWind[$i] Then
         $g_iWind = $i
         Engine_RefreshWind()
         Config_Save()
         Tray_Refresh()
         Return
      EndIf
      If $msg = $g_idFPS[$i] Then
         $g_iFPS = $g_aFPS[$i]
         Config_Save()
         Tray_Refresh()
         Return
      EndIf
   Next
   Switch $msg
      Case $g_idToggle, $TRAY_EVENT_PRIMARYDOUBLE
         $g_bEnabled = Not $g_bEnabled
         Config_Save()
         Tray_Refresh()
      Case $g_idPiles
         $g_bPiles = Not $g_bPiles
         If Not $g_bPiles Then Engine_ResetPiles()
         Config_Save()
         Tray_Refresh()
      Case $g_idMelt
         $g_bMelt = Not $g_bMelt
         Config_Save()
         Tray_Refresh()
      Case $g_idPauseFS
         $g_bPauseFS = Not $g_bPauseFS
         Config_Save()
         Tray_Refresh()
      Case $g_idCall
         Cleaner_Force()
      Case $g_idSDK
         SDK_Toggle()
      Case $g_idAuto
         Local $bNew = Not Autostart_IsOn()
         Autostart_Set($bNew)
         If $bNew Then
            TrayTip($APP_NAME, "Автозапуск включён.", 3, 1)
         Else
            TrayTip($APP_NAME, "Автозапуск выключен.", 3, 1)
         EndIf
         Tray_Refresh()
      Case $g_idReset
         Engine_ResetPiles()
      Case $g_idAbout
         MsgBox(64, $APP_NAME, "Снег на рабочем столе, v1.4" & @CRLF & @CRLF & _
               "Снег, сугробы, осыпание, таяние, трактор и метла." & @CRLF & _
               "Раз в несколько минут случается ОТТЕПЕЛЬ: сосульки, капли" & @CRLF & _
               "и ведро на колёсиках; потом сосульки падают и их убирает трактор." & @CRLF & @CRLF & _
               "SDK-меню: Win+Alt+F11" & @CRLF & _
               "Настройки: " & $g_sIniFile)
      Case $g_idExit
         Exit
   EndSwitch
EndFunc

Func _Cleanup()
   SDK_Shutdown()
   Thaw_Shutdown()
   Cleaner_Shutdown()
   Overlay_Shutdown()
   DllCall("winmm.dll", "long", "timeEndPeriod", "long", 1)
EndFunc

While 1
   Tray_Handle()
   SDK_Poll()

   If TimerDiff($g_hTickFull) > 300 Then
      $g_hTickFull = TimerInit()
      If $g_bPauseFS Then
         $g_bFullscreen = WinTrack_IsFullscreenForeground()
      Else
         $g_bFullscreen = False
      EndIf
   EndIf

   Local $bWant = $g_bEnabled And Not $g_bFullscreen
   If $bWant <> $g_bOverlayShown Then
      If $bWant Then
         GUISetState(@SW_SHOWNOACTIVATE, $g_hOverlay)
      Else
         GUISetState(@SW_HIDE, $g_hOverlay)
      EndIf
      $g_bOverlayShown = $bWant
   EndIf

   If $bWant Then
      Local $hFrame = TimerInit()
      Local $dt = TimerDiff($g_hPrev) / 1000.0
      $g_hPrev = TimerInit()
      If $dt > 0.05 Then $dt = 0.05
      If $dt < 0.001 Then $dt = 0.001

      If TimerDiff($g_hTickEnum) > 500 Then
         $g_hTickEnum = TimerInit()
         WinTrack_Enumerate()
      EndIf
      If TimerDiff($g_hTickSlow) > 2000 Then
         $g_hTickSlow = TimerInit()
         WinSetOnTop($g_hOverlay, "", 1)
         If Overlay_CheckResize() Then Engine_Init()
      EndIf

      WinTrack_Update($dt)
      If Not $g_bSnowPaused Then Engine_Update($dt)
      Local $dtPiles = $dt
      If $g_bSnowPaused Then $dtPiles = $dt * 4
      Engine_UpdatePiles($dtPiles)
      Cleaner_Update($dt)
      Thaw_Update($dt)

      Engine_Render()
      Thaw_Render()
      Cleaner_Render()
      Overlay_Present()

      Local $rLeft = (1000.0 / $g_iFPS) - TimerDiff($hFrame)
      If $rLeft > 2 Then
         Sleep(Int($rLeft))
      Else
         Sleep(1)
      EndIf
   Else
      $g_hPrev = TimerInit()
      Sleep(60)
   EndIf
WEnd