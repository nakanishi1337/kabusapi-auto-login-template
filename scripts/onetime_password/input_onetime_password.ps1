<#
.SYNOPSIS
    kabuStation ワンタイムパスワード自動入力スクリプト

.DESCRIPTION
    このスクリプトは、kabuStationのログイン時に要求されるワンタイムパスワード（onetime_password）を
    自動的に入力します。標準入力からonetime_passwordを受け取り、アクティブなログインウィンドウに
    入力してEnterキーを送信します。

.PARAMETER InputObject
    パイプラインまたは標準入力から受け取るワンタイムパスワード

.NOTES
    - onetime_passwordは標準入力（パイプライン）から受け取ります
    - Windows環境でのみ動作します
    - ログインウィンドウが表示されている必要があります

.EXAMPLE
    "123456" | .\input_onetime_password.ps1
    
.EXAMPLE
    echo "123456" | powershell -File input_onetime_password.ps1
#>


# PowerShell script to input onetime_password for kabuStation application
Write-Output "Start onetime_password Input Automation..."

# Read onetime_password from stdin
# $onetime_password = $input
# ...existing code...

# Read onetime_password from stdin (using pipeline input)
$onetime_password = [Console]::In.ReadLine()

if (-not $onetime_password) {
    Write-Output "Error: No onetime_password provided"
    exit 1
}

Write-Output "onetime_password received: $onetime_password"

# Create WScript.Shell COM object
$wshell = New-Object -ComObject WScript.Shell

function Escape-SendKeysString([string]$text) {
    if ($null -eq $text) { return $text }
    $escaped = $text -replace '\{', '{{' -replace '\}', '}}'
    $escaped = $escaped -replace '\+', '{+}' -replace '\^', '{^}' -replace '%', '{%}' -replace '~', '{~}'
    return $escaped
}

# Wait a moment to ensure the onetime_password window is ready
Start-Sleep -Seconds 2

# Check for onetime_password input window (adjust the window title pattern as needed)
$processes = Get-Process | Where-Object {
    $_.MainWindowTitle -like "ログイン"
}

if ($processes.Count -gt 0) {
    Write-Output "onetime_password window detected. Inputting onetime_password..."
    $wshell.AppActivate($processes[0].Id)
    Start-Sleep -Milliseconds 500
    $escaped_onetime_password = Escape-SendKeysString $onetime_password
    $wshell.SendKeys($escaped_onetime_password)
    Start-Sleep -Milliseconds 500
    $wshell.SendKeys("{ENTER}")
    Write-Output "onetime_password sent."
} else {
    Write-Output "Warning: onetime_password window not found. Trying to send onetime_password anyway..."
    # Try sending onetime_password even if window not detected (in case it's already focused)
    $escaped_onetime_password = Escape-SendKeysString $onetime_password
    $wshell.SendKeys($escaped_onetime_password)
    Start-Sleep -Milliseconds 500
    $wshell.SendKeys("{ENTER}")
}

Write-Output "End onetime_password Input Automation."
