# Claude Neon Alerts - remove the hooks (files are left in place; delete <ClaudeDir>\neon-alerts yourself if you want)
#   powershell -ExecutionPolicy Bypass -File uninstall.ps1
param([string]$ClaudeDir = (Join-Path $env:USERPROFILE '.claude'))
$ErrorActionPreference = 'Stop'
$settingsPath = Join-Path $ClaudeDir 'settings.json'
if (-not (Test-Path $settingsPath)) { Write-Host 'no settings.json - nothing to do'; exit 0 }
$raw = [IO.File]::ReadAllText($settingsPath, [Text.Encoding]::UTF8)
$Utf8 = New-Object Text.UTF8Encoding $false
[IO.File]::WriteAllText("$settingsPath.neon-alerts-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')", $raw, $Utf8)
$settings = $raw | ConvertFrom-Json
if ($settings.hooks) {
  foreach ($name in @($settings.hooks.PSObject.Properties.Name)) {
    $keep = @(@($settings.hooks.$name) | Where-Object { ($_ | ConvertTo-Json -Depth 20 -Compress) -notmatch 'neon-alerts' })
    if ($keep.Count) { $settings.hooks | Add-Member -NotePropertyName $name -NotePropertyValue $keep -Force }
    else { $settings.hooks.PSObject.Properties.Remove($name) }
  }
}
[IO.File]::WriteAllText($settingsPath, ($settings | ConvertTo-Json -Depth 50), $Utf8)
Write-Host 'Neon alert hooks removed. Restart Claude Code sessions.'
