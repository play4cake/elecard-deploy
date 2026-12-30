@echo off
rem EN: Installs the Boro probe as a Windows service.
rem   Put this file next to streamMonitor.exe and run it as Administrator.
rem   Usage: install-service.bat [ServiceName]   (default: Boro_service)
rem RU: Устанавливает пробу Boro как службу Windows.
rem   Положите этот файл рядом со streamMonitor.exe и запустите от имени администратора.
rem   Запуск: install-service.bat [ИмяСлужбы]   (по умолчанию: Boro_service)
setlocal
set "SVC=%~1"
if "%SVC%"=="" set "SVC=Boro_service"
cd /d "%~dp0"
if not exist streamMonitor.exe (echo streamMonitor.exe not found in %CD% & exit /b 1)
if not exist authkey.pub echo Warning: authkey.pub is missing, the probe will not connect.
streamMonitor.exe -R%SVC%
netsh advfirewall firewall add rule name="Boro probe %SVC% In" dir=in action=allow program="%CD%\streamMonitor.exe" enable=yes
netsh advfirewall firewall add rule name="Boro probe %SVC% Out" dir=out action=allow program="%CD%\streamMonitor.exe" enable=yes
sc start %SVC%
endlocal
