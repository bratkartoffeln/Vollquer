Unicode true
RequestExecutionLevel user
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "x64.nsh"
!define APP "Vollquer Classic ${VERSION}"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\VollquerClassic-${VERSION}"
!define ENGINE "Godot_v4.8-stable_win64.exe"
Name "${APP}"
OutFile "${TARGET}"
InstallDir "$LOCALAPPDATA\Programs\Vollquer Classic\${VERSION}"
SetCompressor /SOLID zlib
ShowInstDetails show
Var SourceDir
!define MUI_ICON "${STAGE}/game/vollquer.ico"
!define MUI_UNICON "${STAGE}/game/vollquer.ico"
!define MUI_ABORTWARNING
!ifdef ORIGINAL
!define MUI_WELCOMEPAGE_TEXT "Vollquer Classic enthält deine lokale Spielkopie und Musik. Die Konvertierung kann einige Minuten dauern. Vorhandene Musik bleibt erhalten."
!insertmacro MUI_PAGE_WELCOME
!else
!define MUI_WELCOMEPAGE_TEXT "Dieses Setup installiert Vollquer Classic für dein Benutzerkonto.$\r$\n$\r$\nDu brauchst eine entpackte Windows-Spielkopie von Bleifuss Fun. Wähle im nächsten Schritt den Ordner mit Blei_win.exe. Die Dateien werden nur gelesen.$\r$\n$\r$\nDer Import kann einige Minuten dauern."
!insertmacro MUI_PAGE_WELCOME
!define MUI_DIRECTORYPAGE_VARIABLE $SourceDir
!define MUI_PAGE_HEADER_TEXT "Originalspiel auswählen"
!define MUI_PAGE_HEADER_SUBTEXT "Wähle den Ordner mit Blei_win.exe."
!define MUI_DIRECTORYPAGE_TEXT_TOP "Die Installation erfolgt in $INSTDIR. Hier wählst du den Quellordner deiner eigenen Spielkopie."
!define MUI_DIRECTORYPAGE_TEXT_DESTINATION "Bleifuss Fun"
!define MUI_PAGE_CUSTOMFUNCTION_LEAVE ValidateSource
!insertmacro MUI_PAGE_DIRECTORY
!endif
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION Launch
!insertmacro MUI_PAGE_FINISH
!define MUI_UNCONFIRMPAGE_TEXT_TOP "Die Deinstallation entfernt das erzeugte Spiel einschließlich eigener Änderungen im Ordner Spiel. Sichere diese vorher. Originaldateien und Spielstände bleiben erhalten."
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "German"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK|MB_ICONSTOP "Windows x64 erforderlich." /SD IDOK
    Abort
  ${EndIf}
  ${GetParameters} $0
  ${GetOptions} $0 "/SOURCE=" $SourceDir
  ClearErrors
FunctionEnd

Function ValidateSource
  IfFileExists "$SourceDir\Blei_win.exe" 0 invalid
  IfFileExists "$SourceDir\CARS\TEST.AIS" 0 invalid
  IfFileExists "$SourceDir\LEVELS\*.*" 0 invalid
  Return
invalid:
  MessageBox MB_OK|MB_ICONSTOP "Wähle den Spielordner mit Blei_win.exe, CARS und LEVELS." /SD IDOK
  SetErrorLevel 2
  Abort
FunctionEnd

Function Launch
  Exec '"$INSTDIR\${ENGINE}" --path "$INSTDIR\Spiel"'
FunctionEnd

Section "Spiel"
  StrCpy $INSTDIR "$LOCALAPPDATA\Programs\Vollquer Classic\${VERSION}"
  !ifndef ORIGINAL
    Call ValidateSource
  !endif
  IfFileExists "$INSTDIR\Spiel\*.*" 0 +4
    MessageBox MB_OK|MB_ICONSTOP "Diese Version ist schon installiert. Sichere Änderungen vor einer Deinstallation." /SD IDOK
    SetErrorLevel 3
    Abort
  InitPluginsDir
  !ifdef ORIGINAL
    StrCpy $SourceDir "$PLUGINSDIR\Original"
    SetOutPath "$SourceDir"
    ; Only the import sources. Leave profiles, replays and old Windows utilities behind.
    File "${ORIGINAL}/Blei_win.exe" "${ORIGINAL}/sys.col" "${ORIGINAL}/menubkg.dat" "${ORIGINAL}/*.pic"
    File /r "${ORIGINAL}/Baltazar" "${ORIGINAL}/CARS" "${ORIGINAL}/GENERAL" "${ORIGINAL}/LEVELS" "${ORIGINAL}/fonts"
  !endif
  SetOutPath "$PLUGINSDIR\python"
  File /r "${STAGE}/python/*"
  SetOutPath "$PLUGINSDIR\tools"
  File /r "${STAGE}/tools/*"
  SetOutPath "$PLUGINSDIR\game"
  File /r "${STAGE}/game/*"
  SetOutPath "$INSTDIR"
  File "${STAGE}/engine/${ENGINE}"
  File "${STAGE}/engine/*.txt"
  DetailPrint "Strecken, Wagen, Minikarten und Ton importieren und testen …"
  nsExec::Exec '"$PLUGINSDIR\python\python.exe" -X utf8 "$PLUGINSDIR\tools\install.py" "$SourceDir" "$INSTDIR"'
  Pop $0
  StrCmp $0 0 0 failed
  IfFileExists "$INSTDIR\Spiel\project.godot" 0 failed
  !ifdef ORIGINAL
    SetOutPath "$LOCALAPPDATA\Programs\Vollquer Classic\Music"
    SetOverwrite off
    File "${MUSIC}/Track02.mp3"
    File "${MUSIC}/Track03.mp3"
    File "${MUSIC}/Track04.mp3"
    File "${MUSIC}/Track05.mp3"
    File "${MUSIC}/Track06.mp3"
    File "${MUSIC}/Track07.mp3"
    SetOverwrite on
    SetOutPath "$INSTDIR"
  !endif
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\${ENGINE}" '--path "$INSTDIR\Spiel"' "$INSTDIR\Spiel\vollquer.ico"
  WriteRegStr HKCU "${KEY}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\Spiel\vollquer.ico"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  SetErrorLevel 0
  Goto done
failed:
  DetailPrint "Import fehlgeschlagen ($0). Siehe $INSTDIR\Import.log"
  MessageBox MB_OK|MB_ICONSTOP "Import fehlgeschlagen. Prüfe deine Spielkopie und $INSTDIR\Import.log" /SD IDOK
  SetErrorLevel 4
  Abort
done:
SectionEnd

Section "Uninstall"
  StrCmp $INSTDIR "$LOCALAPPDATA\Programs\Vollquer Classic\${VERSION}" +2
    Abort
  Delete "$SMPROGRAMS\${APP}.lnk"
  DeleteRegKey HKCU "${KEY}"
  RMDir /r "$INSTDIR\Spiel"
  Delete "$INSTDIR\${ENGINE}"
  Delete "$INSTDIR\Import.log"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\COPYRIGHT.txt"
  Delete "$INSTDIR\Python-LICENSE.txt"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
SectionEnd
