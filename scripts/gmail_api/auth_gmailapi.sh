docker compose -f docker/docker-compose.yml up --build onetime_password -d

docker compose -f docker/docker-compose.yml exec onetime_password python ./scripts/gmail_api/auth_gmailapi.py
