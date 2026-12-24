# Tạo báo cáo bằng Claude Code (không tương tác), lưu file và gửi Telegram/Slack nếu có cấu hình.
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
New-Item -ItemType Directory -Force 'team\bao-cao' | Out-Null
$log = 'team\bao-cao\lich.log'

$lines = & claude -p '/bao-cao chi-in' --permission-mode dontAsk --allowedTools 'Read,Glob,Grep,Bash(git log *)'
$ok = $?
$text = ($lines -join "`n").Trim()
if ($ok -and $text) {
    $file = "team\bao-cao\$(Get-Date -Format 'yyyy-MM-dd-HHmm').md"
    Set-Content -LiteralPath $file -Value $text -Encoding UTF8
    Add-Content $log "$(Get-Date -Format s) OK $file"
} else {
    Add-Content $log "$(Get-Date -Format s) LOI $text"
    $ok = $false
    $text = "Đội agent: KHÔNG tạo được báo cáo lúc $(Get-Date -Format 'HH:mm dd/MM'). Xem team\bao-cao\lich.log"
}

# Bí mật để ngoài thư mục dự án
$cfg = @{}
$secrets = Join-Path $HOME '.config\saas-team\bi-mat.env'
if (Test-Path -LiteralPath $secrets) {
    Get-Content -LiteralPath $secrets | ForEach-Object {
        if ($_ -match '^\s*([A-Z_]+)\s*=\s*(.+?)\s*$') { $cfg[$Matches[1]] = $Matches[2].Trim('"') }
    }
}
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
function Send-Json($url, $obj) {
    $bytes = [Text.Encoding]::UTF8.GetBytes(($obj | ConvertTo-Json))
    try { Invoke-RestMethod -Uri $url -Method Post -ContentType 'application/json; charset=utf-8' -Body $bytes | Out-Null }
    catch { Add-Content $log "$(Get-Date -Format s) LOI gui: $($_.Exception.GetType().Name)" }
}
if ($cfg.TELEGRAM_BOT_TOKEN -and $cfg.TELEGRAM_CHAT_ID) {
    $short = $text.Substring(0, [Math]::Min(4000, $text.Length))
    Send-Json "https://api.telegram.org/bot$($cfg.TELEGRAM_BOT_TOKEN)/sendMessage" @{ chat_id = $cfg.TELEGRAM_CHAT_ID; text = $short }
}
if ($cfg.SLACK_WEBHOOK_URL) { Send-Json $cfg.SLACK_WEBHOOK_URL @{ text = $text } }
if (-not $ok) { exit 1 }
