<#
.SYNOPSIS
    Runs sql/project.sql and sql/tests.sql against a PostgreSQL 15+ database.

.EXAMPLE
    .\scripts\run.ps1 -Database auto_repair_shop -User postgres
    .\scripts\run.ps1 -Database auto_repair_shop -User postgres -DbHost localhost -Port 5432 -SkipTests
#>
[CmdletBinding()]
param(
    [string]$Database = $(if ($env:DB_NAME) { $env:DB_NAME } else { "auto_repair_shop" }),
    [string]$User     = $(if ($env:DB_USER) { $env:DB_USER } else { "postgres" }),
    [string]$DbHost   = $(if ($env:DB_HOST) { $env:DB_HOST } else { "localhost" }),
    [int]   $Port     = $(if ($env:DB_PORT) { [int]$env:DB_PORT } else { 5432 }),
    [switch]$SkipTests
)

$ErrorActionPreference = "Stop"

if (-not (Get-Command psql -ErrorAction SilentlyContinue)) {
    Write-Error "psql was not found in PATH. Install PostgreSQL 15+ client tools or run via Docker."
    exit 1
}

$RepoRoot    = Split-Path -Parent $PSScriptRoot
$ProjectSql  = Join-Path $RepoRoot "sql\project.sql"
$TestsSql    = Join-Path $RepoRoot "sql\tests.sql"

Write-Host "==> Applying schema, triggers, views, and seed data: $ProjectSql" -ForegroundColor Cyan
& psql -h $DbHost -p $Port -U $User -d $Database -v ON_ERROR_STOP=1 -f $ProjectSql
if ($LASTEXITCODE -ne 0) {
    Write-Error "sql/project.sql failed with exit code $LASTEXITCODE."
    exit $LASTEXITCODE
}

if (-not $SkipTests) {
    Write-Host "==> Running verification queries and tests: $TestsSql" -ForegroundColor Cyan
    & psql -h $DbHost -p $Port -U $User -d $Database -v ON_ERROR_STOP=1 -f $TestsSql
    if ($LASTEXITCODE -ne 0) {
        Write-Error "sql/tests.sql failed with exit code $LASTEXITCODE."
        exit $LASTEXITCODE
    }
}

Write-Host "==> Done." -ForegroundColor Green
