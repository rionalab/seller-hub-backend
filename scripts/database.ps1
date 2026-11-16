param(
    [ValidateSet('Setup', 'Deploy')]
    [string]$Mode = 'Deploy'
)

$ErrorActionPreference = 'Stop'
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$apiProject = Join-Path $repositoryRoot 'src/Seller.Api'
$databaseProject = Join-Path $repositoryRoot 'src/Seller.Database'
$originalConnection = $env:SELLER_BACKEND_DB_CONNECTION
Push-Location -LiteralPath $repositoryRoot

function Read-Value([string]$Prompt, [string]$Default) {
    $value = Read-Host "$Prompt [$Default]"
    if ([string]::IsNullOrWhiteSpace($value)) { return $Default }
    return $value.Trim()
}

function Read-YesNo([string]$Prompt, [bool]$Default) {
    $defaultAnswer = if ($Default) { 'y' } else { 'n' }
    while ($true) {
        $answer = Read-Value "$Prompt (y/n)" $defaultAnswer
        if ($answer -in @('y', 'yes')) { return $true }
        if ($answer -in @('n', 'no')) { return $false }
        Write-Host 'Masukkan y atau n.'
    }
}

function Get-SavedConnection {
    $output = & dotnet user-secrets list --json --project $databaseProject
    if ($LASTEXITCODE -ne 0) { throw 'Gagal membaca konfigurasi database lokal.' }
    $json = ($output | Where-Object { $_ -notmatch '^\s*//' }) -join [Environment]::NewLine
    if ([string]::IsNullOrWhiteSpace($json)) { return $null }
    $settings = $json | ConvertFrom-Json
    return $settings.'ConnectionStrings:Backend'
}

function Save-Connection([string]$Project, [string]$Connection) {
    $json = @{ 'ConnectionStrings:Backend' = $Connection } | ConvertTo-Json -Compress
    $output = $json | & dotnet user-secrets set --project $Project
    if ($LASTEXITCODE -ne 0) {
        throw 'Gagal menyimpan User Secrets. Database mungkin sudah dimigrasikan; jalankan setup lagi.'
    }
}

try {
    if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
        throw '.NET SDK belum tersedia. Install SDK sesuai global.json lalu buka CMD baru.'
    }

    $ensureDatabase = $false
    if ($Mode -eq 'Setup') {
        Write-Host 'Setup database DEVELOPMENT LOKAL - Windows Authentication'
        Write-Host 'SQL Server harus sudah terpasang dan berjalan.'
        Write-Host 'User Windows saat ini dipakai untuk API dan migrasi lokal.'
        Write-Host 'Setup akan mengganti koneksi lokal API dan migrator; konfigurasi JWT tetap dipertahankan.'
        $server = Read-Value 'SQL Server (contoh localhost, .\SQLEXPRESS, (localdb)\MSSQLLocalDB)' 'localhost'
        $serverHost = (($server -split '\\', 2)[0] -split ',', 2)[0]
        if ($serverHost -notin @('.', '(local)', '(localdb)', 'localhost', '127.0.0.1', $env:COMPUTERNAME)) {
            throw 'Wizard hanya untuk server lokal. Lihat ../seller-hub-specs/docs/BE/DATABASE.md untuk SQL Authentication atau server bersama.'
        }
        $database = Read-Value 'Nama database development' 'SellerCommerceDb'
        if ($database -in @('master', 'model', 'msdb', 'tempdb')) {
            throw 'Gunakan database aplikasi, bukan database sistem SQL Server.'
        }
        if ($database.Length -gt 128) { throw 'Nama database maksimal 128 karakter.' }
        $trustCertificate = Read-YesNo 'Percayai sertifikat SQL lokal/self-signed? Jangan gunakan untuk production' $true
        $ensureDatabase = Read-YesNo 'Buat database jika belum ada? Memerlukan izin CREATE DATABASE' $true
        $connectionBuilder = New-Object System.Data.SqlClient.SqlConnectionStringBuilder
        $connectionBuilder['Data Source'] = $server
        $connectionBuilder['Initial Catalog'] = $database
        $connectionBuilder['Integrated Security'] = $true
        $connectionBuilder['Encrypt'] = $true
        $connectionBuilder['TrustServerCertificate'] = $trustCertificate
        $connectionBuilder['Connect Timeout'] = 15
        $connection = $connectionBuilder.ConnectionString
        Write-Host "Target: $server / $database"
        if (-not (Read-YesNo 'Jalankan migrasi dan simpan konfigurasi lokal ini?' $false)) {
            Write-Host 'Dibatalkan. Tidak ada konfigurasi atau database yang diubah.'
            exit 0
        }
    } else {
        $connection = $originalConnection
        if ([string]::IsNullOrWhiteSpace($connection)) { $connection = Get-SavedConnection }
        if ([string]::IsNullOrWhiteSpace($connection)) {
            throw 'Koneksi belum tersedia. Jalankan scripts\setup-db.bat satu kali.'
        }
    }

    $env:SELLER_BACKEND_DB_CONNECTION = $connection
    $runArguments = @('run', '--project', $databaseProject)
    if ($ensureDatabase) { $runArguments += @('--', '--ensure-database') }
    & dotnet @runArguments
    if ($LASTEXITCODE -ne 0) {
        throw 'Migrasi gagal. Periksa SQL Server, akses Windows, nama database dan izin create/migrate. Konfigurasi tersimpan belum diubah.'
    }
    if ($Mode -eq 'Setup') {
        Save-Connection $apiProject $connection
        Save-Connection $databaseProject $connection
        Write-Host 'Setup selesai. Koneksi API dan migrator tersimpan di User Secrets, di luar repository.'
        Write-Host 'Migrasi berikutnya: scripts\deploy-db.bat'
        Write-Host 'API: scripts\run.bat (Authentication:Authority dan Audience tetap perlu dikonfigurasi).'
    }
    exit 0
} catch {
    Write-Host $_.Exception.Message -ForegroundColor Red
    exit 1
} finally {
    $env:SELLER_BACKEND_DB_CONNECTION = $originalConnection
    Pop-Location
}
