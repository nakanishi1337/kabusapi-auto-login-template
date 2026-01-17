docker compose -f docker/docker-compose.yml up --build onetime_password kabu-proxy -d

powershell.exe -ExecutionPolicy Bypass ./scripts/proxy/run_nginx.ps1
powershell.exe -ExecutionPolicy Bypass ./scripts/kabustation/login_kabustation.ps1

ONETIME_PASSWORD=$(docker compose -f docker/docker-compose.yml exec onetime_password python ./scripts/onetime_password/get_onetime_password.py)
echo "$ONETIME_PASSWORD" | powershell.exe -ExecutionPolicy Bypass ./scripts/onetime_password/input_onetime_password.ps1
