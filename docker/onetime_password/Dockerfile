FROM python:3.11-slim

# Set the working directory
WORKDIR /app

# パッケージインストール
COPY requirements-onetime_password.in /tmp/requirements-onetime_password.in
RUN pip install --upgrade "pip<25" && \
    pip install --upgrade pip-tools && \
    pip-compile /tmp/requirements-onetime_password.in --output-file /tmp/requirements-onetime_password.txt && \
    pip install -r /tmp/requirements-onetime_password.txt

# Set the command to run the application
CMD ["tail", "-f", "/dev/null"]
