@echo off
title AtoZ File Generator - Upload app
cd /d "%~dp0"
where node >nul 2>nul || (echo Node.js is not installed. Opening nodejs.org - install the LTS version, then run this again. & start "" https://nodejs.org & pause & exit /b)
echo.
echo Signing in to Firebase (skipped if already signed in)...
call npx -y firebase-tools@latest login
echo.
echo Uploading the app...
echo (a copy of everything shown is saved in deploy-log.txt)
powershell -NoProfile -ExecutionPolicy Bypass -Command "npx -y firebase-tools@latest deploy --only hosting --non-interactive 2>&1 | Tee-Object -FilePath deploy-log.txt"
echo.
echo ===============================================================
echo  Finished. Look above for  Deploy complete!
echo  Your app: https://atoz-file-generator.web.app
echo ===============================================================
pause
