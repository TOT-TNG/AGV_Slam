@echo off
REM CAI DAT AGVmqtt - bam dup (double-click) file nay, bam YES khi Windows hoi quyen Administrator.
REM Chay lai nhieu lan van an toan (phan da cai se tu bo qua).
REM   CAI_DAT.bat -DryRun     chi kiem tra, khong thay doi may
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0cai_dat.ps1" %*
