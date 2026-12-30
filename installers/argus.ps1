[CmdletBinding()]
param(
    [string]$Version = "0.2.1",
    [switch]$Uninstall
)

& {
    param(
        [string]$ReleaseVersion,
        [bool]$RemoveRequested
    )

    Set-StrictMode -Version Latest
    $ErrorActionPreference = "Stop"

    if ($PSVersionTable.PSVersion -lt [Version]"5.1") {
        throw "Argus requires PowerShell 5.1 or later."
    }
    if ($env:OS -ne "Windows_NT") {
        throw "This installer only supports Windows."
    }

    $nativeArchitecture = if ([string]::IsNullOrWhiteSpace($env:PROCESSOR_ARCHITEW6432)) {
        $env:PROCESSOR_ARCHITECTURE
    } else {
        $env:PROCESSOR_ARCHITEW6432
    }
    if ($nativeArchitecture.ToUpperInvariant() -ne "AMD64") {
        throw "This release only supports Windows x64; detected $nativeArchitecture."
    }

    $localAppData = $env:LOCALAPPDATA
    if ([string]::IsNullOrWhiteSpace($localAppData)) {
        throw "LOCALAPPDATA is not available."
    }

    $installDirectory = Join-Path $localAppData "Programs\Argus"
    $installedApplication = Join-Path $installDirectory "Argus.exe"
    $installedPackageJson = Join-Path $installDirectory "resources\argus\package.json"
    $installedCLI = Join-Path $installDirectory "resources\bin\argus.cmd"
    $installedSkill = Join-Path $installDirectory "resources\Skills\argus\SKILL.md"
    $uninstaller = Join-Path $installDirectory "Uninstall Argus.exe"

    function Get-InstalledArgusProcesses {
        param([string]$ApplicationPath)

        $results = @()
        $processes = @(Get-CimInstance -ClassName Win32_Process -Filter "Name='Argus.exe'" -ErrorAction SilentlyContinue)
        foreach ($proc in $processes) {
            if ([string]::IsNullOrWhiteSpace($proc.ExecutablePath)) {
                continue
            }
            if ([string]::Equals($proc.ExecutablePath, $ApplicationPath, [StringComparison]::OrdinalIgnoreCase)) {
                $results += [PSCustomObject]@{
                    Id           = [int]$proc.ProcessId
                    CreationDate = $proc.CreationDate
                    Path         = $proc.ExecutablePath
                }
            }
        }
        return $results
    }

    function Test-ProcessStillRunning {
        param([PSCustomObject]$Tracked)

        $proc = Get-CimInstance -ClassName Win32_Process -Filter ("ProcessId=" + $Tracked.Id) -ErrorAction SilentlyContinue
        if ($null -eq $proc) {
            return $false
        }
        if ($proc.CreationDate -ne $Tracked.CreationDate) {
            return $false
        }
        if ([string]::IsNullOrWhiteSpace($proc.ExecutablePath)) {
            return $false
        }
        return [string]::Equals($proc.ExecutablePath, $Tracked.Path, [StringComparison]::OrdinalIgnoreCase)
    }

    function Test-UninstallWorkRunning {
        param([string]$DirectoryPath)

        $prefix = $DirectoryPath.TrimEnd("\") + "\"
        $processes = @(Get-CimInstance -ClassName Win32_Process -ErrorAction SilentlyContinue)
        foreach ($proc in $processes) {
            $exePath = $proc.ExecutablePath
            if (-not [string]::IsNullOrWhiteSpace($exePath) -and $exePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
                return $true
            }
            $cmdLine = $proc.CommandLine
            if (-not [string]::IsNullOrWhiteSpace($cmdLine) -and $cmdLine.IndexOf("_?=", [StringComparison]::OrdinalIgnoreCase) -ge 0 -and $cmdLine.IndexOf($DirectoryPath, [StringComparison]::OrdinalIgnoreCase) -ge 0) {
                return $true
            }
        }
        return $false
    }

    if ($RemoveRequested) {
        if (-not (Test-Path -LiteralPath $uninstaller -PathType Leaf)) {
            if (Test-Path -LiteralPath $installDirectory) {
                throw "The installation exists but Uninstall Argus.exe is missing: $installDirectory"
            }
            Write-Output "Argus is not installed."
            return
        }

        $runningBefore = @(Get-InstalledArgusProcesses -ApplicationPath $installedApplication)
        $process = Start-Process -FilePath $uninstaller -ArgumentList "/S" -Wait -PassThru
        if ($process.ExitCode -ne 0) {
            throw "The uninstaller exited with code $($process.ExitCode)."
        }

        $quietChecks = 0
        for ($attempt = 0; $attempt -lt 240; $attempt++) {
            if (-not (Test-Path -LiteralPath $installDirectory)) {
                break
            }
            if (Test-UninstallWorkRunning -DirectoryPath $installDirectory) {
                $quietChecks = 0
            } else {
                $quietChecks++
                if ($quietChecks -ge 12) {
                    break
                }
            }
            Start-Sleep -Milliseconds 250
        }

        if (Test-Path -LiteralPath $installDirectory) {
            foreach ($tracked in $runningBefore) {
                if (Test-ProcessStillRunning -Tracked $tracked) {
                    throw "Argus could not be closed for uninstall. Quit Argus and run this command again."
                }
            }
            throw "The installation directory still exists after uninstall: $installDirectory"
        }

        Write-Output "Uninstalled Argus from $installDirectory (user data kept)."
        return
    }

    $ReleaseVersion = $ReleaseVersion.Trim().TrimStart("v")
    if ($ReleaseVersion -notmatch "^(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]{0,3})\.(0|[1-9][0-9]{0,3})$") {
        throw "The installer does not contain a valid release version."
    }

    $installerName = "argus-windows-x64-setup.exe"
    $releaseBaseUrl = "https://github.com/ssdev-labs/homebrew-tap/releases/download/argus-v$ReleaseVersion"
    $temporaryDirectory = Join-Path ([IO.Path]::GetTempPath()) ("argus-installer-" + [Guid]::NewGuid().ToString("N"))
    $installerPath = Join-Path $temporaryDirectory $installerName
    $checksumsPath = Join-Path $temporaryDirectory "SHA256SUMS.txt"

    $originalProgressPreference = $ProgressPreference
    $originalSecurityProtocol = [Net.ServicePointManager]::SecurityProtocol
    try {
        $ProgressPreference = "SilentlyContinue"
        [Net.ServicePointManager]::SecurityProtocol = $originalSecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

        New-Item -ItemType Directory -Path $temporaryDirectory | Out-Null
        Invoke-WebRequest -UseBasicParsing -Uri "$releaseBaseUrl/$installerName" -OutFile $installerPath
        Invoke-WebRequest -UseBasicParsing -Uri "$releaseBaseUrl/SHA256SUMS.txt" -OutFile $checksumsPath

        $checksumPattern = "^([0-9a-fA-F]{64})\s+\*?" + [Regex]::Escape($installerName) + "$"
        $checksumLines = @(Get-Content -LiteralPath $checksumsPath | Where-Object { $_ -match $checksumPattern })
        if ($checksumLines.Count -ne 1) {
            throw "SHA256SUMS.txt does not contain exactly one entry for $installerName."
        }
        $expectedHash = [Regex]::Match($checksumLines[0], $checksumPattern).Groups[1].Value
        $actualHash = (Get-FileHash -LiteralPath $installerPath -Algorithm SHA256).Hash
        if (-not [string]::Equals($expectedHash, $actualHash, [StringComparison]::OrdinalIgnoreCase)) {
            throw "SHA-256 mismatch for $installerName. Expected $expectedHash, got $actualHash."
        }

        $runningBefore = @(Get-InstalledArgusProcesses -ApplicationPath $installedApplication)
        $process = Start-Process -FilePath $installerPath -ArgumentList "/S" -Wait -PassThru
        if ($process.ExitCode -ne 0) {
            throw "The installer exited with code $($process.ExitCode)."
        }

        foreach ($tracked in $runningBefore) {
            if (Test-ProcessStillRunning -Tracked $tracked) {
                throw "Argus could not be closed for upgrade. Quit Argus and run this installer again."
            }
        }

        if (-not (Test-Path -LiteralPath $installedApplication -PathType Leaf)) {
            throw "The installed application is missing: $installedApplication"
        }
        if (-not (Test-Path -LiteralPath $installedPackageJson -PathType Leaf)) {
            throw "The installed package metadata is missing: $installedPackageJson"
        }
        if (-not (Test-Path -LiteralPath $installedCLI -PathType Leaf)) {
            throw "The installed CLI is missing: $installedCLI"
        }
        if (-not (Test-Path -LiteralPath $installedSkill -PathType Leaf)) {
            throw "The installed Agent Skill is missing: $installedSkill"
        }

        $installedMeta = Get-Content -LiteralPath $installedPackageJson -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($installedMeta.version -ne $ReleaseVersion) {
            throw "The installed Argus version is $($installedMeta.version); expected $ReleaseVersion."
        }

        Start-Process -FilePath $installedApplication
        Write-Output "Installed Argus $ReleaseVersion to $installDirectory"
    } finally {
        $ProgressPreference = $originalProgressPreference
        [Net.ServicePointManager]::SecurityProtocol = $originalSecurityProtocol
        if (Test-Path -LiteralPath $temporaryDirectory) {
            Remove-Item -LiteralPath $temporaryDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
} $Version $Uninstall.IsPresent
