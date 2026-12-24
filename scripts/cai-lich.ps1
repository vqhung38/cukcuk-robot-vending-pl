# Cài lịch báo cáo vào Windows Task Scheduler. -Xem: chỉ xem trước. -Go: gỡ lịch.
param([switch]$Xem, [switch]$Go)
$ErrorActionPreference = 'Stop'
$name = 'SaasTeam-BaoCao'
$root = Split-Path -Parent $PSScriptRoot

if ($Go) {
    Unregister-ScheduledTask -TaskName $name -Confirm:$false
    Write-Output 'Đã gỡ lịch.'
    return
}
$c = @{}
Get-Content -LiteralPath (Join-Path $root 'team\lich-bao-cao.conf') -Encoding UTF8 | ForEach-Object {
    if ($_ -match '^\s*([A-Z_]+)\s*=\s*(.+?)\s*$') { $c[$Matches[1]] = $Matches[2] }
}
if ($c.TAN_SUAT -eq 'gio') {
    $n = [int]$c.CACH_GIO
    if ($n -lt 1 -or $n -gt 12) { throw 'CACH_GIO phải từ 1 đến 12' }
    $trigger = New-ScheduledTaskTrigger -Once -At (Get-Date).AddHours($n) -RepetitionInterval (New-TimeSpan -Hours $n)
    $mota = "mỗi $n giờ"
} else {
    if ($c.GIO -notmatch '^([01]?\d|2[0-3]):[0-5]\d$') { throw 'GIO phải dạng HH:MM' }
    $at = [datetime]::ParseExact($c.GIO, 'H:mm', [Globalization.CultureInfo]::InvariantCulture)
    if ($c.TAN_SUAT -eq 'ngay') {
        $trigger = New-ScheduledTaskTrigger -Daily -At $at
        $mota = "hằng ngày lúc $($c.GIO)"
    } elseif ($c.TAN_SUAT -eq 'tuan') {
        if ($c.THU -notmatch '^[1-7]$') { throw 'THU phải từ 1 đến 7' }
        $day = [DayOfWeek]([int]$c.THU % 7)
        $trigger = New-ScheduledTaskTrigger -Weekly -DaysOfWeek $day -At $at
        $mota = "hằng tuần, $day lúc $($c.GIO)"
    } else { throw 'TAN_SUAT phải là gio, ngay hoặc tuan' }
}
if ($Xem) { Write-Output "Lịch sẽ cài: $mota"; return }

if (-not (Get-Command claude -ErrorAction SilentlyContinue)) { throw 'Không tìm thấy lệnh claude. Cài Claude Code CLI trước.' }
$script = Join-Path $PSScriptRoot 'bao-cao.ps1'
$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
Register-ScheduledTask -TaskName $name -Action $action -Trigger $trigger -Settings $settings -Force | Out-Null
Write-Output "Đã cài lịch: $mota"
