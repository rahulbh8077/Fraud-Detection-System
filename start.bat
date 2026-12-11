@echo off
setlocal EnableDelayedExpansion

echo.
echo  ==========================================
echo   FraudShield AI  -  Starting Servers
echo  ==========================================
echo.

REM ── Set working directory to script location ─────────────────────────────
cd /d "%~dp0"

REM ── Pre-flight checks ────────────────────────────────────────────────────

REM Check .venv exists
if not exist ".venv\Scripts\python.exe" (
    echo  [ERROR] Virtual environment not found!
    echo         Please run: python -m venv .venv
    echo         Then:       .venv\Scripts\pip install -r requirements.txt
    pause
    exit /b 1
)

REM Check frontend node_modules exists
if not exist "frontend\node_modules" (
    echo  [INFO] Frontend dependencies not installed. Running npm install...
    cd frontend
    npm install
    if errorlevel 1 (
        echo  [ERROR] npm install failed! Make sure Node.js is installed.
        pause
        exit /b 1
    )
    cd ..
    echo  [OK] Frontend dependencies installed.
    echo.
)

REM ── Kill any processes already on ports 8000 / 3000 ─────────────────────
echo  [*] Freeing ports 8000 and 3000 if already in use...
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":8000 " 2^>nul') do (
    taskkill /F /PID %%a >nul 2>&1
)
for /f "tokens=5" %%a in ('netstat -aon ^| findstr ":3000 " 2^>nul') do (
    taskkill /F /PID %%a >nul 2>&1
)
echo  [OK] Ports cleared.
echo.


REM ── 1. Start FastAPI Backend ──────────────────────────────────────────────
echo  [1/2] Starting FastAPI Backend on http://localhost:8000 ...
start "FraudShield Backend" cmd /k "cd /d "%~dp0" && .venv\Scripts\python.exe -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload"

REM ── 2. Wait for backend (poll /health every 2 seconds, up to 30 tries) ───
echo  Waiting for backend to be ready...
set BACKEND_READY=0
set RETRY=0

:CHECK_BACKEND
set /a RETRY+=1
timeout /t 2 >nul

REM curl writes the HTTP status code to stdout; we capture it into a variable
for /f %%i in ('curl -s -o nul -w "%%{http_code}" http://localhost:8000/health 2^>nul') do set HTTP_CODE=%%i

if "!HTTP_CODE!"=="200" (
    set BACKEND_READY=1
    goto BACKEND_UP
)

if !RETRY! LSS 30 (
    echo  Attempt !RETRY!/30 - backend not ready yet [status: !HTTP_CODE!], retrying...
    goto CHECK_BACKEND
)

echo  [WARN] Backend did not respond after 60s. Starting frontend anyway...

:BACKEND_UP
if "!BACKEND_READY!"=="1" (
    echo  [OK] Backend is ready ^(took ~%RETRY%x2 seconds^)!
)

echo.


REM ── 3. Start React Frontend Dev Server ───────────────────────────────────
echo  [2/2] Starting React Frontend on http://localhost:3000 ...
start "FraudShield Frontend" cmd /k "cd /d "%~dp0frontend" && npm run dev"

REM ── 4. Wait for Vite to spin up ──────────────────────────────────────────
echo  Waiting for frontend to start...
set FRETRY=0

:CHECK_FRONTEND
set /a FRETRY+=1
timeout /t 2 >nul
for /f %%i in ('curl -s -o nul -w "%%{http_code}" http://localhost:3000 2^>nul') do set FHTTP=%%i
if "!FHTTP!"=="200" goto FRONTEND_UP
if !FRETRY! LSS 20 goto CHECK_FRONTEND
echo  [WARN] Frontend did not respond after 40s. Opening browser anyway...

:FRONTEND_UP
echo  [OK] Frontend is ready!

echo  Opening browser...
start "" "http://localhost:3000"

echo.
echo  ==========================================
echo   Both servers are running!
echo   Frontend:  http://localhost:3000
echo   Backend:   http://localhost:8000
echo   API Docs:  http://localhost:8000/api/docs
echo  ==========================================
echo.
echo  Press any key to close this launcher window
echo  (servers will keep running in their own windows)
pause >nul
