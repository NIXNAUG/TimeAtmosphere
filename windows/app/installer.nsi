; TimeAtmosphere 的 Windows 安装程序。由 windows/build.sh 调用，传入 STAGE（待打包文件夹）和 OUT（输出文件）
Unicode true
!include "MUI2.nsh"
!define UNKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\TimeAtmosphere"

Name "TimeAtmosphere"
OutFile "${OUT}"
InstallDir "$LOCALAPPDATA\Programs\TimeAtmosphere"
RequestExecutionLevel user
SetCompressor /SOLID lzma
ManifestDPIAware true
VIProductVersion "27.1.0.0"
VIAddVersionKey "ProductName" "TimeAtmosphere"
VIAddVersionKey "FileDescription" "TimeAtmosphere 安装程序"
VIAddVersionKey "FileVersion" "27.1"
VIAddVersionKey "LegalCopyright" "MIT License"

!define MUI_ICON "app.ico"
!define MUI_UNICON "app.ico"
!define MUI_FINISHPAGE_RUN "$INSTDIR\TimeAtmosphere.exe"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"

; 程序开着时文件换不掉，先请用户关掉
!macro WaitClosed
  retry:
  System::Call 'kernel32::OpenMutexW(i 0x100000, i 0, w "TimeAtmosphere.Windows") p .r0'
  ${If} $0 P<> 0
    System::Call 'kernel32::CloseHandle(p r0)'
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "TimeAtmosphere 正在运行，请按 Esc 退出它，再点“重试”。" /SD IDCANCEL IDRETRY retry
    Abort
  ${EndIf}
!macroend

Function .onInit
  !insertmacro WaitClosed
FunctionEnd
Function un.onInit
  !insertmacro WaitClosed
FunctionEnd

Section
  SetOutPath "$INSTDIR\web\fonts"
  File "${STAGE}/web/fonts/*.txt"
  SetOutPath "$INSTDIR\web"
  File "${STAGE}/web/index.html"
  SetOutPath "$INSTDIR"
  File "${STAGE}/TimeAtmosphere.exe"
  File "${STAGE}/app.ico"
  File "${STAGE}/THIRD-PARTY.txt"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  CreateShortcut "$SMPROGRAMS\TimeAtmosphere.lnk" "$INSTDIR\TimeAtmosphere.exe" "" "$INSTDIR\app.ico"
  CreateShortcut "$DESKTOP\TimeAtmosphere.lnk" "$INSTDIR\TimeAtmosphere.exe" "" "$INSTDIR\app.ico"
  WriteRegStr HKCU "${UNKEY}" "DisplayName" "TimeAtmosphere"
  WriteRegStr HKCU "${UNKEY}" "DisplayVersion" "27.1"
  WriteRegStr HKCU "${UNKEY}" "DisplayIcon" "$INSTDIR\app.ico"
  WriteRegStr HKCU "${UNKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNKEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${UNKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  Delete "$DESKTOP\TimeAtmosphere.lnk"
  Delete "$SMPROGRAMS\TimeAtmosphere.lnk"
  Delete "$INSTDIR\web\fonts\OFL-Newsreader.txt"
  Delete "$INSTDIR\web\fonts\OFL-NotoSerifSC.txt"
  RMDir "$INSTDIR\web\fonts"
  Delete "$INSTDIR\web\index.html"
  RMDir "$INSTDIR\web"
  Delete "$INSTDIR\TimeAtmosphere.exe"
  Delete "$INSTDIR\app.ico"
  Delete "$INSTDIR\THIRD-PARTY.txt"
  Delete "$INSTDIR\uninstall.exe"
  RMDir "$INSTDIR"
  RMDir /r "$LOCALAPPDATA\TimeAtmosphere" ; WebView2 的缓存
  DeleteRegKey HKCU "${UNKEY}"
SectionEnd
