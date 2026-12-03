#include-once

Global Const $APP_NAME     = "DesktopSnow"
Global Const $REG_RUN_KEY  = "HKCU\Software\Microsoft\Windows\CurrentVersion\Run"
Global Const $REG_VAL_NAME = "DesktopSnow"

Global $g_sIniFile  = @AppDataDir & "\" & $APP_NAME & "\settings.ini"
Global $g_bFirstRun = False

Global $g_bEnabled   = True
Global $g_iIntensity = 1
Global $g_iWind      = 1
Global $g_bPiles     = True
Global $g_bMelt      = True
Global $g_iFPS       = 30
Global $g_bPauseFS   = True   ; пауза поверх полноэкранных окон

Global Const $g_aIntensityCount[4] = [150, 350, 700, 1200]
Global Const $g_aIntensityName[4]  = ["Слабый", "Средний", "Сильный", "Метель"]
Global Const $g_aWindPower[3]      = [0.0, 25.0, 60.0]
Global Const $g_aWindName[3]       = ["Нет", "Лёгкий", "Сильный"]
Global Const $g_aFPS[3]            = [20, 30, 60]

Func _B2I($b)
   If $b Then Return 1
   Return 0
EndFunc

Func Config_Load()
   DirCreate(@AppDataDir & "\" & $APP_NAME)
   $g_bEnabled   = (IniRead($g_sIniFile, "General", "Enabled",   "1") = "1")
   $g_iIntensity = Number(IniRead($g_sIniFile, "General", "Intensity", "1"))
   $g_iWind      = Number(IniRead($g_sIniFile, "General", "Wind",      "1"))
   $g_bPiles     = (IniRead($g_sIniFile, "General", "Piles", "1") = "1")
   $g_bMelt      = (IniRead($g_sIniFile, "General", "Melt",  "1") = "1")
   $g_iFPS       = Number(IniRead($g_sIniFile, "General", "FPS",  "30"))
   $g_bPauseFS   = (IniRead($g_sIniFile, "General", "PauseFS", "1") = "1")
   If $g_iIntensity < 0 Or $g_iIntensity > 3 Then $g_iIntensity = 1
   If $g_iWind < 0 Or $g_iWind > 2 Then $g_iWind = 1
   If $g_iFPS <> 20 And $g_iFPS <> 30 And $g_iFPS <> 60 Then $g_iFPS = 30

   If IniRead($g_sIniFile, "General", "FirstRun", "1") = "1" Then
      $g_bFirstRun = True
      Autostart_Set(True)
      IniWrite($g_sIniFile, "General", "FirstRun", "0")
      Config_Save()
   Else
      If Autostart_IsOn() Then Autostart_Set(True)
   EndIf
EndFunc

Func Config_Save()
   IniWrite($g_sIniFile, "General", "Enabled",   _B2I($g_bEnabled))
   IniWrite($g_sIniFile, "General", "Intensity", $g_iIntensity)
   IniWrite($g_sIniFile, "General", "Wind",      $g_iWind)
   IniWrite($g_sIniFile, "General", "Piles",     _B2I($g_bPiles))
   IniWrite($g_sIniFile, "General", "Melt",      _B2I($g_bMelt))
   IniWrite($g_sIniFile, "General", "FPS",       $g_iFPS)
   IniWrite($g_sIniFile, "General", "PauseFS",   _B2I($g_bPauseFS))
EndFunc

Func Autostart_Command()
   If @Compiled Then
      Return '"' & @AutoItExe & '"'
   Else
      Return '"' & @AutoItExe & '" "' & @ScriptFullPath & '"'
   EndIf
EndFunc

Func Autostart_IsOn()
   RegRead($REG_RUN_KEY, $REG_VAL_NAME)
   Return (@error = 0)
EndFunc

Func Autostart_Set($bOn)
   If $bOn Then
      RegWrite($REG_RUN_KEY, $REG_VAL_NAME, "REG_SZ", Autostart_Command())
   Else
      RegDelete($REG_RUN_KEY, $REG_VAL_NAME)
   EndIf
EndFunc