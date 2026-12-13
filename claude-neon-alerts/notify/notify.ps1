# Claude Neon Alerts - Claude Code hook script (Windows PowerShell 5.1+)
# Shows a neon popup in the center of the screen (+ optional Telegram message)
# when Claude finishes, asks you something, or waits for your permission.
#
#  -Event stop          : turn ended -> "Done", or "Waiting for your answer" if the last line is a question
#  -Event notification  : permission_prompt / elicitation_dialog
#  -Event pretool       : AskUserQuestion / ExitPlanMode / start_session (offer)
#  -Event test          : test popup (-Kind done|ask|permission|notice, -Preview <png> to only render an image)
#  -Event send          : called by the chat tool (chat/chat_notify_mcp.py): -Kind, -Title/-Msg/-Folder in base64
#  -Event chatid        : print Telegram chat ids (send any message to your bot first)
#  -Event popup / tg    : internal
#
# Settings: config.env next to this file (LANG, TELEGRAM_BOT_TOKEN, TELEGRAM_CHAT_ID, SOUND).
# Never paste your bot token into a chat. Put it in config.env yourself.
param(
  [string]$Event = 'test',
  [string]$Kind = 'done',
  [string]$Title = '',
  [string]$Msg = '',
  [string]$Folder = '',
  [string]$Preview = '',
  [switch]$NoTelegram
)

$ErrorActionPreference = 'SilentlyContinue'
$Self = $MyInvocation.MyCommand.Path
$Dir = Split-Path -Parent $Self
$LogFile = Join-Path $Dir 'notify.log'

# ---------------- settings ----------------
$Cfg = @{ LANG = 'auto'; TELEGRAM_BOT_TOKEN = ''; TELEGRAM_CHAT_ID = ''; SOUND = 'on'; SKIP_TALK_ONLY = 'on' }
$CfgFile = Join-Path $Dir 'config.env'
if (Test-Path $CfgFile) {
  foreach ($line in [IO.File]::ReadAllLines($CfgFile, [Text.Encoding]::UTF8)) {
    $l = $line.Trim()
    if ($l -and -not $l.StartsWith('#') -and $l.Contains('=')) {
      $k, $v = $l.Split('=', 2); $Cfg[$k.Trim()] = $v.Trim().Trim('"')
    }
  }
}
$script:UseKorean = if ($Cfg.LANG -eq 'ko') { $true } elseif ($Cfg.LANG -eq 'en') { $false } else { ((Get-UICulture).Name -like 'ko*') -or ((Get-Culture).Name -like 'ko*') }
function L([string]$koText, [string]$enText) { if ($script:UseKorean) { $koText } else { $enText } }

# Colors per kind (C = main, C2 = accent)
$Themes = @{
  done       = @{ Label = (L '작업 완료' 'Done');                     Tg = '✅'; Sym = 'check'; C = @(57, 255, 136);  C2 = @(0, 229, 255) }
  ask        = @{ Label = (L '답을 기다려요' 'Waiting for you');       Tg = '💬'; Sym = '?';     C = @(0, 229, 255);   C2 = @(178, 102, 255) }
  permission = @{ Label = (L '허락이 필요해요' 'Permission needed');   Tg = '🙋'; Sym = '!';     C = @(255, 62, 165);  C2 = @(255, 176, 32) }
  notice     = @{ Label = (L '알림' 'Notice');                         Tg = '🔔'; Sym = 'i';     C = @(178, 102, 255); C2 = @(255, 62, 165) }
}

function Write-NotifyLog([string]$t) {
  try { Add-Content -Path $LogFile -Value ("{0} {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $t) -Encoding UTF8 } catch {}
}
function To-B64([string]$s) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)) }
function From-B64([string]$s) { if (-not $s) { return '' }; try { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($s)) } catch { $s } }

