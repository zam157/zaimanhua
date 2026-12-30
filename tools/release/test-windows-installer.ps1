# Test the actual distributable. Never replace an existing installation.
[CmdletBinding()]
param([string]$Payload = 'build/windows/x64/runner/Release')
$ErrorActionPreference = 'Stop'
$Payload = (Resolve-Path -LiteralPath $Payload).Path
$out = (Resolve-Path "$PSScriptRoot/../../build/installer").Path
$setup = Get-Item -LiteralPath "$out/ZAI-X-windows-x64-Setup.exe"
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{14561271-8DA7-4DB6-9749-5C473F134B3F}_is1'
if (Test-Path -LiteralPath $key) { throw 'ZAI-X is already installed. Use a clean Windows account.' }
$shortcut = Join-Path ([Environment]::GetFolderPath('Programs')) '再漫画X.lnk'
if (Test-Path -LiteralPath $shortcut) { throw 'Start menu shortcut already exists. Use a clean Windows account.' }
$dir = Join-Path $out "smoke $([guid]::NewGuid())"
$options = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
function Invoke-SetupCheck([string]$File, [string]$Options) {
    $process = Start-Process -WindowStyle Hidden -Wait -PassThru -FilePath $File -ArgumentList $Options
    if ($process.ExitCode -ne 0) { throw "Setup exited with $($process.ExitCode)" }
}
try {
    foreach ($pass in 1,2) {
        $arguments = "$options /TASKS=`"`" /LOG=`"$out\install-$pass.log`""
        if ($pass -eq 1) { $arguments += " /DIR=`"$dir`"" }
        Invoke-SetupCheck $setup.FullName $arguments
        $entry = Get-ItemProperty -LiteralPath $key
        if (!(Test-Path -LiteralPath $shortcut)) { throw 'Start menu shortcut missing' }
        if ($entry.InstallLocation.TrimEnd('\') -ne $dir -or
            $entry.DisplayVersion -ne $setup.VersionInfo.ProductVersion.Trim()) {
            throw 'Unexpected installation directory or version'
        }
        foreach ($file in Get-ChildItem -LiteralPath $Payload -File -Recurse) {
            $target = Join-Path $dir $file.FullName.Substring($Payload.Length + 1)
            if ((Get-FileHash -LiteralPath $file.FullName).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
                throw "Unexpected file: $target"
            }
        }
        if ($pass -eq 1) {
            Set-Content -LiteralPath "$dir/retain.txt" -Value 'retain'
            # Simulate a changed asset to verify replacement during upgrade.
            Set-Content -LiteralPath "$dir/data/icudtl.dat" -Value 'old'
        }
        Write-Host "Install pass $pass verified"
    }
} finally {
    if ((Test-Path -LiteralPath "$dir/unins000.exe") -and
        (Get-ItemProperty -LiteralPath $key).InstallLocation.TrimEnd('\') -eq $dir) {
        Invoke-SetupCheck "$dir/unins000.exe" "$options /LOG=`"$out\uninstall.log`""
    }
}
if ((Test-Path -LiteralPath $key) -or (Test-Path -LiteralPath $shortcut) -or
    (Test-Path -LiteralPath "$dir/ZAI-X.exe") -or
    (Get-Content -LiteralPath "$dir/retain.txt") -ne 'retain') {
    throw 'Uninstall verification failed'
}
Remove-Item -LiteralPath "$dir/retain.txt"
if (!(Get-ChildItem -LiteralPath $dir -Force)) { Remove-Item -LiteralPath $dir }
Write-Host 'Uninstall verified'
