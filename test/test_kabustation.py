import pytest

from kabustation_client import KabustationClient


def test_kabustation_api_connection():
    try:
        client = KabustationClient()
        token = client.fetch_token()
        assert token
    except RuntimeError as e:
        pytest.fail(f"カブコムAPIへの接続・認証に失敗しました: {e}")
    except Exception as e:
        pytest.fail(f"予期せぬエラー: {e}")
