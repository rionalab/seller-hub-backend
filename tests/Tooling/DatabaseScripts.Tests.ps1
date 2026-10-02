$ErrorActionPreference = 'Stop'
$target = Join-Path $PSScriptRoot '../../scripts/database.ps1'
$savedEnvironment = $env:SELLER_BACKEND_DB_CONNECTION
$scenarios = @(
    @{ Name = 'Setup saves both connections after migration'; Mode = 'Setup'; Answers = @('', '', '', '', 'y'); ExitCode = 0; Runs = 1; Saves = 2; Ensure = $true },
    @{ Name = 'Cancel changes nothing'; Mode = 'Setup'; Answers = @('', '', '', '', 'n'); ExitCode = 0; Runs = 0; Saves = 0 },
    @{ Name = 'Failed migration does not save configuration'; Mode = 'Setup'; Answers = @('', '', '', '', 'y'); MigrationFailure = $true; ExitCode = 1; Runs = 1; Saves = 0 },
    @{ Name = 'Remote host rejected by local wizard'; Mode = 'Setup'; Answers = @('remote.example.test'); ExitCode = 1; Runs = 0; Saves = 0 },
    @{ Name = 'System database rejected'; Mode = 'Setup'; Answers = @('', 'master'); ExitCode = 1; Runs = 0; Saves = 0 },
    @{ Name = 'Deploy uses saved secrets'; Mode = 'Deploy'; Stored = 'stored-test-connection'; ExitCode = 0; Runs = 1; Saves = 0 },
    @{ Name = 'Deploy environment overrides saved secrets'; Mode = 'Deploy'; Environment = 'explicit-test-connection'; Stored = 'stored-test-connection'; ExitCode = 0; Runs = 1; Saves = 0 },
    @{ Name = 'Missing configuration stops deployment'; Mode = 'Deploy'; ExitCode = 1; Runs = 0; Saves = 0 }
)

function Read-Host {
    param([string]$Prompt)
    if ($global:DatabaseScriptAnswers.Count -eq 0) { throw "Unexpected prompt: $Prompt" }
    return $global:DatabaseScriptAnswers.Dequeue()
}

function dotnet {
    $arguments = @($args)
    $global:LASTEXITCODE = 0
    if ($arguments[0] -eq 'run') {
        $global:DatabaseScriptRuns.Add(@{
            Arguments = $arguments
            Connection = $env:SELLER_BACKEND_DB_CONNECTION
        })
        if ($global:DatabaseScriptScenario.MigrationFailure) { $global:LASTEXITCODE = 1 }
    } elseif ($arguments[0] -eq 'user-secrets' -and $arguments[1] -eq 'list') {
        '//BEGIN'
        if ($global:DatabaseScriptScenario.Stored) {
            @{ 'ConnectionStrings:Backend' = $global:DatabaseScriptScenario.Stored } | ConvertTo-Json
        } else { '{}' }
        '//END'
    } elseif ($arguments[0] -eq 'user-secrets' -and $arguments[1] -eq 'set') {
        $settings = (@($input) -join [Environment]::NewLine) | ConvertFrom-Json
        if (-not $settings.'ConnectionStrings:Backend') { throw 'Connection missing from stdin JSON.' }
        $global:DatabaseScriptSaves.Add(@{
            Project = $arguments[-1]
            Connection = $settings.'ConnectionStrings:Backend'
        })
    } else { throw 'Unexpected dotnet command.' }
}

try {
    foreach ($scenario in $scenarios) {
        $global:DatabaseScriptScenario = $scenario
        $global:DatabaseScriptAnswers = New-Object 'System.Collections.Generic.Queue[string]'
        foreach ($answer in $scenario.Answers) { $global:DatabaseScriptAnswers.Enqueue($answer) }
        $global:DatabaseScriptRuns = New-Object 'System.Collections.Generic.List[object]'
        $global:DatabaseScriptSaves = New-Object 'System.Collections.Generic.List[object]'
        $env:SELLER_BACKEND_DB_CONNECTION = $scenario.Environment
        & $target -Mode $scenario.Mode
        if ($LASTEXITCODE -ne $scenario.ExitCode) { throw "$($scenario.Name): incorrect exit code." }
        if ($global:DatabaseScriptRuns.Count -ne $scenario.Runs) { throw "$($scenario.Name): incorrect migration calls." }
        if ($global:DatabaseScriptSaves.Count -ne $scenario.Saves) { throw "$($scenario.Name): incorrect secrets writes." }
        if ($scenario.Ensure -and '--ensure-database' -notin $global:DatabaseScriptRuns[0].Arguments) {
            throw 'Create database choice was not forwarded.'
        }
        if ($scenario.Mode -eq 'Deploy' -and $scenario.Runs -eq 1) {
            $expected = if ($scenario.Environment) { $scenario.Environment } else { $scenario.Stored }
            if ($global:DatabaseScriptRuns[0].Connection -ne $expected) { throw 'Incorrect connection precedence.' }
        }
        if ($scenario.Saves -eq 2) {
            if ($global:DatabaseScriptSaves[0].Project -notlike '*Seller.Api') { throw 'Wrong API target.' }
            if ($global:DatabaseScriptSaves[1].Project -notlike '*Seller.Database') { throw 'Wrong migrator target.' }
            if ($global:DatabaseScriptSaves[0].Connection -ne $global:DatabaseScriptRuns[0].Connection) { throw 'Saved connection differs from migrated target.' }
        }
        if ($env:SELLER_BACKEND_DB_CONNECTION -ne $scenario.Environment -and
            -not ([string]::IsNullOrEmpty($env:SELLER_BACKEND_DB_CONNECTION) -and [string]::IsNullOrEmpty($scenario.Environment))) {
            throw 'Caller environment was not restored.'
        }
        Write-Host "PASS: $($scenario.Name)"
    }
    Write-Host "$($scenarios.Count) tooling scenarios passed. SQL Server and User Secrets writes are stubbed."
} finally {
    $env:SELLER_BACKEND_DB_CONNECTION = $savedEnvironment
    Remove-Variable DatabaseScriptScenario, DatabaseScriptAnswers, DatabaseScriptRuns, DatabaseScriptSaves -Scope Global -ErrorAction SilentlyContinue
}
