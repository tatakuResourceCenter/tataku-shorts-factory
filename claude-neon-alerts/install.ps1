# Claude Neon Alerts - installer (Windows PowerShell 5.1+)
#   powershell -ExecutionPolicy Bypass -File install.ps1
# Options:
#   -ClaudeDir <path>   Claude Code config folder (default: %USERPROFILE%\.claude)
#   -NoTest             do not show the test popup at the end
#   -Chat               also connect the chat tool to the Claude desktop app (needs Python 3)
#   -DesktopConfig <p>  path of claude_desktop_config.json (default: found automatically)
# What it does:
#   1) copies notify\notify.ps1 to <ClaudeDir>\neon-alerts\
#   2) creates <ClaudeDir>\neon-alerts\config.env (only if missing)
#   3) backs up settings.json, then adds 3 hooks (Stop, Notification, PreToolUse)
#      Running it again replaces only its own hooks. Your other hooks are kept.
#   4) copies the skill to <ClaudeDir>\skills\claude-neon-alerts\
#   5) (-Chat) copies chat\chat_notify_mcp.py and adds "chat-notify" to claude_desktop_config.json (backup first)
#   6) shows a test popup
param(
  [string]$ClaudeDir = (Join-Path $env:USERPROFILE '.claude'),
  [switch]$NoTest,
  [switch]$Chat,
  [string]$DesktopConfig = ''
)
$ErrorActionPreference = 'Stop'
$Repo = Split-Path -Parent $MyInvocation.MyCommand.Path
$Utf8Bom = New-Object Text.UTF8Encoding $true
$Utf8 = New-Object Text.UTF8Encoding $false

$Target = Join-Path $ClaudeDir 'neon-alerts'
New-Item -ItemType Directory -Force $Target | Out-Null

# 1) script (saved with BOM so Windows PowerShell 5.1 reads non-English text correctly)
$src = [IO.File]::ReadAllText((Join-Path $Repo 'notify\notify.ps1'), [Text.Encoding]::UTF8)
[IO.File]::WriteAllText((Join-Path $Target 'notify.ps1'), $src, $Utf8Bom)

# 2) config
$cfg = Join-Path $Target 'config.env'
if (-not (Test-Path $cfg)) {
  Copy-Item (Join-Path $Repo 'notify\config.example.env') $cfg
  Write-Host "created $cfg"
}

# 3) hooks
$settingsPath = Join-Path $ClaudeDir 'settings.json'
if (Test-Path $settingsPath) {
  $raw = [IO.File]::ReadAllText($settingsPath, [Text.Encoding]::UTF8)
  $backup = "$settingsPath.neon-alerts-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
  [IO.File]::WriteAllText($backup, $raw, $Utf8)
  Write-Host "backup: $backup"
  $settings = if ($raw.Trim()) { $raw | ConvertFrom-Json } else { New-Object PSObject }
} else {
  $settings = New-Object PSObject
}
if (-not ($settings.PSObject.Properties.Name -contains 'hooks') -or -not $settings.hooks) {
  $settings | Add-Member -NotePropertyName hooks -NotePropertyValue (New-Object PSObject) -Force
}

