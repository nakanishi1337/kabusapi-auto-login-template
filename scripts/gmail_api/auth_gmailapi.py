import os
import pickle
import sys
from google.auth.transport.requests import Request
from google_auth_oauthlib.flow import InstalledAppFlow
from google.oauth2.credentials import Credentials
from dotenv import load_dotenv

# .envファイルを読み込む
load_dotenv()

# Gmail APIのスコープ
SCOPES = ['https://www.googleapis.com/auth/gmail.readonly']

def authenticate_gmail_api(credentials_file=None, token_file='./secrets/token.pickle'):
	"""
	Gmail APIの認証を行い、token.pickleを生成する
	"""
	if credentials_file is None:
		credentials_file = os.getenv('GMAIL_API_CREDENTIAL_PATH')
		if not credentials_file:
			print("環境変数 'GMAIL_API_CREDENTIAL_PATH' が設定されていません。.envファイルまたは環境変数に設定してください。", file=sys.stderr)
			sys.exit(1)

	if not os.path.exists(credentials_file):
		print(f"認証情報ファイルが見つかりません: {credentials_file}", file=sys.stderr)
		sys.exit(1)

	creds = None
	if os.path.exists(token_file):
		with open(token_file, 'rb') as token:
			creds = pickle.load(token)

	if not creds or not creds.valid:
		if creds and creds.expired and creds.refresh_token:
			creds.refresh(Request())
		else:
			flow = InstalledAppFlow.from_client_secrets_file(
				credentials_file, SCOPES)
			port = 8080
			try:
				creds = flow.run_local_server(
					host="localhost",
					port=port,
					open_browser=False,
					authorization_prompt_message="\n以下のURLをブラウザで開いて認証してください:\n{url}\n",
					success_message="認証が完了しました！このタブを閉じて、ターミナルに戻ってください。",
					timeout_seconds=300
				)
			except Exception as e:
				print(f"\n認証エラー: {e}", file=sys.stderr)
				sys.exit(1)

		with open(token_file, 'wb') as token:
			pickle.dump(creds, token)
			print(f"\n認証情報を {token_file} に保存しました。", file=sys.stderr)
	else:
		print(f"既に有効な認証情報が {token_file} に存在します。", file=sys.stderr)

def main():
	authenticate_gmail_api()
	print("Gmail API認証が完了しました。token.pickleが生成されました。")

if __name__ == "__main__":
	main()
