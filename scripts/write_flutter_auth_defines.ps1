$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot '.env.local'
if (-not (Test-Path -LiteralPath $envFile)) {
  throw 'Missing .env.local. Add the public Neon Auth settings before launching MatCare.'
}

# Whitelist only public client settings. Never forward the full .env.local file.
$publicSettings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^(NEON_AUTH_BASE_URL|MATCARE_AUTH_GOOGLE_ENABLED|MATCARE_AUTH_APPLE_ENABLED|MATCARE_API_BASE_URL)=(.*)$') {
    $publicSettings[$Matches[1]] = $Matches[2].Trim()
  }
}

$apiBaseUrl = $publicSettings['MATCARE_API_BASE_URL']
if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) { $apiBaseUrl = 'http://localhost:8787' }

$authBaseUrl = $publicSettings['NEON_AUTH_BASE_URL']
if ([string]::IsNullOrWhiteSpace($authBaseUrl)) {
  throw 'NEON_AUTH_BASE_URL is missing from .env.local.'
}

$parsedAuthUrl = $null
if (-not [Uri]::TryCreate($authBaseUrl, [UriKind]::Absolute, [ref]$parsedAuthUrl) -or
    ($parsedAuthUrl.Scheme -ne 'https' -and -not $parsedAuthUrl.IsLoopback)) {
  throw 'NEON_AUTH_BASE_URL must be an HTTPS URL (localhost is allowed for development).'
}

$googleEnabled = $publicSettings['MATCARE_AUTH_GOOGLE_ENABLED']
$appleEnabled = $publicSettings['MATCARE_AUTH_APPLE_ENABLED']
if ([string]::IsNullOrWhiteSpace($googleEnabled)) { $googleEnabled = 'false' }
if ([string]::IsNullOrWhiteSpace($appleEnabled)) { $appleEnabled = 'false' }
if ($googleEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_AUTH_GOOGLE_ENABLED must be true or false.'
}
if ($appleEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_AUTH_APPLE_ENABLED must be true or false.'
}

$defines = [ordered]@{
  MATCARE_API_BASE_URL = $apiBaseUrl
  NEON_AUTH_BASE_URL = $authBaseUrl
  MATCARE_AUTH_GOOGLE_ENABLED = [bool]::Parse($googleEnabled)
  MATCARE_AUTH_APPLE_ENABLED = [bool]::Parse($appleEnabled)
}
$configDirectory = Join-Path $projectRoot 'config'
New-Item -ItemType Directory -Force -Path $configDirectory | Out-Null
$definesFile = Join-Path $configDirectory 'flutter_auth_defines.json'
$json = ConvertTo-Json -InputObject $defines
[System.IO.File]::WriteAllText(
  $definesFile,
  $json,
  [System.Text.UTF8Encoding]::new($false)
)

$dartConfigDirectory = Join-Path $projectRoot 'lib/config'
New-Item -ItemType Directory -Force -Path $dartConfigDirectory | Out-Null
$dartConfig = @"
/// Public defaults for local MatCare builds. OAuth credentials remain in Neon Auth.
class NeonAuthBuildConfig {
  const NeonAuthBuildConfig._();

  static const baseUrl = '$authBaseUrl';
  static const googleEnabled = $($googleEnabled.ToLowerInvariant());
  static const appleEnabled = $($appleEnabled.ToLowerInvariant());
}
"@
[System.IO.File]::WriteAllText(
  (Join-Path $dartConfigDirectory 'neon_auth_build_config.dart'),
  $dartConfig,
  [System.Text.UTF8Encoding]::new($false)
)

Write-Output 'Prepared public Neon Auth defines for Flutter.'
