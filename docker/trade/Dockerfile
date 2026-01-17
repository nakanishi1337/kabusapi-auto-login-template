## FROM ##
FROM python:3.12-slim

## switch to root user ##
USER root

## Config ##
ENV DEBIAN_FRONTEND="noninteractive"
ENV LANG=C.UTF-8

## General Settings ##

# Essential packages
RUN apt-get update && apt-get install -y \
    wget \
    git \
    sqlite3 \
    build-essential \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Set timezone to Japan
RUN ln -sf /usr/share/zoneinfo/Asia/Tokyo /etc/localtime && \
    echo "Asia/Tokyo" > /etc/timezone

## python ##

# venv作成
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# パッケージインストール
COPY requirements.in /tmp/requirements.in
RUN pip install --upgrade "pip<25" && \
    pip install --upgrade pip-tools && \
    pip-compile /tmp/requirements.in --output-file /tmp/requirements.txt && \
    pip install -r /tmp/requirements.txt

# ユーザー作成とsudo設定
RUN apt-get update && apt-get install -y sudo && \
    useradd -m -s /bin/bash ubuntu && \
    usermod -aG sudo ubuntu && \
    echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# ユーザ切り替え
USER ubuntu
RUN echo 'source /opt/venv/bin/activate' >> $HOME/.bashrc
