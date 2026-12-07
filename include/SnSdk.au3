#include-once
#include <GUIConstantsEx.au3>
#include <WindowsConstants.au3>

Global $g_hSDK = 0
Global $g_bSDKShow = False
Global $g_idSDKThaw, $g_idSDKStop, $g_idSDKDrop, $g_idSDKTractor
Global $g_idSDKBroom, $g_idSDKReset, $g_idSDKInt, $g_idSDKClear
Global $g_idSDKHits, $g_idSDKClose, $g_idSDKState

Func SDK_Init()
   $g_hSDK = GUICreate("DesktopSnow SDK", 260, 430, 140, 140, -1, $WS_EX_TOPMOST)
   GUISetBkColor(0xF0F0F0, $g_hSDK)
   $g_idSDKThaw    = GUICtrlCreateButton("Оттепель: запустить", 12, 12, 236, 30)
   $g_idSDKStop    = GUICtrlCreateButton("Оттепель: завершить", 12, 48, 236, 30)
   $g_idSDKDrop    = GUICtrlCreateButton("Уронить сосульки сейчас", 12, 84, 236, 30)
   $g_idSDKTractor = GUICtrlCreateButton("Вызвать трактор", 12, 120, 236, 30)
   $g_idSDKBroom   = GUICtrlCreateButton("Вызвать метлу", 12, 156, 236, 30)
   $g_idSDKReset   = GUICtrlCreateButton("Сбросить сугробы", 12, 192, 236, 30)
   $g_idSDKInt     = GUICtrlCreateButton("Интенсивность: следующая", 12, 228, 236, 30)
   $g_idSDKClear   = GUICtrlCreateButton("Сбросить событие полностью", 12, 264, 236, 30)
   $g_idSDKHits    = GUICtrlCreateButton("Сосульки валят окна", 12, 300, 236, 30)
   $g_idSDKState   = GUICtrlCreateLabel("фаза: 0", 12, 338, 236, 20)
   $g_idSDKClose   = GUICtrlCreateButton("Закрыть (Win+Alt+F11)", 12, 362, 236, 30)
   GUISetState(@SW_HIDE, $g_hSDK)
   HotKeySet("#!{F11}", "SDK_Toggle")
EndFunc

Func SDK_Toggle()
   $g_bSDKShow = Not $g_bSDKShow
   If $g_bSDKShow Then
      GUISetState(@SW_SHOW, $g_hSDK)
      WinActivate($g_hSDK)
   Else
      GUISetState(@SW_HIDE, $g_hSDK)
   EndIf
EndFunc

Func SDK_Poll()
   If Not $g_bSDKShow Then Return
   GUICtrlSetData($g_idSDKState, "фаза: " & $g_iThawPhase & "   капель поймано: " & $g_iCaught)
   If $g_bIceHits Then
      GUICtrlSetData($g_idSDKHits, "Сосульки валят окна: ВКЛ")
   Else
      GUICtrlSetData($g_idSDKHits, "Сосульки валят окна: ВЫКЛ")
   EndIf
   Local $m = GUIGetMsg()
   If $m = 0 Then Return
   Switch $m
      Case $GUI_EVENT_CLOSE, $g_idSDKClose
         SDK_Toggle()
      Case $g_idSDKThaw
         Thaw_Start()
      Case $g_idSDKStop
         Thaw_Stop()
      Case $g_idSDKDrop
         Thaw_DropIce()
      Case $g_idSDKTractor
         Thaw_CallTractor()
      Case $g_idSDKBroom
         Thaw_CallBroom()
      Case $g_idSDKReset
         Engine_ResetPiles()
      Case $g_idSDKInt
         $g_iIntensity = Mod($g_iIntensity + 1, 4)
         Config_Save()
         Tray_Refresh()
      Case $g_idSDKClear
         Thaw_Reset()
      Case $g_idSDKHits
         Thaw_ToggleHits()
         Tray_Refresh()
   EndSwitch
EndFunc

Func SDK_Shutdown()
   HotKeySet("#!{F11}")
   If $g_hSDK <> 0 Then
      GUIDelete($g_hSDK)
      $g_hSDK = 0
   EndIf
EndFunc