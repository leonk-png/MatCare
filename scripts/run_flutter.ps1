param(
  [string]$Device = "chrome"
)

$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot ".env.local"
if (-not (Test-Path -LiteralPath $envFile)) {
  throw "Missing .env.local. Add the public Clerk publishable key first."
}

# Read only the public Flutter settings. Never forward the full .env.local,
# which also contains server credentials.
$publicSettings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^(CLERK_PUBLISHABLE_KEY|VITE_CLERK_PUBLISHABLE_KEY|MATCARE_AUTH_GOOGLE_ENABLED|MATCARE_AUTH_APPLE_ENABLED|MATCARE_ACCOUNT_CREATION_ENABLED|MATCARE_ACCOUNT_DELETION_ENABLED|MATCARE_API_BASE_URL)=(.*)$') {
    $publicSettings[$Matches[1]] = $Matches[2].Trim()
  }
}

$apiBaseUrl = $publicSettings["MATCARE_API_BASE_URL"]
if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) {
  $apiBaseUrl = if ($Device -match '^(?i:android)|^emulator-') {
    "http://10.0.2.2:8787"
  } else {
    "http://127.0.0.1:8787"
  }
}

$clerkPublishableKey = if (![string]::IsNullOrWhiteSpace($publicSettings["CLERK_PUBLISHABLE_KEY"])) {
  $publicSettings["CLERK_PUBLISHABLE_KEY"]
} else {
  $publicSettings["VITE_CLERK_PUBLISHABLE_KEY"]
}
if ([string]::IsNullOrWhiteSpace($clerkPublishableKey)) {
  throw "CLERK_PUBLISHABLE_KEY is missing from .env.local."
}

$googleEnabled = $publicSettings["MATCARE_AUTH_GOOGLE_ENABLED"]
$appleEnabled = $publicSettings["MATCARE_AUTH_APPLE_ENABLED"]
$accountCreationEnabled = $publicSettings["MATCARE_ACCOUNT_CREATION_ENABLED"]
$accountDeletionEnabled = $publicSettings["MATCARE_ACCOUNT_DELETION_ENABLED"]
if ([string]::IsNullOrWhiteSpace($googleEnabled)) { $googleEnabled = "false" }
if ([string]::IsNullOrWhiteSpace($appleEnabled)) { $appleEnabled = "false" }
if ([string]::IsNullOrWhiteSpace($accountCreationEnabled)) { $accountCreationEnabled = "false" }
if ([string]::IsNullOrWhiteSpace($accountDeletionEnabled)) { $accountDeletionEnabled = "false" }
if ($googleEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_AUTH_GOOGLE_ENABLED must be true or false."
}
if ($appleEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_AUTH_APPLE_ENABLED must be true or false."
}
if ($accountCreationEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_ACCOUNT_CREATION_ENABLED must be true or false."
}
if ($accountDeletionEnabled -notmatch '^(?i:true|false)$') {
  throw "MATCARE_ACCOUNT_DELETION_ENABLED must be true or false."
}

$flutterArgs = @(
  "--dart-define=MATCARE_API_BASE_URL=$apiBaseUrl",
  "--dart-define=CLERK_PUBLISHABLE_KEY=$clerkPublishableKey",
  "--dart-define=MATCARE_AUTH_GOOGLE_ENABLED=$googleEnabled",
  "--dart-define=MATCARE_AUTH_APPLE_ENABLED=$appleEnabled",
  "--dart-define=MATCARE_ACCOUNT_CREATION_ENABLED=$accountCreationEnabled",
  "--dart-define=MATCARE_ACCOUNT_DELETION_ENABLED=$accountDeletionEnabled"
)

Push-Location $projectRoot
try {
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'ensure_care_api.ps1')
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to start MatCare's local care API."
  }
  & powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'write_flutter_auth_defines.ps1')
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to prepare Clerk build settings."
  }
  npm run build:auth-bridge
  if ($LASTEXITCODE -ne 0) {
    throw "Failed to build the Clerk web bridge."
  }
  & flutter run -d $Device @flutterArgs
  if ($LASTEXITCODE -ne 0) {
    throw "Flutter run failed."
  }
} finally {
  Pop-Location
}
