<#
.SYNOPSIS
  Keep the Maze Lab local server up (web dev server on the LAN). Idempotent heartbeat.
.DESCRIPTION
  Owner's decision, 2026-10-03: leave the Maze Lab dev server running "until further notice" so the
  owner can test progress from a phone or tablet at home while work lands. Same pattern as
  finese-finance (scripts\run_local_servers.ps1 there).

  Each run asks the server for its page. A server that answers is left alone, whoever started it.
  A server that does not answer is started (hidden, logs under .local\logs\local-servers\) once D:
  is quiet enough, and counts as started only when it answers. Nothing is ever killed here. One
  heartbeat line per run goes to .local\logs\local-servers\heartbeat.jsonl.

  Every status is a measurement taken in this run, and the exit code says the same thing, so Task
  Scheduler's "Last Run Result" is honest (workspace rule 13,
  D:\GDrive\proj-mgmt\docs\instruments-must-measure.md):

    0   up        the server answered HTTP 200 on http://127.0.0.1:<port>/ in this run
                  (status `started` when this run started it and then saw it answer)
    75  deferred  the server is down and D: is over its ceiling (active > -MaxDiskActive % or
                  response > -MaxDiskMs ms), or the machine booted under -SettleMin minutes ago:
                  starting Vite now would add to the disk load, so the next heartbeat tries again
    1   down      the start failed or the server never answered; the port is held but nothing
                  answers; node is missing; or the start was deferred -EscalateAfter times in a
                  row (an outage, not pacing)
    2   unknown   a reading failed (disk counters, boot time, port list or the heartbeat log);
                  nothing was started

  Catch-up after the machine was off: Windows starts the at-logon run and the missed heartbeat
  together with every other missed task. A run that finds the server down measures uptime and D:
  first and defers while either is not settled, so Vite's start-up reads never join that burst.
  A run that finds the server up does no disk work at all.

  Ports (block 41920-41939, claimed in D:\GDrive\proj-mgmt\inventory\local-ports.md):
    41920  web dev server  0.0.0.0  (LAN)  Vite with hot reload: shows whatever is checked out, so
                                           it follows the work branch while a work item is in progress
                                           and `develop`/`main` once it is merged.

  Registered as the MazeLab-LocalServers scheduled task by register_local_servers.ps1 (which is also
  the off switch: -Unregister).
#>
[CmdletBinding()]
param(
    # Ceilings from D:\GDrive\proj-mgmt\inventory\local-resources.md.
    [int]$MaxDiskActive = 70,
    [int]$MaxDiskMs = 20,
    [int]$SettleMin = 10,
    [int]$EscalateAfter = 3,
    [int]$AnswerWaitSec = 150
)

$ErrorActionPreference = 'Stop'

$RepoRoot  = Split-Path -Parent $PSScriptRoot
$Web       = Join-Path $RepoRoot 'apps\web'
$LogDir    = Join-Path $RepoRoot '.local\logs\local-servers'
$Heartbeat = Join-Path $LogDir 'heartbeat.jsonl'

# Stable interpreter path (fnm's per-shell node path changes every shell, so it can't be used here).
$Node = Join-Path $env:APPDATA 'fnm\node-versions\v22.23.2\installation\node.exe'

$server = @{ Name = 'web'; Port = 41920; Exe = $Node; Cwd = $Web;
    Args = @('node_modules/vite/bin/vite.js', '--port', '41920', '--strictPort', '--host', '0.0.0.0');
    Env  = @{ NODE_OPTIONS = '--use-system-ca' } }

$EXIT = @{ up = 0; started = 0; deferred = 75; down = 1; unknown = 2 }

# HTTP status of a GET, or 0 when nothing answered (refused, reset or timed out): a measurement
# either way. Anything else unexpected propagates and becomes `unknown`.
function Get-HttpStatus([string]$Url, [int]$TimeoutSec = 10) {
    $req = [System.Net.HttpWebRequest]::Create($Url)
    $req.Proxy = $null
    $req.Timeout = $TimeoutSec * 1000
    try {
        $resp = $req.GetResponse()
        $code = [int]$resp.StatusCode
        $resp.Close()
        return $code
    } catch {
        # PowerShell wraps exceptions from .NET calls; find the WebException underneath.
        $ex = $_.Exception
        while ($ex -and -not ($ex -is [System.Net.WebException])) { $ex = $ex.InnerException }
        if (-not $ex) { throw }
        if ($ex.Response) { $code = [int]$ex.Response.StatusCode; $ex.Response.Close(); return $code }
        return 0
    }
}

# Is anything listening on the port? Lists all listeners (never empty on a running machine) and
# filters here, because Get-NetTCPConnection -LocalPort throws when nothing matches, which would
# be indistinguishable from a failed query.
function Test-Listening([int]$Port) {
    $all = @(Get-NetTCPConnection -State Listen -ErrorAction Stop)
    if ($all.Count -eq 0) { throw 'the listener query returned nothing' }
    return [bool]($all | Where-Object { $_.LocalPort -eq $Port })
}

