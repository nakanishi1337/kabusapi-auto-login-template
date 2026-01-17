<#
.SYNOPSIS
    kabuStation アプリケーションの自動起動・ログインスクリプト

.DESCRIPTION
    このスクリプトは、kabuStation（株式取引アプリケーション）を自動的に起動し、
    ログイン処理を自動化します。以下の処理を順番に実行します：
    1. 環境変数の読み込み（.envファイルから）
    2. kabuStationアプリケーションの起動
    3. セキュリティ警告ウィンドウへの自動応答
    4. アップデートウィンドウへの自動応答
    5. ログインウィンドウへの自動ログイン（パスワード入力）

.NOTES
    - 実行前に.envファイルにKABUSTATION_LOGIN_PASSWORDを設定する必要があります
    - Windows環境でのみ動作します
    - kabuStationのインストールパスは環境に応じて調整が必要な場合があります

.EXAMPLE
    .\login_kabustation.ps1
#>

Write-Output "Start Automation..."

# kabuステーションが起動していたらシャットダウン
$kabuProcess = Get-Process -Name "KabuS" -ErrorAction SilentlyContinue
if ($kabuProcess) {
    Write-Host "shutting down KabuStation..."
    Stop-Process -Name "KabuS" -Force
    Start-Sleep -Seconds 3
}

# Load environment variables from .env file
$envFile = Join-Path $PSScriptRoot "..\\..\\.env"
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match "^([^#][^=]+)=(.*)$") {
            [System.Environment]::SetEnvironmentVariable($matches[1], $matches[2], "Process")
        }
    }
    Write-Output "Environment variables loaded from .env file"
} else {
    Write-Output "Warning: .env file not found at $envFile"
}

# Replace with your kabuStation executable file path
Start-Process "C:\Users\$env:USERNAME\AppData\Local\kabuStation\KabuS.exe"

# Wait for the application to start
Write-Output "Wait for application starts..."
Start-Sleep -Seconds 10

# Create WScript.Shell COM object
$wshell = New-Object -ComObject WScript.Shell

function Escape-SendKeysString([string]$text) {
    if ($null -eq $text) { return $text }
    $escaped = $text -replace '\{', '{{' -replace '\}', '}}'
    $escaped = $escaped -replace '\+', '{+}' -replace '\^', '{^}' -replace '%', '{%}' -replace '~', '{~}'
    return $escaped
}

# Check for security warning window
$processes = Get-Process | Where-Object {$_.MainWindowTitle -like "アプリケーションのインストール - セキュリティの警告"}
if ($processes.Count -gt 0) {
  $wshell.AppActivate($processes[0].Id)
  $wshell.SendKeys("i") # Install (press 'i' key)
  Start-Sleep -Seconds 60 # Time needed for installation (estimated 60s)
  $wshell.SendKeys("y") # Create desktop icon
  Start-Sleep -Seconds 3 # Window wait time (3s)
}

# Check for update window
$processes = Get-Process | Where-Object {$_.MainWindowTitle -like "Kabuステーション用の必要な更新"}
if ($processes.Count -gt 0) {
  $wshell.AppActivate($processes[0].Id)
  $wshell.SendKeys("yi{ENTER}")
  Start-Sleep -Seconds 60 # Time needed for installation (estimated 60s)
}

# Check for login window
$processes = Get-Process | Where-Object {$_.MainWindowTitle -like "ログイン"}
if ($processes.Count -gt 0) {
  Write-Output "Login screen detected. Executing automatic login..."
  $wshell.AppActivate($processes[0].Id)
  $loginPassword = $env:KABUSTATION_LOGIN_PASSWORD
  if ($loginPassword) {
    $wshell.SendKeys("{HOME}+{END}{DEL}")
    Start-Sleep -Milliseconds 300
    $escapedPassword = Escape-SendKeysString $loginPassword
    $wshell.SendKeys("$escapedPassword{ENTER}")
    Write-Output "Login information sent."
  } else {
    Write-Output "Error: KABUSTATION_LOGIN_PASSWORD not found in environment variables"
  }
} else {
  Write-Output "Login screen not found."
}

# Final wait time to ensure everything is settled
Start-Sleep -Seconds 5
Write-Output "End Automation."
