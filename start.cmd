@echo off
cd /d "%~dp0"
if not exist node_modules\express call npm.cmd ci --no-audit --no-fund
node server.js
pause
