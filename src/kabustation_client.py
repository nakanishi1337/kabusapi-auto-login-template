import json
import os
import urllib.error
import urllib.request


def _load_dotenv(path=".env"):
    if not os.path.exists(path):
        return
    try:
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                key = key.strip()
                value = value.strip().strip('"').strip("'")
                if key:
                    os.environ.setdefault(key, value)
    except OSError:
        return


class KabustationClient:
    def __init__(self, base_url=None, api_password=None):
        _load_dotenv()
        self.base_url = base_url or os.getenv("KABUSTATION_BASE_URL")
        self.api_password = api_password or os.getenv("KABUSTATION_API_PASSWORD_PRODUCTION")
        self.token = None

    def fetch_token(self):
        if not self.base_url or not self.api_password:
            raise RuntimeError("KABUSTATION_BASE_URL / KABUSTATION_API_PASSWORD_PRODUCTION is required.")

        url = self.base_url + "/token"
        body = json.dumps({"APIPassword": self.api_password}).encode("utf-8")
        req = urllib.request.Request(url, body, method="POST")
        req.add_header("Content-Type", "application/json")

        data = self._request_json(req)
        try:
            self.token = data["Token"]
        except KeyError as e:
            raise RuntimeError("API token not found in response") from e
        return self.token

    def _request_json(self, req):
        try:
            with urllib.request.urlopen(req, timeout=10) as res:
                return json.loads(res.read())
        except urllib.error.HTTPError as e:
            try:
                return json.loads(e.read())
            except json.JSONDecodeError:
                raise RuntimeError(
                    f"HTTP Error {e.code}, but failed to parse error body."
                ) from e
        except urllib.error.URLError as e:
            raise RuntimeError("Network connection failed.") from e
        except json.JSONDecodeError as e:
            raise RuntimeError("Invalid JSON response from API.") from e
