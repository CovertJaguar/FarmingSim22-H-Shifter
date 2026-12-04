# Runs the mod's Lua syntax check and test suite.
#
# Requires Node.js. The first run installs fengari (the Lua VM) into tests\node_modules.

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$tests = $PSScriptRoot
$root = Split-Path -Parent $tests
$lua = Join-Path $root 'scripts\F22_H-Shifter.lua'

if (-not (Get-Command node -ErrorAction SilentlyContinue)) {
    throw 'Node.js is required to run the tests (https://nodejs.org).'
}

if (-not (Test-Path (Join-Path $tests 'node_modules\fengari'))) {
    Write-Host 'Installing test dependencies...'
    Push-Location $tests
    try { npm ci --silent } finally { Pop-Location }
}

Write-Host 'Checking Lua syntax...'
node (Join-Path $tests 'syntax.js') $lua
if ($LASTEXITCODE -ne 0) { throw 'Lua syntax check failed.' }

Write-Host 'Running tests...'
node (Join-Path $tests 'run-tests.js')
if ($LASTEXITCODE -ne 0) { throw 'Tests failed.' }

Write-Host 'Tests passed.'