# Strip markdown (bold, code, tables, links, headings) -> array of lines
function Get-CleanLines([string]$s) {
  $out = New-Object System.Collections.ArrayList
  $inCode = $false
  foreach ($raw in ($s -split "`r?`n")) {
    $l = $raw.Trim()
    if ($l -match '^```') { $inCode = -not $inCode; continue }
    if ($inCode) { continue }
    if ($l -match '^\|' -or $l -match '^[-=|: ]{3,}$') { continue }
    $l = $l -replace '^#+\s*', '' -replace '^\s*[-*+]\s+', '· ' -replace '\*\*', '' -replace '__', '' -replace '`', ''
    $l = $l -replace '\[([^\]]+)\]\([^)]+\)', '$1'
    if ($l) { [void]$out.Add($l) }
  }
  return , $out.ToArray()
}
function Get-Short([string]$s, [int]$n) {
  if (-not $s) { return '' }
  $s = ($s -replace '\s+', ' ').Trim()
  if ($s.Length -gt $n) { return $s.Substring(0, $n) + '…' }
  return $s
}
function Read-HookInput {
  try {
    [Console]::InputEncoding = [Text.Encoding]::UTF8
    $raw = [Console]::In.ReadToEnd()
    if ($raw) { return $raw | ConvertFrom-Json }
  } catch {}
  return $null
}
function Get-FolderName($d) {
  try { if ($d.cwd) { $n = Split-Path -Leaf $d.cwd; if ($n -like 'scratch-*') { return (L '폴더 없음' 'no folder') }; return $n } } catch {}
  return 'Claude'
}

# Did this turn (since the user's last message) use a real work tool? $false = talk-only answer.
# When unsure, returns $true so an alert is never lost.
$LightTools = @('mcp__ccd_turn__update_plan', 'ToolSearch', 'TodoWrite', 'mcp__chat-notify__notify')
function Test-TurnHadWork([string]$path) {
  try {
    if (-not $path -or -not (Test-Path -LiteralPath $path)) { return $true }
    $fs = [IO.File]::Open($path, 'Open', 'Read', 'ReadWrite')
    try {
      $n = [Math]::Min($fs.Length, 4MB); [void]$fs.Seek(-$n, 'End')
      $buf = New-Object byte[] $n; [void]$fs.Read($buf, 0, $n)
    } finally { $fs.Close() }
    $rows = [Text.Encoding]::UTF8.GetString($buf) -split "`n"
    for ($i = $rows.Count - 1; $i -ge 0; $i--) {
      $r = $rows[$i].Trim(); if (-not $r) { continue }
      try { $o = $r | ConvertFrom-Json } catch { continue }
      $c = $o.message.content
      if ($o.type -eq 'assistant' -and $c) {
        foreach ($x in @($c)) { if ($x.type -eq 'tool_use' -and ($LightTools -notcontains [string]$x.name)) { return $true } }
      } elseif ($o.type -eq 'user') {
        if ($c -is [string]) { return $false }
        $isResult = $false; foreach ($x in @($c)) { if ($x.type -eq 'tool_result') { $isResult = $true } }
        if (-not $isResult) { return $false }
      }
    }
    return $true
  } catch { return $true }
}

# Popup and Telegram run in separate hidden processes so the hook returns at once
function Start-Popup([string]$K, [string]$T, [string]$B, [string]$F) {
  try {
    $a = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$Self`" -Event popup -Kind $K -Title $(To-B64 $T) -Msg $(To-B64 $B) -Folder $(To-B64 $F)"
    Start-Process -FilePath 'powershell.exe' -ArgumentList $a -WindowStyle Hidden
    Write-NotifyLog "popup($K): $T"
  } catch { Write-NotifyLog "popup fail: $_" }
}
function Start-Telegram([string]$K, [string]$T, [string]$B, [string]$F) {
  if ($NoTelegram -or -not $Cfg.TELEGRAM_BOT_TOKEN -or -not $Cfg.TELEGRAM_CHAT_ID) { return }
  $text = "$($Themes[$K].Tg) $T · $F`n`n$B"
  $a = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Self`" -Event tg -Msg $(To-B64 $text)"
  Start-Process -FilePath 'powershell.exe' -ArgumentList $a -WindowStyle Hidden
}
function Send-TelegramNow([string]$Text) {
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $json = @{ chat_id = $Cfg.TELEGRAM_CHAT_ID; text = $Text } | ConvertTo-Json -Compress
    $bytes = [Text.Encoding]::UTF8.GetBytes($json)
    $r = Invoke-RestMethod -Uri "https://api.telegram.org/bot$($Cfg.TELEGRAM_BOT_TOKEN)/sendMessage" -Method Post -Body $bytes -ContentType 'application/json; charset=utf-8' -TimeoutSec 15
    Write-NotifyLog ("telegram: " + $(if ($r.ok) { 'sent' } else { 'not ok' }))
  } catch { Write-NotifyLog "telegram fail: $($_.Exception.Message)" }
}
function Send-All([string]$K, [string]$T, [string]$B, [string]$F) {
  if (-not $T) { $T = $Themes[$K].Label }
  Start-Popup $K $T $B $F
  Start-Telegram $K $T $B $F
}

