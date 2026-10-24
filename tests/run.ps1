param([string]$Godot = "$env:USERPROFILE\Desktop\Godot_v4.7.1-stable_win64.exe", [switch]$Render)
$ErrorActionPreference = 'Stop'
$project = Split-Path $PSScriptRoot -Parent
$testRoot = Join-Path $project '.test-output'
New-Item -ItemType Directory -Force $testRoot | Out-Null
# Child processes inherit an isolated user-data location; player saves are untouched.
$originalAppData = $env:APPDATA
try {
    $env:APPDATA = Join-Path $testRoot 'appdata'
    New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
    foreach ($suite in @('core', 'inventory', 'grid_ui', 'rpg', 'skill_runtime', 'class_runtime', 'combat_delivery', 'combat_rules', 'skill_persistence', 'projectile', 'necro_catalog', 'hunter_catalog', 'enemy_data', 'world_data', 'survival', 'weather_visual', 'party', 'save_v2', 'quests', 'toolkit', 'toolkit_map', 'map', 'settings', 'audio', 'gameplay', 'world_systems', 'loot_instances', 'loot_generator', 'unequip', 'regressions', 'ui', 'expansion_ui')) {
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