$scriptPath = Join-Path $Target 'notify.ps1'
function Set-NeonHook([string]$EventName, [string]$Matcher, [string]$Arg) {
  $list = New-Object System.Collections.ArrayList
  $existing = $settings.hooks.$EventName
  if ($existing) {
    foreach ($e in @($existing)) {
      if (($e | ConvertTo-Json -Depth 20 -Compress) -notmatch 'neon-alerts') { [void]$list.Add($e) }
    }
  }
  $entry = [ordered]@{}
  if ($Matcher) { $entry.matcher = $Matcher }
  $entry.hooks = @([ordered]@{
      type    = 'command'
      command = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$scriptPath`" -Event $Arg"
      timeout = 15
    })
  [void]$list.Add([pscustomobject]$entry)
  $settings.hooks | Add-Member -NotePropertyName $EventName -NotePropertyValue ($list.ToArray()) -Force
}
Set-NeonHook 'Stop' '' 'stop'
Set-NeonHook 'Notification' 'permission_prompt|elicitation_dialog' 'notification'
Set-NeonHook 'PreToolUse' 'AskUserQuestion|ExitPlanMode|mcp__ccd_session__start_session' 'pretool'

$json = $settings | ConvertTo-Json -Depth 50
[IO.File]::WriteAllText($settingsPath, $json, $Utf8)
$null = [IO.File]::ReadAllText($settingsPath) | ConvertFrom-Json   # check it still parses
Write-Host "hooks added to $settingsPath"

# 4) skill
$skillDst = Join-Path $ClaudeDir 'skills\claude-neon-alerts'
New-Item -ItemType Directory -Force $skillDst | Out-Null
Copy-Item (Join-Path $Repo 'skills\claude-neon-alerts\SKILL.md') $skillDst -Force
Write-Host "skill copied to $skillDst"

# 5) chat tool for the Claude desktop app (optional)
if ($Chat) {
  Copy-Item (Join-Path $Repo 'chat\chat_notify_mcp.py') $Target -Force
  $py = $null
  foreach ($c in @('python', 'py')) { $cmd = Get-Command $c -ErrorAction SilentlyContinue; if ($cmd -and $cmd.Source -notlike '*WindowsApps*') { $py = $cmd.Source; break } }
  if (-not $py) { Write-Warning 'Python 3 not found. Install Python, then run install.ps1 -Chat again.' }
  else {
    if (-not $DesktopConfig) {
      $cands = @((Join-Path $env:APPDATA 'Claude\claude_desktop_config.json'))
      $cands += @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Packages') -Directory -Filter 'Claude*' -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName 'LocalCache\Roaming\Claude\claude_desktop_config.json' })
      $cands += @(Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Claude-Data') -Recurse -Filter 'claude_desktop_config.json' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
      $DesktopConfig = $cands | Where-Object { Test-Path $_ } | Select-Object -First 1
      if (-not $DesktopConfig) { $DesktopConfig = $cands[0] }
    }
    New-Item -ItemType Directory -Force (Split-Path -Parent $DesktopConfig) | Out-Null
    if (Test-Path $DesktopConfig) {
      $draw = [IO.File]::ReadAllText($DesktopConfig, [Text.Encoding]::UTF8)
      [IO.File]::WriteAllText("$DesktopConfig.neon-alerts-backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')", $draw, $Utf8)
      $dc = if ($draw.Trim()) { $draw | ConvertFrom-Json } else { New-Object PSObject }
    } else { $dc = New-Object PSObject }
    if (-not ($dc.PSObject.Properties.Name -contains 'mcpServers') -or -not $dc.mcpServers) {
      $dc | Add-Member -NotePropertyName mcpServers -NotePropertyValue (New-Object PSObject) -Force
    }
    $srv = [pscustomobject]@{ command = $py; args = @((Join-Path $Target 'chat_notify_mcp.py')) }
    $dc.mcpServers | Add-Member -NotePropertyName 'chat-notify' -NotePropertyValue $srv -Force
    [IO.File]::WriteAllText($DesktopConfig, ($dc | ConvertTo-Json -Depth 50), $Utf8)
    $null = [IO.File]::ReadAllText($DesktopConfig) | ConvertFrom-Json
    Write-Host "chat tool added to $DesktopConfig  (quit and reopen the Claude desktop app)"
  }
}

# 6) test
if (-not $NoTest) {
  & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $scriptPath -Event test -Kind done -NoTelegram
  Write-Host 'A test popup should now be in the center of your screen. Click it to close.'
}
Write-Host 'Done. New Claude Code sessions will use the alerts (restart open sessions to be sure).'