# ---------------- neon drawing ----------------
function New-RoundPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
  $p = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
  $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
  $p.CloseFigure(); return $p
}
function Col([int[]]$c, [int]$a = 255) { [System.Drawing.Color]::FromArgb($a, $c[0], $c[1], $c[2]) }

# NOTE: PowerShell variable names ignore case ($t == $T). Keep local names distinct from parameters.
function Draw-Neon($g, [float]$W, [float]$H, [float]$s, $th, [string]$T, [string]$B, [string]$F, [string]$Time) {
  $g.SmoothingMode = 'AntiAlias'
  $g.TextRenderingHint = 'AntiAliasGridFit'
  $C = $th.C; $C2 = $th.C2
  $bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF($W, $H)), [System.Drawing.Color]::FromArgb(255, 16, 16, 30), [System.Drawing.Color]::FromArgb(255, 5, 5, 12))
  $g.FillRectangle($bgBrush, 0, 0, $W, $H)
  $glowPath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $glowPath.AddEllipse(-160 * $s, -200 * $s, 520 * $s, 460 * $s)
  $pg = New-Object System.Drawing.Drawing2D.PathGradientBrush($glowPath)
  $pg.CenterColor = (Col $C 55); $pg.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
  $g.FillPath($pg, $glowPath)
  # neon border glowing inward
  $inset = 7 * $s
  $borderPath = New-RoundPath $inset $inset ($W - 2 * $inset) ($H - 2 * $inset) (18 * $s)
  foreach ($i in 9..1) { $g.DrawPath((New-Object System.Drawing.Pen((Col $C ([int](10 + (10 - $i) * 4))), [float]($i * 2.2 * $s))), $borderPath) }
  $grad = New-Object System.Drawing.Drawing2D.LinearGradientBrush((New-Object System.Drawing.PointF(0, 0)), (New-Object System.Drawing.PointF($W, $H)), (Col $C), (Col $C2))
  $g.DrawPath((New-Object System.Drawing.Pen($grad, [float](2.2 * $s))), $borderPath)

  $fontName = if ($script:UseKorean) { 'Malgun Gothic' } else { 'Segoe UI' }
  $smallFont = New-Object System.Drawing.Font($fontName, [float](14 * $s), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawString('CLAUDE', $smallFont, (New-Object System.Drawing.SolidBrush((Col $C))), [float](40 * $s), [float](30 * $s))
  $cw = $g.MeasureString('CLAUDE', $smallFont).Width
  $g.DrawString("·  $F", $smallFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 150, 150, 175))), [float](40 * $s + $cw), [float](30 * $s))

  # icon circle
  $cx = 78 * $s; $cy = 118 * $s; $rad = 32 * $s
  foreach ($i in 6..1) { $g.DrawEllipse((New-Object System.Drawing.Pen((Col $C ([int](14 + (7 - $i) * 8))), [float]($i * 2.4 * $s))), $cx - $rad, $cy - $rad, 2 * $rad, 2 * $rad) }
  $g.FillEllipse((New-Object System.Drawing.SolidBrush((Col $C 40))), $cx - $rad, $cy - $rad, 2 * $rad, 2 * $rad)
  $g.DrawEllipse((New-Object System.Drawing.Pen((Col $C), [float](2.5 * $s))), $cx - $rad, $cy - $rad, 2 * $rad, 2 * $rad)
  if ($th.Sym -eq 'check') {
    $pk = New-Object System.Drawing.Pen((Col $C), [float](5 * $s)); $pk.StartCap = 'Round'; $pk.EndCap = 'Round'; $pk.LineJoin = 'Round'
    $g.DrawLines($pk, [System.Drawing.PointF[]]@((New-Object System.Drawing.PointF(($cx - 13 * $s), ($cy + 1 * $s))), (New-Object System.Drawing.PointF(($cx - 3 * $s), ($cy + 11 * $s))), (New-Object System.Drawing.PointF(($cx + 15 * $s), ($cy - 10 * $s)))))
  } else {
    $sfSym = New-Object System.Drawing.StringFormat; $sfSym.Alignment = 'Center'; $sfSym.LineAlignment = 'Center'
    $symFont = New-Object System.Drawing.Font('Segoe UI', [float](34 * $s), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
    $g.DrawString($th.Sym, $symFont, (New-Object System.Drawing.SolidBrush((Col $C))), (New-Object System.Drawing.RectangleF(($cx - $rad), ($cy - $rad + 1 * $s), (2 * $rad), (2 * $rad))), $sfSym)
  }

  # title with glow
  $titlePath = New-Object System.Drawing.Drawing2D.GraphicsPath
  $titlePath.AddString($T, (New-Object System.Drawing.FontFamily($fontName)), [int][System.Drawing.FontStyle]::Bold, [float](30 * $s), (New-Object System.Drawing.PointF((128 * $s), (98 * $s))), [System.Drawing.StringFormat]::GenericTypographic)
  foreach ($i in 4..1) { $pn = New-Object System.Drawing.Pen((Col $C ([int](18 + (5 - $i) * 10))), [float]($i * 3 * $s)); $pn.LineJoin = 'Round'; $g.DrawPath($pn, $titlePath) }
  $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 245, 255, 250))), $titlePath)

  # body
  $bodyFont = New-Object System.Drawing.Font($fontName, [float](17 * $s), [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
  $sfBody = New-Object System.Drawing.StringFormat; $sfBody.Trimming = 'EllipsisWord'
  $g.DrawString($B, $bodyFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 215, 218, 232))), (New-Object System.Drawing.RectangleF((130 * $s), (150 * $s), ($W - 175 * $s), (88 * $s))), $sfBody)

  # time + OK button
  $g.DrawString($Time, $smallFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 120, 120, 145))), [float](40 * $s), [float]($H - 52 * $s))
  $bw = 150 * $s; $bh = 46 * $s; $bx = $W - $bw - 36 * $s; $by = $H - $bh - 30 * $s
  $btnPath = New-RoundPath $bx $by $bw $bh ($bh / 2)
  foreach ($i in 4..1) { $g.DrawPath((New-Object System.Drawing.Pen((Col $C ([int](20 + (5 - $i) * 12))), [float]($i * 2.5 * $s))), $btnPath) }
  $g.FillPath($grad, $btnPath)
  $sfBtn = New-Object System.Drawing.StringFormat; $sfBtn.Alignment = 'Center'; $sfBtn.LineAlignment = 'Center'
  $btnFont = New-Object System.Drawing.Font($fontName, [float](17 * $s), [System.Drawing.FontStyle]::Bold, [System.Drawing.GraphicsUnit]::Pixel)
  $g.DrawString((L '확인' 'OK'), $btnFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 8, 8, 16))), (New-Object System.Drawing.RectangleF($bx, $by, $bw, $bh)), $sfBtn)
}

