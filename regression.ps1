# QTA Voll-Regression: alle QTA-Test-Modi laufen lassen.
# Die 6 Logik-Modi headless; QTA_DEBUG_SHOT fensterhaft (Dummy-Renderer
# in --headless hat kein Render-Image).
# Aufruf:  ./regression.ps1            → nur 6 Headless-Test-Modi
#          ./regression.ps1 -WithShot  → zusätzlich QTA_DEBUG_SHOT (7. Modus)
param([switch]$WithShot)

$ErrorActionPreference = "Continue"
$repo = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe = "C:\Users\mArcsein\Documents\Strata\Workspace\tools\godot\Godot_v4.8-stable_mono_win64\Godot_v4.8-stable_mono_win64.exe"

$modes = @(
    @{ Name = "TEST";        Env = "QTA_TEST";        Limit = 400; Pass = "TEST:";        Headless = $true },
    @{ Name = "CARTEST";     Env = "QTA_CARTEST";     Limit = 500; Pass = "CARTEST:";     Headless = $true },
    @{ Name = "TRAFFICTEST"; Env = "QTA_TRAFFICTEST"; Limit = 500; Pass = "TRAFFICTEST:"; Headless = $true },
    @{ Name = "WANTEDTEST";  Env = "QTA_WANTEDTEST";  Limit = 600; Pass = "WANTEDTEST:";  Headless = $true },
    @{ Name = "SHOOTTEST";   Env = "QTA_SHOOTTEST";   Limit = 600; Pass = "SHOOTTEST:";   Headless = $true },
    @{ Name = "SCORTEST";    Env = "QTA_SCORTEST";    Limit = 2000; Pass = "SCORTEST:";    Headless = $true },
    @{ Name = "SPRITEST";    Env = "QTA_SPRITEST";    Limit = 200; Pass = "SPRITEST:";    Headless = $true },
    @{ Name = "SOUNDTEST";   Env = "QTA_SOUNDTEST";   Limit = 200; Pass = "SOUNDTEST:";   Headless = $true }
    @{ Name = "ROADTEST";    Env = "QTA_ROADTEST";    Limit = 200; Pass = "ROADTEST:";    Headless = $true }
    @{ Name = "TEXTURETEST"; Env = "QTA_TEXTURETEST"; Limit = 200; Pass = "TEXTURETEST:"; Headless = $true }
    @{ Name = "FXTEST";       Env = "QTA_FXTEST";       Limit = 300; Pass = "FXTEST:";     Headless = $true }
    @{ Name = "ONFOOTTEST";   Env = "QTA_ONFOOTTEST";   Limit = 300; Pass = "ONFOOTTEST:"; Headless = $true }
)
if ($WithShot) {
    $modes += @{ Name = "DEBUG_SHOT"; Env = "QTA_DEBUG_SHOT"; Limit = 600; Pass = "DEBUG_SHOT:"; Headless = $false }
}

$pass = 0; $fail = 0
foreach ($m in $modes) {
    Get-ChildItem Env: | Where-Object { $_.Name -like "QTA_*" } | ForEach-Object { Remove-Item "Env:$($_.Name)" }
    Set-Item "Env:$($m.Env)" "1"
    $args = @("--path", (Join-Path $repo "game"), "--quit-after", $m.Limit)
    if ($m.Headless) { $args = @("--headless") + $args }
    $out = & $exe @args 2>&1 | Out-String
    $exit = $LASTEXITCODE
    $ok = ($out -match [regex]::Escape($m.Pass)) -and ($out -notmatch "result=FAIL") -and ($exit -eq 0)
    if ($ok) { $pass++ } else { $fail++ }
    $tail = ($out -split "`n" | Where-Object { $_ -match $m.Pass -or $_ -match "result=|SCRIPT ERROR" } |
        Select-Object -First 3) -join " | "
    Write-Host ("{0,-12} {1}  exit={2}  {3}" -f $m.Name, $(if ($ok) {"PASS"} else {"FAIL"}), $exit, $tail.Trim())
}
Write-Host ("RESULT: {0}/{1} PASS" -f $pass, $modes.Count)
if ($fail -gt 0) { exit 1 }
exit 0