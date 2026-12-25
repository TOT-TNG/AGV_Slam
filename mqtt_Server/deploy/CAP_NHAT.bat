@echo off
REM CAP NHAT AGVmqtt len ban moi (git pull + cai thu vien + khoi dong lai dich vu).
REM Bam dup file nay, bam YES khi Windows hoi quyen Administrator.
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process powershell -Verb RunAs -ArgumentList ('-NoProfile -ExecutionPolicy Bypass -NoExit -File ' + [char]34 + '%~dp0update_windows.ps1' + [char]34)"