function Show-Popup([string]$K, [string]$T, [string]$B, [string]$F) {
  Add-Type -AssemblyName System.Windows.Forms
  Add-Type -AssemblyName System.Drawing
  if (-not $Themes.ContainsKey($K)) { $K = 'notice' }
  $th = $Themes[$K]
  if (-not $T) { $T = $th.Label }
  $time = Get-Date -Format 'HH:mm'

  if ($Preview) {
    $s = 1.5; $W = [int](720 * $s); $H = [int](300 * $s)
    $bmp = New-Object System.Drawing.Bitmap($W, $H)
    Draw-Neon ([System.Drawing.Graphics]::FromImage($bmp)) $W $H $s $th $T $B $F $time
    $bmp.Save($Preview, [System.Drawing.Imaging.ImageFormat]::Png)
    return
  }

  try { Add-Type -TypeDefinition 'using System;using System.Runtime.InteropServices;public static class NeonWin{[DllImport("user32.dll")]public static extern bool SetProcessDPIAware();[DllImport("user32.dll")]public static extern bool SetForegroundWindow(IntPtr h);[DllImport("user32.dll")]public static extern bool ShowWindow(IntPtr h,int c);[DllImport("user32.dll")]public static extern bool BringWindowToTop(IntPtr h);}' } catch {}
  try { [void][NeonWin]::SetProcessDPIAware() } catch {}
  $s = [System.Drawing.Graphics]::FromHwnd([IntPtr]::Zero).DpiX / 96.0

  # Do NOT fade in with Opacity=0 + timer: the timer may never tick and the window stays invisible.
  $script:win = New-Object System.Windows.Forms.Form
  $script:win.Text = "Claude · $T"
  $script:win.FormBorderStyle = 'None'
  $script:win.StartPosition = 'CenterScreen'
  $script:win.TopMost = $true
  $script:win.ShowInTaskbar = $true
  $script:win.AutoScaleMode = 'None'
  $script:win.ClientSize = New-Object System.Drawing.Size([int](720 * $s), [int](300 * $s))
  $script:win.BackColor = [System.Drawing.Color]::Black
  $script:win.KeyPreview = $true
  $script:win.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'NonPublic,Instance').SetValue($script:win, $true, $null)
  $script:win.Region = New-Object System.Drawing.Region((New-RoundPath 0 0 $script:win.ClientSize.Width $script:win.ClientSize.Height (24 * $s)))
  $script:pp = @{ s = $s; th = $th; T = $T; B = $B; F = $F; time = $time }
  $script:win.Add_Paint({ param($sender, $e) $p = $script:pp; Draw-Neon $e.Graphics $script:win.ClientSize.Width $script:win.ClientSize.Height $p.s $p.th $p.T $p.B $p.F $p.time })
  $script:win.Add_MouseClick({ $script:win.Close() })
  $script:win.Add_KeyDown({ param($sender, $e) if ($e.KeyCode -in 'Enter', 'Escape', 'Space') { $script:win.Close() } })
  $script:win.Add_Shown({
    $h = $script:win.Handle
    [void][NeonWin]::ShowWindow($h, 5)
    $script:win.TopMost = $false; $script:win.TopMost = $true
    [void][NeonWin]::BringWindowToTop($h); [void][NeonWin]::SetForegroundWindow($h)
    $script:win.Activate()
    if ($Cfg.SOUND -ne 'off') { [System.Media.SystemSounds]::Asterisk.Play() }
  })
  [void]$script:win.ShowDialog()
}

