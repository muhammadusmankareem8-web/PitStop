@echo off
setlocal
cd /d "%~dp0pitstop1" || goto fail
if not exist "android\app\google-services.json" goto missing
if not exist "lib\firebase_options.dart" goto missing
if exist "D:\PitStop-Build\Gradle" set "GRADLE_USER_HOME=D:\PitStop-Build\Gradle"
if exist "E:\PitStop-Build\Pub" set "PUB_CACHE=E:\PitStop-Build\Pub"
if exist "D:\PitStop-Build\Temp" (
 set "TEMP=D:\PitStop-Build\Temp"
 set "TMP=D:\PitStop-Build\Temp"
)
call flutter pub get
if errorlevel 1 goto fail
call flutter build apk --debug --no-pub
if errorlevel 1 goto fail
start "" explorer.exe /select,"%CD%\build\app\outputs\flutter-apk\app-debug.apk"
pause
exit /b 0
:missing
echo Firebase client files missing. Read START-HERE.txt first.
:fail
echo Build stopped. Keep the first error for your team.
pause
exit /b 1
