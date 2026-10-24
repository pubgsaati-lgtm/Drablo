param([string]$Godot = "$env:USERPROFILE\Desktop\Godot_v4.7.1-stable_win64.exe", [switch]$Render)
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$testRoot = Join-Path $project '.test-output'
New-Item -ItemType Directory -Force $testRoot | Out-Null
$originalAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $testRoot 'appdata'
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
    $suites = Get-ChildItem -LiteralPath $PSScriptRoot -Filter 'test_*.gd' | Sort-Object Name
    foreach ($testFile in $suites) {
        $suite = $testFile.BaseName.Substring(5)
        $arguments = @('--path', '.', '--script', "tests/test_$suite.gd")
        if (-not $Render -or $suite -notin @('ui', 'expansion_ui')) { $arguments = @('--headless') + $arguments }
        $stdout = Join-Path $testRoot "$suite.log"
        $stderr = Join-Path $testRoot "$suite-errors.log"
        $process = Start-Process -FilePath $Godot -ArgumentList $arguments -WorkingDirectory $project -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
        if (-not $process.WaitForExit(60000)) { $process.Kill(); throw "$suite timed out" }
        $process.WaitForExit()
        Get-Content -LiteralPath $stdout
        $errors = Get-Content -LiteralPath $stderr -Raw
        if ($errors) { Write-Output $errors }
        if ($process.ExitCode -ne 0 -or $errors -match 'ERROR:|SCRIPT ERROR:|FAIL:') { throw "$suite failed" }
    }
} finally {
    $env:APPDATA = $originalAppData
}
