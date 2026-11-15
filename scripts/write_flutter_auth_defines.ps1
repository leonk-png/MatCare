$ErrorActionPreference = 'Stop'

$projectRoot = Split-Path -Parent $PSScriptRoot
$envFile = Join-Path $projectRoot '.env.local'
if (-not (Test-Path -LiteralPath $envFile)) {
  throw 'Missing .env.local. Add the public Clerk settings before launching MatCare.'
}

# Whitelist only public client settings. Never forward the full .env.local file.
$publicSettings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
  if ($line -match '^(CLERK_PUBLISHABLE_KEY|VITE_CLERK_PUBLISHABLE_KEY|MATCARE_AUTH_GOOGLE_ENABLED|MATCARE_AUTH_APPLE_ENABLED|MATCARE_ACCOUNT_CREATION_ENABLED|MATCARE_ACCOUNT_DELETION_ENABLED|MATCARE_API_BASE_URL)=(.*)$') {
    $publicSettings[$Matches[1]] = $Matches[2].Trim()
  }
}

$apiBaseUrl = $publicSettings['MATCARE_API_BASE_URL']
if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) { $apiBaseUrl = 'http://127.0.0.1:8787' }

$clerkPublishableKey = if (![string]::IsNullOrWhiteSpace($publicSettings['CLERK_PUBLISHABLE_KEY'])) {
  $publicSettings['CLERK_PUBLISHABLE_KEY']
} else {
  $publicSettings['VITE_CLERK_PUBLISHABLE_KEY']
}
if ([string]::IsNullOrWhiteSpace($clerkPublishableKey)) {
  throw 'CLERK_PUBLISHABLE_KEY is missing from .env.local.'
}

if ($clerkPublishableKey -notmatch '^pk_(test|live)_[A-Za-z0-9_-]+$') {
  throw 'CLERK_PUBLISHABLE_KEY must be a Clerk publishable key.'
}

$googleEnabled = $publicSettings['MATCARE_AUTH_GOOGLE_ENABLED']
$appleEnabled = $publicSettings['MATCARE_AUTH_APPLE_ENABLED']
$accountCreationEnabled = $publicSettings['MATCARE_ACCOUNT_CREATION_ENABLED']
$accountDeletionEnabled = $publicSettings['MATCARE_ACCOUNT_DELETION_ENABLED']
if ([string]::IsNullOrWhiteSpace($googleEnabled)) { $googleEnabled = 'false' }
if ([string]::IsNullOrWhiteSpace($appleEnabled)) { $appleEnabled = 'false' }
if ([string]::IsNullOrWhiteSpace($accountCreationEnabled)) { $accountCreationEnabled = 'false' }
if ([string]::IsNullOrWhiteSpace($accountDeletionEnabled)) { $accountDeletionEnabled = 'false' }
if ($googleEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_AUTH_GOOGLE_ENABLED must be true or false.'
}
if ($appleEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_AUTH_APPLE_ENABLED must be true or false.'
}
if ($accountCreationEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_ACCOUNT_CREATION_ENABLED must be true or false.'
}
if ($accountDeletionEnabled -notmatch '^(?i:true|false)$') {
  throw 'MATCARE_ACCOUNT_DELETION_ENABLED must be true or false.'
}

$defines = [ordered]@{
  MATCARE_API_BASE_URL = $apiBaseUrl
  CLERK_PUBLISHABLE_KEY = $clerkPublishableKey
  MATCARE_AUTH_GOOGLE_ENABLED = [bool]::Parse($googleEnabled)
  MATCARE_AUTH_APPLE_ENABLED = [bool]::Parse($appleEnabled)
  MATCARE_ACCOUNT_CREATION_ENABLED = [bool]::Parse($accountCreationEnabled)
  MATCARE_ACCOUNT_DELETION_ENABLED = [bool]::Parse($accountDeletionEnabled)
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

Write-Output 'Prepared public Clerk settings for Flutter.'
