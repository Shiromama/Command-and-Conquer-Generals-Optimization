@echo off
setlocal
rem Operation Firestorm (OFS) Beta 02 AI compatibility patcher - launcher.
rem Passes every argument through to OfsPatcher.ps1, then pauses so the result stays visible.

set "PS1=%~dp0OfsPatcher.ps1"
if not exist "%PS1%" (
    echo OfsPatcher.ps1 not found next to this launcher.
    pause
    exit /b 1
)

set "PSEXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PSEXE%" set "PSEXE=powershell.exe"

"%PSEXE%" -NoLogo -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
set "RC=%ERRORLEVEL%"

echo.
if "%RC%"=="0" (
    echo Completed successfully.
) else (
    echo Stopped with exit code %RC%. See the messages above.
)
pause
exit /b %RC%
