; QuickTerm Windows 安装包脚本（NSIS 3 / Unicode）
; 由 windows/build_windows.ps1 调用，也可手动执行：
;   makensis /DAPP_VERSION=1.0.0 /DEXE_FILE=..\..\build\windows\publish\QuickTerm.exe /DOUTFILE=..\..\dist\windows\QuickTerm-1.0.0-windows-x64-setup.exe QuickTerm.nsi

Unicode true
!include "MUI2.nsh"
!include "FileFunc.nsh"

!ifndef APP_VERSION
  !define APP_VERSION "1.0.0"
!endif
; 传完整文件路径，避免在脚本里再拼接分隔符（Windows 下反斜杠与 / 混用会导致 File 找不到文件）
!ifndef EXE_FILE
  !define EXE_FILE "../../build/windows/publish/QuickTerm.exe"
!endif
!ifndef OUTFILE
  !define OUTFILE "../../dist/windows/QuickTerm-${APP_VERSION}-windows-x64-setup.exe"
!endif
!ifndef ICON_FILE
  !define ICON_FILE "../../assets/app.ico"
!endif
!ifndef LICENSE_FILE
  !define LICENSE_FILE "../../LICENSE"
!endif

!define APP_NAME "QuickTerm"
!define APP_PUBLISHER "stellar1024"
!define APP_URL "https://github.com/stellar1024/quickterm"
!define UNINST_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\QuickTerm"

Name "${APP_NAME}"
BrandingText "${APP_NAME} ${APP_VERSION}"
OutFile "${OUTFILE}"
InstallDir "$LOCALAPPDATA\Programs\QuickTerm"
InstallDirRegKey HKCU "Software\QuickTerm" "InstallDir"
RequestExecutionLevel user
ShowInstDetails hide
ShowUninstDetails hide
SetCompressor /SOLID lzma

VIProductVersion "${APP_VERSION}.0"
VIAddVersionKey /LANG=2052 "ProductName" "${APP_NAME}"
VIAddVersionKey /LANG=2052 "ProductVersion" "${APP_VERSION}"
VIAddVersionKey /LANG=2052 "FileVersion" "${APP_VERSION}.0"
VIAddVersionKey /LANG=2052 "FileDescription" "${APP_NAME} 安装程序"
VIAddVersionKey /LANG=2052 "CompanyName" "${APP_PUBLISHER}"
VIAddVersionKey /LANG=2052 "LegalCopyright" "Copyright (c) 2026 stellar1024. Licensed under MIT-NC."

!define MUI_ABORTWARNING
!define MUI_ICON "${ICON_FILE}"
!define MUI_UNICON "${ICON_FILE}"
!define MUI_FINISHPAGE_RUN "$INSTDIR\QuickTerm.exe"
!define MUI_FINISHPAGE_RUN_TEXT "立即运行 QuickTerm"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "${LICENSE_FILE}"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"

Section "QuickTerm 主程序（必需）" SecMain
  SectionIn RO
  SetOutPath "$INSTDIR"
  File /oname=QuickTerm.exe "${EXE_FILE}"
  FileOpen $0 "$INSTDIR\LICENSE.txt" w
  FileWrite $0 "QuickTerm is licensed under the MIT Non-Commercial License (MIT-NC).$\r$\n$\r$\n"
  FileWrite $0 "Free for personal, educational and other non-commercial use.$\r$\n"
  FileWrite $0 "Commercial use requires prior written permission from the copyright holder.$\r$\n$\r$\n"
  FileWrite $0 "See https://github.com/stellar1024/quickterm for the full license text.$\r$\n"
  FileClose $0

  WriteUninstaller "$INSTDIR\uninstall.exe"

  CreateDirectory "$SMPROGRAMS\QuickTerm"
  CreateShortcut "$SMPROGRAMS\QuickTerm\QuickTerm.lnk" "$INSTDIR\QuickTerm.exe" "" "$INSTDIR\QuickTerm.exe" 0
  CreateShortcut "$SMPROGRAMS\QuickTerm\卸载 QuickTerm.lnk" "$INSTDIR\uninstall.exe"

  WriteRegStr HKCU "Software\QuickTerm" "InstallDir" "$INSTDIR"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayName" "${APP_NAME}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKCU "${UNINST_KEY}" "Publisher" "${APP_PUBLISHER}"
  WriteRegStr HKCU "${UNINST_KEY}" "URLInfoAbout" "${APP_URL}"
  WriteRegStr HKCU "${UNINST_KEY}" "DisplayIcon" "$INSTDIR\QuickTerm.exe,0"
  WriteRegStr HKCU "${UNINST_KEY}" "UninstallString" '"$INSTDIR\uninstall.exe"'
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST_KEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${UNINST_KEY}" "EstimatedSize" "$0"
SectionEnd

Section "创建桌面快捷方式" SecDesktop
  CreateShortcut "$DESKTOP\QuickTerm.lnk" "$INSTDIR\QuickTerm.exe" "" "$INSTDIR\QuickTerm.exe" 0
SectionEnd

Section /o "添加右键菜单：用 QuickTerm 在终端中打开" SecContext
  ; 在文件夹图标上右键
  WriteRegStr HKCU "Software\Classes\Directory\shell\QuickTerm" "" "用 QuickTerm 在终端中打开"
  WriteRegStr HKCU "Software\Classes\Directory\shell\QuickTerm" "Icon" "$INSTDIR\QuickTerm.exe,0"
  WriteRegStr HKCU "Software\Classes\Directory\shell\QuickTerm\command" "" '"$INSTDIR\QuickTerm.exe" "%1"'
  ; 在文件夹空白处右键
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\QuickTerm" "" "用 QuickTerm 在终端中打开"
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\QuickTerm" "Icon" "$INSTDIR\QuickTerm.exe,0"
  WriteRegStr HKCU "Software\Classes\Directory\Background\shell\QuickTerm\command" "" '"$INSTDIR\QuickTerm.exe" "%V"'
SectionEnd

!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecMain} "QuickTerm 主程序。安装后即可选择任意文件夹并在终端中直接打开。"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} "在桌面创建 QuickTerm 快捷方式。"
  !insertmacro MUI_DESCRIPTION_TEXT ${SecContext} "在文件夹的右键菜单中添加「用 QuickTerm 在终端中打开」，无需先打开程序。"
!insertmacro MUI_FUNCTION_DESCRIPTION_END

Function .onInit
  ; 已安装旧版本时沿用旧目录
  ReadRegStr $0 HKCU "Software\QuickTerm" "InstallDir"
  StrCmp $0 "" dir_done
  StrCpy $INSTDIR $0
  dir_done:
FunctionEnd

Section "Uninstall"
  Delete "$INSTDIR\QuickTerm.exe"
  Delete "$INSTDIR\uninstall.exe"
  Delete "$INSTDIR\LICENSE.txt"
  RMDir "$INSTDIR"

  Delete "$SMPROGRAMS\QuickTerm\QuickTerm.lnk"
  Delete "$SMPROGRAMS\QuickTerm\卸载 QuickTerm.lnk"
  RMDir "$SMPROGRAMS\QuickTerm"
  Delete "$DESKTOP\QuickTerm.lnk"

  DeleteRegKey HKCU "Software\QuickTerm"
  DeleteRegKey HKCU "${UNINST_KEY}"
  DeleteRegKey HKCU "Software\Classes\Directory\shell\QuickTerm"
  DeleteRegKey HKCU "Software\Classes\Directory\Background\shell\QuickTerm"
SectionEnd
