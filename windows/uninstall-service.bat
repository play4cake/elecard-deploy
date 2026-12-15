@echo off
rem Removes the Boro probe service and its firewall rules. Run as Administrator.
rem Usage: uninstall-service.bat [ServiceName]   (default: Boro_service)
setlocal
set "SVC=%~1"
if "%SVC%"=="" set "SVC=Boro_service"
cd /d "%~dp0"
netsh advfirewall firewall delete rule name="Boro probe %SVC% In"
netsh advfirewall firewall delete rule name="Boro probe %SVC% Out"
sc stop %SVC%
streamMonitor.exe -U%SVC%
endlocal
