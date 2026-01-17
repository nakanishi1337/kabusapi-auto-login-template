import pickle
import os
import re
import sys
from google.auth.transport.requests import Request
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from googleapiclient.discovery import build
import base64
from email.mime.text import MIMEText
from datetime import datetime, timedelta
from dotenv import load_dotenv

# .envファイルを読み込む
load_dotenv()

# Gmail APIのスコープ
SCOPES = ['https://www.googleapis.com/auth/gmail.readonly']

class GmailOnetimePasswordRetriever:
    def __init__(self, token_file='./secrets/token.pickle'):
        self.token_file = token_file
        self.service = None

    def _load_creds(self) -> Credentials:
        """token.pickle から Credentials を読み込み、必要ならリフレッシュして保存"""
        if not os.path.exists(self.token_file):
            print(f"token.pickleが見つかりません: {self.token_file}\n先にauth_gmailapi.pyを実行して認証を完了してください。", file=sys.stderr)
            sys.exit(1)

        with open(self.token_file, 'rb') as f:
            creds: Credentials = pickle.load(f)

        if not creds:
            print("token.pickleの認証情報が読み込めません。再度auth_gmailapi.pyで認証してください。", file=sys.stderr)
            sys.exit(1)

        # トークンが失効していればリフレッシュ
        if not creds.valid:
            if creds.expired and creds.refresh_token:
                try:
                    creds.refresh(Request())
                    # 更新されたトークンを保存
                    os.makedirs(os.path.dirname(self.token_file), exist_ok=True)
                    with open(self.token_file, 'wb') as f:
                        pickle.dump(creds, f)
                except Exception as e:
                    # 典型: invalid_grant（取り消し・7日問題・スコープ変更 等）
                    print(f"アクセストークンの更新に失敗しました: {e}\n再度auth_gmailapi.pyで認証してください。", file=sys.stderr)
                    sys.exit(1)
            else:
                print("保存済み認証情報が無効（refresh_tokenなし、またはその他の理由）です。auth_gmailapi.pyで再認可してください。", file=sys.stderr)
                sys.exit(1)

        return creds

    def authenticate(self):
        """Gmail API 認証（必要ならリフレッシュも）"""
        creds = self._load_creds()
        self.service = build('gmail', 'v1', credentials=creds)
        
    def get_kabu_station_onetime_password(self, minutes_back=5):
        """
        株ステーションからのonetime_passwordメールを取得

        Args:
            minutes_back (int): 何分前までのメールを検索するか

        Returns:
            str: ワンタイムパスワード、見つからない場合はNone
        """
        if not self.service:
            self.authenticate()

        # newer_thanでminutes_back分以内のメールのみ取得
        query = (
            f'from:no-reply@mail.kabu.com '
            f'(subject:ワンタイム認証コード OR subject:ワンタイムパスワード OR subject:認証コード OR subject:OTP) '
            f'newer_than:{minutes_back}m'
            # f'newer_than:1d'
        )

        try:
            # メールを検索
            results = self.service.users().messages().list(
                userId='me',
                q=query,
                maxResults=10
            ).execute()

            messages = results.get('messages', [])

            if not messages:
                print("株ステーションからのonetime_passwordメールが見つかりませんでした", file=sys.stderr)
                return None

            # 最新のメールから順に確認
            for message in messages:
                msg = self.service.users().messages().get(
                    userId='me',
                    id=message['id']
                ).execute()

                # メール本文を取得
                body = self._extract_message_body(msg)

                # onetime_passwordを抽出
                onetime_password = self._extract_onetime_password_from_body(body)
                if onetime_password:
                    return onetime_password

            print("指定時間内にonetime_passwordが見つかりませんでした", file=sys.stderr)
            return None

        except Exception as error:
            print(f'Gmail API エラーが発生しました: {error}', file=sys.stderr)
            return None
                
    def _extract_message_body(self, message):
        """メッセージから本文を抽出"""
        body = ""
        
        if 'parts' in message['payload']:
            for part in message['payload']['parts']:
                if part['mimeType'] == 'text/plain':
                    data = part['body']['data']
                    body = base64.urlsafe_b64decode(data).decode('utf-8')
                    break
        else:
            if message['payload']['body'].get('data'):
                data = message['payload']['body']['data']
                body = base64.urlsafe_b64decode(data).decode('utf-8')
        
        return body
    
    def _extract_onetime_password_from_body(self, body):
        """メール本文からonetime_passwordを抽出"""
        # 一般的なonetime_passwordパターン
        patterns = [
            r'認証コード[：:]\s*(\d{6})',  # 認証コード: 123456
            r'ワンタイムパスワード[：:]\s*(\d{6})',  # ワンタイムパスワード: 123456
            r'確認コード[：:]\s*(\d{6})',  # 確認コード: 123456
            r'(\d{6})',  # 6桁の数字
            r'コード[：:]\s*(\d{4,8})',  # コード: 1234-8桁
        ]
        
        for pattern in patterns:
            match = re.search(pattern, body)
            if match:
                return match.group(1)
        
        return None

def main():
    """メイン関数"""
    # Gmail onetime_password取得インスタンスを作成
    onetime_password_retriever = GmailOnetimePasswordRetriever()
    
    # 株ステーションのonetime_passwordを取得
    onetime_password = onetime_password_retriever.get_kabu_station_onetime_password(minutes_back=5)
    
    if onetime_password:
        # onetime_passwordのみを標準出力に出力
        print(onetime_password)
        sys.exit(0)
    else:
        # エラーメッセージは標準エラー出力に
        print("onetime_passwordの取得に失敗しました", file=sys.stderr)
        sys.exit(1)

if __name__ == "__main__":
    main()
