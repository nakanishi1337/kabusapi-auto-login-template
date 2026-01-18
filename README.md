# kabuステーション®自動起動とコンテナからAPI利用テンプレ

- Kabuステーションの起動を自動化するテンプレートです
- ユーザ名、パスワード入力、二段階要素認証を自動で行います
- Kabuステーションは毎朝再起動する必要がありますが、この環境を利用すれば手動で再起動する必要がなくなります。
- DockerコンテナからAPIを利用する想定です
- devcontaienr環境も用意しています
- 動作は保証しませんので自己責任でご自由にお使いください

# 仕組み
- ログイン操作はWindows側の画面操作が必要なので、`WScript.Shell`（SendKeys）でログイン画面にパスワード/onetime_passwordを自動入力します
- API接続はWSLから行いたいため、Windows側でnginxプロキシを立てて、WSLからkabustation APIへ中継します
- 2段階認証のワンタイムパスワードはGmail APIで取得し、同じくSendKeysで自動入力します
- 毎朝の再起動や取引開始はWindowsタスクスケジューラに登録し、指定時刻にWSLのスクリプトを実行します
- Docker Composeは`network_mode: host`を使い、WSL内からWindows側のポートへ直接アクセスできるようにしています

# 動作環境

- Windows11
- WSL2

# 基本的な使い方

## Kabuステーション®APIを利用可能にする
- こちらのサイトからKabuステーション®をインストールしてください: https://kabu.com/kabustation/default.html
- デフォルトのディレクトリにインストールされる想定です: `C:\Users\$env:USERNAME\AppData\Local\kabuStation\KabuS.exe`
- Kabuステーション®APIを有効化します: https://kabu.com/kabustation/services.html#2

## 1. WSL2, Dockerのインストール

こちらのサイトを参考にWSL2をインストールしてください。
- https://learn.microsoft.com/ja-jp/windows/wsl/install

こちらのサイトを参考にWSL2にDockerをインストールしてください。（Docker Desktopではない）
- https://docs.docker.com/engine/install/ubuntu/


## 2. WSLにプロジェクトフォルダを配置
- WSL内にこのリポジトリのフォルダを配置してください

## 3. .env ファイルの追加

プログラムディレクトリの直下に、下記のようにパスワード等を記録した .env ファイルを配置してください。

```:.env
KABUSTATION_LOGIN_PASSWORD=?????
KABUSTATION_API_PASSWORD_PRODUCTION=?????
GMAIL_API_CREDENTIAL_PATH=./secrets/gmail-credential.json
```
- KABUSTATION_LOGIN_PASSWORD：Kabuステーション®のログインパスワード
- KABUSTATION_API_PASSWORD_PRODUCTION：kabuステーション®APIパスワード（本番用）
- GMAIL_API_CREDENTIAL_PATH：Gmail APIのcredential.jsonへの相対パス

## 4. nginxの起動

下記コマンドで、WindowsとWSL2のプロキシ用のnginxサーバーを起動します。

  ```bash
  # WSLで実行（Windows側のnginxを起動）
  powershell.exe -ExecutionPolicy Bypass ./scripts/proxy/run_nginx.ps1
  ```

## 5. Kabuステーションの起動
Kabuステーションの起動、パスワード入力、ワンタイムパスワード入力を自動化します。

- GCPでGmail APIを有効化します
  - https://developers.google.com/workspace/gmail/api/quickstart/python?hl=ja

- Gmail APIのcredentialを`./secrets`に入れて、`.env`で環境変数を指定してください

- Gmail APIの認証をします。初回のみ実行する必要があります。実行後、`./secrets`に`token.pickle`というトークンが保存されます。
  
  ```bash
  # WSLで実行（Gmail API認証）
  ./scripts/gmail_api/auth_gmailapi.sh
  ```
  
- Kabuステーションを起動します（ほかのウィンドウを触らず待ってください）
  
  ```bash
  # WSLで実行（kabuStation起動〜onetime_password入力まで）
  ./scripts/kabustation/run_kabustation_api.sh
  ```

## 6. コンテナの起動
### 6.1. devcontainerで起動
本リポジトリでは **devcontainer** の利用を推奨しています。  
- devcontainerを使う場合は、VS Codeの[公式チュートリアル](https://code.visualstudio.com/docs/devcontainers/tutorial)に従って起動してください。
- テストエクスプローラから`test/test_kabustation.py`を実行し、成功すれば環境構築できています

### 6.2. devcontainerを使わずにDocker Composeで起動
もしdevcontainerを使用したくない場合は、下記コマンドでもコンテナを起動できます。
1. コンテナのビルドと起動を行います。

   ```bash
    # WSLで実行（コンテナのビルドと起動）
    docker compose -f docker/docker-compose.yml up --build
    ```

3. テストを実行します

    ```bash
    # WSLで実行（テスト実行）
    docker compose -f docker/docker-compose.yml exec trade pytest -s -vv test/test_kabustation.py
    ```

# 取引の自動化
指定した時間に、Kabuステーションの起動と取引プログラム実行が行われるようにします。  
例えば下記のように設定します

  - 06:45 Kabuステーションを再起動
  - 08:30 取引プログラム実行


- 明日の1回のみ取引してほしいとき
  ```bash
  # WSLで実行（明日1回だけkabuStationを起動）
  powershell.exe -ExecutionPolicy Bypass ./scripts/operation/schedule_wsl_scripts.ps1 -TaskName "RunKabuStation1" -ProjectPath "$(realpath .)" -ScriptPath "./scripts/kabustation/run_kabustation_api.sh" -Time "06:45" -Schedule "Tomorrow"

  # WSLで実行（明日1回だけ取引プログラムを実行）
  powershell.exe -ExecutionPolicy Bypass ./scripts/operation/schedule_wsl_scripts.ps1 -TaskName "RunTrading" -ProjectPath "$(realpath .)" -ScriptPath "./scripts/kabustation/trading.sh" -Time "08:30" -Schedule "Tomorrow"
  ```

- 以降毎日取引してほしいときは、'-Schedule "Weekly"'としてください。