# ---------------- events ----------------
switch ($Event) {
  'popup' { Show-Popup $Kind (From-B64 $Title) (From-B64 $Msg) (From-B64 $Folder) }
  'tg' { Send-TelegramNow (From-B64 $Msg) }
  'stop' {
    $d = Read-HookInput
    if ($d -and $d.stop_hook_active) { exit 0 }
    $folder = Get-FolderName $d
    $lines = Get-CleanLines ([string]$d.last_assistant_message)
    $lastLine = if ($lines.Count) { $lines[$lines.Count - 1] } else { '' }
    if ($lastLine -match '[?？]\s*$') {
      Send-All 'ask' (L 'Claude가 물어봐요' 'Claude has a question') (Get-Short $lastLine 140) $folder
    } elseif ($Cfg.SKIP_TALK_ONLY -ne 'off' -and -not (Test-TurnHadWork ([string]$d.transcript_path))) {
      Write-NotifyLog 'stop skip: talk only'
    } else {
      $b = Get-Short ($lines -join ' ') 140
      if (-not $b) { $b = (L '작업이 끝났어요. 확인해 주세요.' 'Claude finished. Take a look.') }
      Send-All 'done' $Themes.done.Label $b $folder
    }
  }
  'notification' {
    $d = Read-HookInput
    $folder = Get-FolderName $d
    $m = Get-Short ([string]$d.message) 140
    switch ([string]$d.notification_type) {
      'permission_prompt' { Send-All 'permission' $Themes.permission.Label $m $folder }
      'elicitation_dialog' { Send-All 'ask' (L '입력을 기다려요' 'Waiting for your input') $m $folder }
      default { Write-NotifyLog "notification skip: $($d.notification_type)" }
    }
  }
  'pretool' {
    $d = Read-HookInput
    $folder = Get-FolderName $d
    $tn = [string]$d.tool_name
    $ti = $d.tool_input
    if ($tn -eq 'AskUserQuestion') {
      $q = ''; try { $q = [string]$ti.questions[0].question } catch {}
      Send-All 'ask' (L '선택을 기다려요' 'Pick an option') (Get-Short $q 140) $folder
    } elseif ($tn -eq 'ExitPlanMode') {
      Send-All 'ask' (L '계획 승인을 기다려요' 'Plan needs approval') (L '계획을 확인하고 승인해 주세요.' 'Review the plan and approve it.') $folder
    } elseif ($tn -like '*start_session' -and [string]$ti.initiation -eq 'offer') {
      Send-All 'ask' (L '새 세션을 열까요?' 'Open a new session?') (Get-Short ("" + $ti.title) 140) $folder
    }
  }
  'send' {
    # from the chat tool (Claude desktop app chat): -Kind -Title(b64) -Msg(b64) -Folder(b64)
    $k = if ($Themes.ContainsKey($Kind)) { $Kind } else { 'done' }
    $m = Get-Short ((Get-CleanLines (From-B64 $Msg)) -join ' ') 140
    $f = From-B64 $Folder; if (-not $f) { $f = (L '채팅' 'Chat') }
    Send-All $k (From-B64 $Title) $m $f
  }
  'chatid' {
    if (-not $Cfg.TELEGRAM_BOT_TOKEN) { Write-Host (L 'config.env에 TELEGRAM_BOT_TOKEN을 먼저 넣어 주세요.' 'Put TELEGRAM_BOT_TOKEN in config.env first.'); exit 1 }
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $r = Invoke-RestMethod -Uri "https://api.telegram.org/bot$($Cfg.TELEGRAM_BOT_TOKEN)/getUpdates" -TimeoutSec 15
    $ids = $r.result | Where-Object { $_.message } | ForEach-Object { "$($_.message.chat.id)  $($_.message.chat.first_name)$($_.message.chat.title)" } | Select-Object -Unique
    if ($ids) { $ids } else { Write-Host (L '봇에게 아무 메시지나 먼저 보내 주세요.' 'Send any message to your bot first.') }
  }
  'test' {
    $samples = @{
      done       = @($Themes.done.Label, (L '쇼츠 3편 렌더링이 끝났어요. 결과 폴더를 확인해 주세요.' 'Rendered 3 videos. Check the output folder.'))
      ask        = @((L '선택을 기다려요' 'Pick an option'), (L '설정 파일을 이 방식으로 바꿀까요?' 'Should I switch the config to this layout?'))
      permission = @($Themes.permission.Label, (L 'Claude가 PowerShell 명령을 실행하려고 해요. 허락해 주세요.' 'Claude wants to run a PowerShell command. Please allow it.'))
      notice     = @($Themes.notice.Label, (L '알림 테스트입니다.' 'This is a test notice.'))
    }
    if (-not $samples.ContainsKey($Kind)) { $Kind = 'done' }
    $sm = $samples[$Kind]
    $folder = if ($Folder) { $Folder } else { 'my-project' }
    if ($Preview) { Show-Popup $Kind $sm[0] $sm[1] $folder }
    else { Send-All $Kind $sm[0] $sm[1] $folder }
  }
}
exit 0
