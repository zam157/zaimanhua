# Run on the Windows account that created the fork's signing key.
# Without -Upload this only checks the local PKCS12 store.
[CmdletBinding()]
param([switch]$Upload)

$ErrorActionPreference = 'Stop'
$repo = 'zam157/zaimanhua'
$targetRepo = "github.com/$repo"
$base = Join-Path $HOME 'AppData\Local\ZAI-X\signing\zaix-fork-release'
$store = "$base.p12"
$secure = [IO.File]::ReadAllText("$base-password.dpapi").Trim() | ConvertTo-SecureString
try {
    $env:ZAIX_CHECK_PASSWORD = [Net.NetworkCredential]::new('', $secure).Password
    $info = & keytool '-J-Duser.language=en' '-J-Duser.country=US' -list -v -keystore $store -storetype PKCS12 -storepass:env ZAIX_CHECK_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'Cannot read signing store' }
    $aliases = @($info | Select-String '^Alias name: (.+)$')
    $digest = '41978be3aad47d729332caa7116804d1b7f068e13ff7d349a21bd470eae2c609'
    if ($aliases.Count -ne 1 -or !($info -match 'PrivateKeyEntry') -or
        !(($info -replace ':','') -match "SHA256\s+$digest$")) {
        throw 'Expected exactly one key matching the installed fork certificate'
    }
    Write-Output 'Local signing certificate verified.'
    if (!$Upload) { return }

    $values = @{
        ZAI_KEYSTORE_BASE64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($store))
        ZAI_KEY_ALIAS = $aliases[0].Matches[0].Groups[1].Value
        ZAI_STORE_PASSWORD = $env:ZAIX_CHECK_PASSWORD
        ZAI_KEY_PASSWORD = $env:ZAIX_CHECK_PASSWORD
    }
    $env:ZAIX_CHECK_PASSWORD = $null
    $cli = (Get-Command gh.exe -CommandType Application).Source
    $target = & $cli repo view $targetRepo --json nameWithOwner --jq .nameWithOwner
    if ($LASTEXITCODE -ne 0 -or $target -ne $repo) { throw 'Check gh auth login and repository access' }
    foreach ($name in $values.Keys) {
        # Avoid PowerShell's trailing CRLF and keep secrets out of process arguments.
        $start = [Diagnostics.ProcessStartInfo]::new($cli, "secret set $name --repo $targetRepo --app actions")
        $start.UseShellExecute = $false
        $start.RedirectStandardInput = $true
        $process = [Diagnostics.Process]::Start($start)
        try {
            $bytes = [Text.Encoding]::UTF8.GetBytes($values[$name])
            $process.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
            $process.StandardInput.Close()
            $process.WaitForExit()
            if ($process.ExitCode -ne 0) { throw "Failed to set $name" }
        } finally {
            $process.Dispose()
        }
        Write-Output "Configured $name"
    }
} finally {
    $env:ZAIX_CHECK_PASSWORD = $null
    $secure.Dispose()
    $values = $null
}
