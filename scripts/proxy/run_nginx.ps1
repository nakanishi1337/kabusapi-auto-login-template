<#
.SYNOPSIS
    kabustation APIの接続に必要なnginxサーバーをWindows上でセットアップ・起動するスクリプトです。

.DESCRIPTION
    このスクリプトは、kabustation API（REST/PUSH）への接続に必要なnginxサーバーを自動的にダウンロード・展開し、
    必要なnginx.confを上書きして起動またはリロードします。
    nginxはローカルの18080番ポートで動作するkabustation APIサーバーへのプロキシとして機能し、
    クライアントからは28080番ポートでアクセスできます。

    - REST API: http://localhost:28080/kabusapi/
    - PUSH（WebSocket）: http://localhost:28080/kabusapi/websocket

    kabustation APIを利用する際は、このnginxサーバーが必要です。

.NOTES
    - Windows PowerShell用です（WSLからも実行可能）。
    - nginxのバージョンや設定はスクリプト内で指定されています。
    - nginxのインストールや設定ファイルの上書き、起動/リロードまで自動で行います。
#>

$Version     = "1.27.1"
$NginxZipUrl = "https://nginx.org/download/nginx-$Version.zip"
$BaseDir     = Join-Path $env:LOCALAPPDATA "nginx"
$NginxDir    = Join-Path $BaseDir "nginx-$Version-kabusapi"
$ZipPath     = Join-Path $env:TEMP "nginx-$Version.zip"

$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
if (-not (Test-Path $BaseDir)) { New-Item -ItemType Directory -Path $BaseDir | Out-Null }

if (-not (Test-Path $NginxDir)) {
    Write-Host "Downloading nginx $Version ..."
    Invoke-WebRequest -Uri $NginxZipUrl -OutFile $ZipPath
    Write-Host "Extracting to $BaseDir ..."
    Expand-Archive -Path $ZipPath -DestinationPath $BaseDir -Force
    # 展開後にリネーム
    $ExtractedDir = Join-Path $BaseDir "nginx-$Version"
    if (Test-Path $ExtractedDir) {
        Rename-Item -Path $ExtractedDir -NewName "nginx-$Version-kabusapi"
    }
}
if (-not (Test-Path $NginxDir)) {
    $cand = Get-ChildItem $BaseDir -Directory | Sort-Object Name -Descending | Select-Object -First 1
    if ($null -eq $cand) { throw "nginx directory not found under $BaseDir" }
    $NginxDir = $cand.FullName
}

$NginxExe  = Join-Path $NginxDir "nginx.exe"
$ConfDir   = Join-Path $NginxDir "conf"
$ConfPath  = Join-Path $ConfDir "nginx.conf"
$LogsDir   = Join-Path $NginxDir "logs"
if (-not (Test-Path $NginxExe)) { throw "nginx.exe not found at $NginxExe" }
if (-not (Test-Path $LogsDir))  { New-Item -ItemType Directory -Path $LogsDir | Out-Null }

# ---- nginx.conf（BOMなしで上書き）----
$conf = @'
worker_processes  1;

events {
    worker_connections  1024;
}

http {
    include       mime.types;
    default_type  application/octet-stream;

    sendfile        on;
    keepalive_timeout  65;

    server {
        listen 28080;
        server_name _;

        # REST
        location /kabusapi/ {
            proxy_pass http://localhost:18080/kabusapi/;
            proxy_http_version 1.1;
            proxy_set_header Host localhost;
            proxy_set_header Connection "";
        }

        # WebSocket(PUSH)
        location /kabusapi/websocket {
            proxy_pass http://localhost:18080/kabusapi/websocket;
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host localhost;
        }

        location = /kabusapi { return 301 /kabusapi/; }
    }
}
'@

# UTF-8 (No BOM) で書き込む
$utf8NoBOM = New-Object System.Text.UTF8Encoding($false)
[IO.File]::WriteAllText($ConfPath, $conf, $utf8NoBOM)
Write-Host "nginx.conf updated: $ConfPath"

# WSLからの実行時に問題が起きないよう、設定ファイルには絶対パスを使用
$ArgsCommon = @("-p", $NginxDir, "-c", $ConfPath)

# 設定テスト
& $NginxExe @ArgsCommon -t

# 稼働判定
$proc = Get-Process -Name "nginx" -ErrorAction SilentlyContinue
if ($proc) {
    Write-Host "nginx is running. Reloading..."
    & $NginxExe @ArgsCommon -s reload
} else {
    Write-Host "Starting nginx..."
    # [最終修正] 構文エラーを確実に回避するため、最もシンプルな単一行のコマンドを使用
    Start-Process -FilePath $NginxExe -WorkingDirectory $NginxDir -ArgumentList $ArgsCommon
}

Write-Host "Done. Visit http://localhost:28080/"