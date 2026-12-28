@echo off
setlocal
where py >nul 2>&1
if errorlevel 1 (
 python -B "%~dp0pack_team.py"
) else (
 py -3 -B "%~dp0pack_team.py"
)
pause
