param(
    [string]$EnvPath = (Join-Path (Split-Path -Parent $PSScriptRoot) '.env'),
    [string]$JsonPath,
    [string]$BaseUrl,
    [string]$Endpoint,
    [string]$ApiKey,
    [string]$SecretHeaderName
)

$ErrorActionPreference = 'Stop'

function Get-DotEnvValue {
    param(
        [string]$Path,
        [string]$Key
    )

    if (-not (Test-Path $Path)) {
        return $null
    }

    $line = Get-Content -Path $Path | Where-Object { $_ -match "^\s*$([regex]::Escape($Key))\s*=" } | Select-Object -First 1
    if (-not $line) {
        return $null
    }

    $value = ($line -split '=', 2)[1].Trim()
    if ($value.StartsWith('"') -and $value.EndsWith('"')) {
        $value = $value.Substring(1, $value.Length - 2)
    }
    if ($value.StartsWith("'") -and $value.EndsWith("'")) {
        $value = $value.Substring(1, $value.Length - 2)
    }

    return $value
}

if (-not $BaseUrl) { $BaseUrl = Get-DotEnvValue -Path $EnvPath -Key 'ORDS_BASE_URL' }
if (-not $Endpoint) { $Endpoint = Get-DotEnvValue -Path $EnvPath -Key 'ORDS_ENDPOINT' }
if (-not $ApiKey) { $ApiKey = Get-DotEnvValue -Path $EnvPath -Key 'ORDS_API_KEY' }
if (-not $JsonPath) { $JsonPath = Get-DotEnvValue -Path $EnvPath -Key 'JSON_PATH' }
if (-not $SecretHeaderName) { $SecretHeaderName = Get-DotEnvValue -Path $EnvPath -Key 'ORDS_API_KEY_HEADER' }
if (-not $SecretHeaderName) { $SecretHeaderName = 'x-api-key' }

if (-not $BaseUrl) {
    throw 'The ORDS base URL is required. Set ORDS_BASE_URL in .env.'
}

if (-not $Endpoint) {
    throw 'The ORDS endpoint path is required. Set ORDS_ENDPOINT in .env.'
}

if (-not $JsonPath -or -not (Test-Path $JsonPath)) {
    throw "JSON data file not found: $JsonPath"
}

if (-not $ApiKey) {
    Write-Warning 'No ORDS API key provided. Continuing without an auth header.'
}

$source = Get-Content -Raw -Path $JsonPath | ConvertFrom-Json
if (-not $source.items) {
    Write-Host 'No items found in the NCEI export data.'
    return
}

$baseUri = $BaseUrl.TrimEnd('/')
$apiUri = $baseUri.TrimEnd('/') + '/' + $Endpoint.TrimStart('/')
$headers = @{}

if ($ApiKey) {
    $headers[$SecretHeaderName] = $ApiKey
}

$count = 0
foreach ($item in $source.items) {
    $record = [ordered]@{
        s2n_id = [string]$item.s2n_id
        status = [string]$item.status
        accession_link = [string]($item.accession_link)
        email_date = [string]($item.email_date)
    }

    try {
        Invoke-RestMethod -Method Post -Uri $apiUri -Headers $headers -Body ($record | ConvertTo-Json -Compress) -ContentType 'application/json' -ErrorAction Stop | Out-Null
        $count++
        Write-Host "Synced $($item.s2n_id) status=$($item.status)"
    }
    catch {
        Write-Error "Failed to sync $($item.s2n_id): $($_.Exception.Message)"
    }
}

Write-Host "Processed $count record(s) from $JsonPath"
