#!/bin/bash
docker compose -f docker/docker-compose.yml up -d trade
docker compose -f docker/docker-compose.yml exec trade python src/main.py