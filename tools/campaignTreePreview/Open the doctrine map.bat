@echo off
rem A mock-up to try with the mouse: the SS's doctrine map. It is not in the mod and touches no save of yours.
rem Drag the map, turn the wheel, click a step, LEARN IT. R starts again, Esc closes it.
setlocal
set "HERE=%~dp0"
for %%I in ("%HERE%..\..\..\..\..") do set "ROOT=%%~fI"
set "COOP_DIR=%ROOT%\GitHub\published\mnb-coop"
set "QM_DUMP=%ROOT%\bin\test-stage\built\doctrine-map"
if not exist "%QM_DUMP%\main.lua" python "%COOP_DIR%\tests\screentest\build.py" "%QM_DUMP%" "%ROOT%\GitHub\published\german-side"
set "MODS=german-side"
set "STEPS=map"
set "PLAY=1"
set "SHOW=1"
set "SLOT=play"
set "STEPS_FILE=%HERE%steps.lua"
set "BEFORE_FILE=%HERE%realmouse.lua"
start "" "D:\Programming\LOVE\love.exe" "%ROOT%\bin\test-stage\coop-screens"
