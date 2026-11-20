$projectRoot = Split-Path -Parent $PSScriptRoot
$backendRoot = Join-Path $projectRoot "backend"
$healthUrl = "http://127.0.0.1:8787/api/health"
$stdoutPath = Join-Path $backendRoot ".wrangler-dev.out.log"
$stderrPath = Join-Path $backendRoot ".wrangler-dev.err.log"

try {
  $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
  if ($health.success -eq $true) { return }
} catch {
  # Start Wrangler below when the local API is not already healthy.
}

$npmCommand = Get-Command npm.cmd -ErrorAction SilentlyContinue
if (-not $npmCommand) {
  throw "Node.js/npm is required for Find Care. Install Node.js, then run this launch again."
}

# Bind the local Worker to the host's interfaces so Android emulators can
# reach it through 10.0.2.2. The launcher still connects through loopback.
Start-Process -FilePath $npmCommand.Source `
  -ArgumentList @("run", "dev", "--", "--ip", "0.0.0.0") `
  -WorkingDirectory $backendRoot `
  -WindowStyle Hidden `
  -RedirectStandardOutput $stdoutPath `
  -RedirectStandardError $stderrPath

$deadline = (Get-Date).AddSeconds(30)
do {
  Start-Sleep -Milliseconds 500
  try {
    $health = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 2
    if ($health.success -eq $true) { return }
  } catch {
    # Keep waiting while Wrangler starts.
  }
} while ((Get-Date) -lt $deadline)

throw "MatCare's local care API did not start. Check backend/.wrangler-dev.err.log for details."
