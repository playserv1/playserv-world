# Installs playserv-world, the command-line tool of PlayServ, on Windows:
#
#   irm https://github.com/playserv1/playserv-world/releases/latest/download/install.ps1 | iex
#
# PLAYSERV_WORLD_VERSION  a version to install instead of the newest, for example 0.1.0
# PLAYSERV_WORLD_DIR      the folder to install into (default: %LOCALAPPDATA%\Programs\playserv-world)
& {
    $ErrorActionPreference = 'Stop'
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12

    if (-not [Environment]::Is64BitOperatingSystem) { throw 'playserv-world was not installed: it needs 64-bit Windows.' }

    $releases = 'https://github.com/playserv1/playserv-world/releases'
    $from = "$releases/latest/download"
    if ($env:PLAYSERV_WORLD_VERSION) { $from = "$releases/download/v" + $env:PLAYSERV_WORLD_VERSION.TrimStart('v') }
    if ($env:PLAYSERV_WORLD_DOWNLOAD) { $from = $env:PLAYSERV_WORLD_DOWNLOAD }
    $file = 'playserv-world-windows-x64.exe'

    $folder = Join-Path $env:LOCALAPPDATA 'Programs\playserv-world'
    if ($env:PLAYSERV_WORLD_DIR) { $folder = $env:PLAYSERV_WORLD_DIR }
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $temporary = Join-Path $folder ('download-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $temporary | Out-Null
    try {
        Write-Host "Downloading $file"
        $program = Join-Path $temporary 'playserv-world.exe'
        $sums = Join-Path $temporary 'SHA256SUMS'
        Invoke-WebRequest -UseBasicParsing -Uri "$from/SHA256SUMS" -OutFile $sums
        Invoke-WebRequest -UseBasicParsing -Uri "$from/$file" -OutFile $program

        $expected = Get-Content $sums | ForEach-Object { , ($_ -split '\s+') } | Where-Object { $_[1] -eq $file } | ForEach-Object { $_[0] }
        $stream = [IO.File]::OpenRead($program)
        try { $actual = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($stream)).Replace('-', '') }
        finally { $stream.Dispose() }
        if (-not $expected -or $actual -ne $expected) { throw 'playserv-world was not installed: the downloaded file is damaged. Run the command again.' }

        $installed = & $program version
        if ($LASTEXITCODE -ne 0) { throw 'playserv-world was not installed: the program does not start here.' }
        try { Move-Item -Force -Path $program -Destination (Join-Path $folder 'playserv-world.exe') }
        catch { throw "playserv-world was not installed: $folder\playserv-world.exe cannot be replaced. Close it if it is running, and run the command again." }
        Write-Host "Installed $installed in $folder"
    }
    finally { Remove-Item -Recurse -Force -Path $temporary -ErrorAction SilentlyContinue }

    if ($env:GITHUB_PATH) { [IO.File]::AppendAllText($env:GITHUB_PATH, "$folder`n") }
    else {
        # Read and written raw: other entries may hold names such as %USERPROFILE%
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
        try {
            $path = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
            if (($path -split ';') -notcontains $folder) {
                $key.SetValue('Path', (@($path.TrimEnd(';'), $folder) | Where-Object { $_ }) -join ';', 'ExpandString')
                # Setting any variable this way tells open programs that the environment has changed
                [Environment]::SetEnvironmentVariable('PLAYSERV_WORLD_INSTALLED', '1', 'User')
                [Environment]::SetEnvironmentVariable('PLAYSERV_WORLD_INSTALLED', $null, 'User')
            }
        }
        finally { $key.Dispose() }
    }
    if (($env:Path -split ';') -notcontains $folder) { $env:Path = "$folder;$env:Path" }
}