# D: active % and average response (ms) over three one-second samples.
function Measure-DiskD {
    $s = Get-Counter -Counter @('\LogicalDisk(D:)\% Idle Time', '\LogicalDisk(D:)\Avg. Disk sec/Transfer') `
        -SampleInterval 1 -MaxSamples 3 -ErrorAction Stop
    $idle = @($s.CounterSamples | Where-Object { $_.Path -like '*% idle time' } | ForEach-Object CookedValue)
    $secs = @($s.CounterSamples | Where-Object { $_.Path -like '*avg. disk sec/transfer' } | ForEach-Object CookedValue)
    if ($idle.Count -eq 0 -or $secs.Count -eq 0) { throw 'the D: counters returned no samples' }
    $active = [math]::Max(0, [math]::Round(100 - ($idle | Measure-Object -Average).Average, 1))
    $ms = [math]::Round(1000 * ($secs | Measure-Object -Average).Average, 1)
    return @{ active = $active; ms = $ms }
}

# How many runs in a row, ending with the last one, deferred the start.
function Get-DeferredInARow {
    if (-not (Test-Path $Heartbeat)) { return 0 }
    $lines = @(Get-Content -Path $Heartbeat -Tail 50 -ErrorAction Stop)
    $n = 0
    for ($i = $lines.Count - 1; $i -ge 0; $i--) {
        $beat = $lines[$i] | ConvertFrom-Json
        if ($beat.servers.web.status -eq 'deferred') { $n++ } else { break }
    }
    return $n
}

$beat = [ordered]@{ ts = (Get-Date).ToUniversalTime().ToString('o') }
$web = [ordered]@{ port = $server.Port; status = 'unknown'; detail = '' }
$url = "http://127.0.0.1:$($server.Port)/"

try {
    New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
    $web.http = Get-HttpStatus $url
    if ($web.http -eq 200) {
        $web.status = 'up'
        $web.detail = "answered 200 on $url"
    } elseif (Test-Listening $server.Port) {
        # Something holds the port but does not serve the page; starting a second Vite would fail on
        # --strictPort, and nothing is killed here.
        $web.status = 'down'
        $web.detail = "port $($server.Port) is held but $url answered $($web.http) (0 = no answer)"
    } elseif (-not (Test-Path $server.Exe)) {
        $web.status = 'down'
        $web.detail = "node not found at $($server.Exe)"
    } else {
        $boot = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).LastBootUpTime
        $web.uptimeMin = [math]::Round(((Get-Date) - $boot).TotalMinutes, 1)
        $disk = Measure-DiskD
        $web.diskActivePct = $disk.active
        $web.diskMs = $disk.ms
        $busy = @()
        if ($web.uptimeMin -lt $SettleMin) { $busy += "booted $($web.uptimeMin) min ago (settle $SettleMin)" }
        if ($disk.active -gt $MaxDiskActive) { $busy += "D: $($disk.active)% active (ceiling $MaxDiskActive)" }
        if ($disk.ms -gt $MaxDiskMs) { $busy += "D: $($disk.ms) ms response (ceiling $MaxDiskMs)" }
        if ($busy.Count -gt 0) {
            $web.deferredInARow = (Get-DeferredInARow) + 1
            $web.status = 'deferred'
            $web.detail = 'not started: ' + ($busy -join '; ')
            if ($web.deferredInARow -ge $EscalateAfter) {
                # Still recorded as `deferred` (so the count keeps growing), but the exit code says outage.
                $web.detail += "; deferred $($web.deferredInARow) runs in a row: the server is down"
            }
        } else {
            $saved = @{}
            foreach ($k in $server.Env.Keys) {
                $saved[$k] = [Environment]::GetEnvironmentVariable($k, 'Process')
                [Environment]::SetEnvironmentVariable($k, $server.Env[$k], 'Process')
            }
            try {
                $proc = Start-Process -FilePath $server.Exe -ArgumentList $server.Args -WorkingDirectory $server.Cwd `
                    -WindowStyle Hidden -PassThru `
                    -RedirectStandardOutput (Join-Path $LogDir "$($server.Name).log") `
                    -RedirectStandardError  (Join-Path $LogDir "$($server.Name).err")
            } finally {
                foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k], 'Process') }
            }
            $null = $proc.Handle   # keeps the handle, so ExitCode is readable after an early exit
            $web.pid = $proc.Id
            $deadline = (Get-Date).AddSeconds($AnswerWaitSec)
            do {
                Start-Sleep -Seconds 3
                $web.http = Get-HttpStatus $url
            } while ($web.http -ne 200 -and -not $proc.HasExited -and (Get-Date) -lt $deadline)
            if ($web.http -eq 200) {
                $web.status = 'started'
                $web.detail = "started pid $($proc.Id); answered 200 on $url"
            } elseif ($proc.HasExited) {
                $web.status = 'down'
                $web.detail = "vite exited with code $($proc.ExitCode) before answering; see $($server.Name).err"
            } else {
                $web.status = 'down'
                $web.detail = "started pid $($proc.Id) but no answer on $url within $AnswerWaitSec s (left running)"
            }
        }
    }
} catch {
    $web.status = 'unknown'
    $web.detail = "a reading failed, nothing started: $($_.Exception.Message)"
}

$code = $EXIT[$web.status]
if ($web.status -eq 'deferred' -and $web.deferredInARow -ge $EscalateAfter) { $code = $EXIT.down }
$beat.servers = [ordered]@{ web = $web }
$beat.exit = $code
$line = $beat | ConvertTo-Json -Compress -Depth 4
try {
    Add-Content -Path $Heartbeat -Value $line -Encoding UTF8 -ErrorAction Stop
} catch {
    Write-Error "could not write the heartbeat line ($($_.Exception.Message)): $line"
    exit $EXIT.unknown
}
Write-Output $line
exit $code
