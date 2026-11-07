param(
  [string]$Device = "chrome"
)

$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot ".env.local"
if (-not (Test-Path -LiteralPath $envFile)) {
  throw "Missing .env.local. Configure Neon with 'neon deploy' first."
}

# Read only the public Flutter settings. Never forward the full .env.local,
# which also contains server credentials.
$publicSettings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^(NEON_AUTH_BASE_URL|MATCARE_AUTH_GOOGLE_ENABLED|MATCARE_AUTH_APPLE_ENABLED|MATCARE_API_BASE_URL)=(.*)$') {
    $publicSettings[$Matches[1]] = $Matches[2].Trim()
  }
}

$apiBaseUrl = $publicSettings["MATCARE_API_BASE_URL"]
if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) { $apiBaseUrl = "http://localhost:8787" }

$authBaseUrl = $publicSettings["NEON_AUTH_BASE_URL"]
if ([string]::IsNullOrWhiteSpace($authBaseUrl)) {
  throw "NEON_AUTH_BASE_URL is missing from .env.local."
}

$googleEnabled = $publicSettings["MATCARE_AUTH_GOOGLE_ENABLED"]
$appleEnabled = $publicSettings["MATCARE_AUTH_APPLE_ENABLED"]
if ([string]::IsNullOrWhiteSpace($googleEnabled)) { $googleEnabled = "false" }
if ([string]::IsNullOrWhiteSpace($appleEnabled)) { $appleEnabled = "false" }
if ($googleEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_AUTH_GOOGLE_ENABLED must be true or false."
}
if ($appleEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_AUTH_APPLE_ENABLED must be true or false."
}

$flutterArgs = @(
  "--dart-define=MATCARE_API_BASE_URL=$apiBaseUrl",
  "--dart-define=NEON_AUTH_BASE_URL=$authBaseUrl",
  "--dart-define=MATCARE_AUTH_GOOGLE_ENABLED=$googleEnabled",
  "--dart-define=MATCARE_AUTH_APPLE_ENABLED=$appleEnabled"
)

Push-Location $projectRoot
try {
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'ensure_care_api.ps1')
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to start MatCare's local care API."
  }
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'write_flutter_auth_defines.ps1')
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to prepare Neon Auth build settings."
  }
  npm run build:auth-bridge
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to build the Neon Auth web bridge."
  }
  & flutter run -d $Device @flutterArgs
  if ($LASTEXITCODE -ne 0) {
    throw "Flutter run failed."
  }
} finally {
  Pop-Location
}
