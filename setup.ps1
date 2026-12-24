param(
    [ValidateSet('App', 'Backend', 'Scanner', 'All')]
    [string]$Target = 'App'
)

$ErrorActionPreference = 'Stop'

function Install-Project($Folder, $Command, $Arguments, $Template, $LocalFile) {
    Push-Location (Join-Path $PSScriptRoot $Folder)
    try {
        if ($Template -and !(Test-Path -LiteralPath $LocalFile)) {
            Copy-Item -LiteralPath $Template -Destination $LocalFile
            Write-Host "Created $Folder/$LocalFile. Fill in your local settings."
        }
        if (!(Get-Command $Command -ErrorAction SilentlyContinue)) {
            throw "Install $Command and add it to PATH. See README.md."
        }
        & $Command @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "$Command failed in $Folder with exit code $LASTEXITCODE."
        }
    } finally {
        Pop-Location
    }
}

if ($Target -in 'App', 'All') {
    Install-Project 'APP' 'flutter' @('pub', 'get') '.env.example' '.env'
}
if ($Target -in 'Backend', 'All') {
    Install-Project 'WEB/backend' 'npm.cmd' @('ci')
}
if ($Target -in 'Scanner', 'All') {
    Install-Project 'APP/RFID_Scanner' 'pio' @('run') 'include/SupabaseConfig.example.h' 'include/SupabaseConfig.h'
}
