<#
.SYNOPSIS
  Register (or remove) MazeLab-LocalServers: keeps the Maze Lab dev server on the LAN running.
.DESCRIPTION
  One scheduled task, current user, no elevation. It runs run_local_servers.ps1 at logon and then every
  15 minutes as a heartbeat; each run starts only what is down, waits for a quiet D: before it does,
  and never kills anything. Its exit code is its measured status (see run_local_servers.ps1).

  -Unregister is the abort: it removes the task AND stops whatever listens on the Maze Lab block
  (41920-41939), so "until further notice" has a clean off switch.
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\register_local_servers.ps1
.EXAMPLE
  powershell -ExecutionPolicy Bypass -File scripts\register_local_servers.ps1 -Unregister
#>
[CmdletBinding()]
param([switch]$Unregister)

$ErrorActionPreference = 'Stop'
$TaskName = 'MazeLab-LocalServers'
$Launcher = Join-Path $PSScriptRoot 'run_local_servers.ps1'
$Block    = 41920..41939

function Get-BlockListeners {
    # All listeners, filtered here: -LocalPort throws when nothing matches, which would look like a
    # failed query. A failed query throws (ErrorActionPreference Stop) instead of reading as "none".
    @(Get-NetTCPConnection -State Listen | Where-Object { $Block -contains $_.LocalPort })
}

if ($Unregister) {
    # The off switch reports what it measured afterwards, never what it attempted (workspace rule 13).
    if (Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue) {
        Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
    }
    $pids = @(Get-BlockListeners | Select-Object -ExpandProperty OwningProcess -Unique)
    foreach ($p in $pids) { Stop-Process -Id $p -Force -Confirm:$false -ErrorAction SilentlyContinue }
    Start-Sleep -Seconds 2
    $taskLeft = [bool](Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue)
    $left = @(Get-BlockListeners)
    if ($taskLeft -or $left.Count -gt 0) {
        $ports = ($left | ForEach-Object { "$($_.LocalPort) (pid $($_.OwningProcess))" }) -join ', '
        Write-Host "NOT OFF: task still registered: $taskLeft; still listening: $(if ($ports) { $ports } else { 'none' })."
        exit 1
    }
    Write-Host "OFF (measured): $TaskName is not registered and nothing listens on 41920-41939 ($($pids.Count) process(es) stopped)."
    exit 0
}

$action = New-ScheduledTaskAction -Execute 'powershell.exe' `
    -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Launcher`""
$atLogon = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$heartbeat = New-ScheduledTaskTrigger -Once -At (Get-Date).AddMinutes(1) `
    -RepetitionInterval (New-TimeSpan -Minutes 15) -RepetitionDuration (New-TimeSpan -Days 3650)
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries `
    -StartWhenAvailable -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
$principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger @($atLogon, $heartbeat) `
    -Settings $settings -Principal $principal -Force `
    -Description 'Maze Lab local dev server (41920, LAN) -- heartbeat every 15 min; run_local_servers.ps1' | Out-Null
$state = (Get-ScheduledTask -TaskName $TaskName).State
Write-Host "Registered $TaskName (at logon + every 15 minutes); Task Scheduler reads it as $state."
if ($state -ne 'Ready' -and $state -ne 'Running') { exit 1 }
