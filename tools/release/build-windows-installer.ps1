# Run after flutter build windows --release, or pass a verified extracted bundle.
[CmdletBinding()]
param([string]$Payload = 'build/windows/x64/runner/Release')
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot/../..").Path
$Payload = (Resolve-Path -LiteralPath $Payload).Path
$out = (New-Item -ItemType Directory -Force -Path "$root/build/installer").FullName
$versionLine = Select-String -LiteralPath "$root/pubspec.yaml" -Pattern '^version: (\d+\.\d+\.\d+(?:-beta\.\d+)?)\+(\d+)$'
if (!$versionLine) { throw 'Expected a release or beta version in pubspec.yaml' }
$name = $versionLine.Matches[0].Groups[1].Value
$code = $versionLine.Matches[0].Groups[2].Value
$numeric = ($name -split '-')[0] + ".$code"
foreach ($file in 'ZAI-X.exe','flutter_windows.dll','data/app.so','data/icudtl.dat','data/flutter_assets/AssetManifest.bin') {
    if (!(Test-Path -LiteralPath "$Payload/$file" -PathType Leaf)) { throw "Missing $file" }
}
$app = (Get-Item -LiteralPath "$Payload/ZAI-X.exe").VersionInfo
if ($app.ProductVersion -ne "$name+$code") { throw "Unexpected app version: $($app.ProductVersion)" }

# Use the same portable compiler and Simplified Chinese resources locally and in CI.
$compiler = "$out/inno-7.1.1/ISCC.exe"
if (!(Test-Path -LiteralPath $compiler)) {
    $bootstrap = "$out/innosetup-7.1.1-x64.exe"
    Invoke-WebRequest -Uri 'https://github.com/jrsoftware/issrc/releases/download/is-7_1_1/innosetup-7.1.1-x64.exe' -OutFile $bootstrap
    if ((Get-FileHash -LiteralPath $bootstrap).Hash -ne '8a5a6711c3766a6e5fb74f280ba0e3551e719ce94538d901fdbd1f8f9920b3f0') {
        throw 'Inno Setup SHA-256 mismatch'
    }
    $argsList = '/PORTABLE=1 /CURRENTUSER /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /DIR="' + $out + '\inno-7.1.1"'
    $process = Start-Process -FilePath $bootstrap -ArgumentList $argsList -WindowStyle Hidden -PassThru -Wait
    if ($process.ExitCode -ne 0) { throw "Compiler setup failed: $($process.ExitCode)" }
}
& $compiler /Q "/O$out" "/DPayload=$Payload" "/DAppVersion=$name" "/DNumericVersion=$numeric" "$root/windows/packaging/setup.iss"
if ($LASTEXITCODE -ne 0) { throw "ISCC failed: $LASTEXITCODE" }
$setup = Get-Item -LiteralPath "$out/ZAI-X-windows-x64-Setup.exe"
if ($setup.VersionInfo.ProductVersion.Trim() -ne $name -or $setup.VersionInfo.FileVersionRaw.ToString() -ne $numeric) {
    throw "Installer version mismatch: $($setup.VersionInfo.ProductVersion) $($setup.VersionInfo.FileVersionRaw)"
}
Get-FileHash -LiteralPath $setup.FullName
