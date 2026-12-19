# Fenster-Fahrtest: Spieler zu Auto laufen, einsteigen, beschleunigen,
# F12-Screenshot bei Speed. Dann beenden.
$ErrorActionPreference = "Continue"
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe = "C:\Users\mArcsein\Documents\Strata\Workspace\tools\godot\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe"
$ws = New-Object -ComObject WScript.Shell
$p = Start-Process $exe -ArgumentList @("--path", (Join-Path $repo "game")) -PassThru
Start-Sleep -Seconds 2.5
$null = $ws.AppActivate($p.Id)
Start-Sleep -Milliseconds 300
# Zu Auto laufen (Player bei 0,0, Auto bei 150,0 -> D-Taste ~0.8s).
for ($i = 0; $i -lt 14; $i++) { $ws.SendKeys("d"); Start-Sleep -Milliseconds 60 }
$ws.SendKeys("e")   # einsteigen
Start-Sleep -Milliseconds 200
# Vollgas 2.5s.
for ($i = 0; $i -lt 40; $i++) { $ws.SendKeys("w"); Start-Sleep -Milliseconds 60 }
$ws.SendKeys("{F12}")  # Screenshot bei Speed
Start-Sleep -Milliseconds 800
$ws.SendKeys("{F12}")  # zweiter Shotwaehrend Fahrt
Start-Sleep -Milliseconds 500
if (-not $p.HasExited) { $p.Kill() }
$shots = Get-ChildItem "$env:APPDATA\Godot\app_userdata\QwenTheftAuto1\debug_shots\*.png" |
    Sort-Object LastWriteTime -Descending | Select-Object -First 2
$shots | ForEach-Object { Write-Host $_.FullName }