FROM alpine:3.20

RUN apk add --no-cache socat iproute2

CMD WINIP=$(ip route | awk '/default via/{print $3; exit}'); \
    echo "Forwarding 0.0.0.0:28080 -> ${WINIP}:28080"; \
    exec socat TCP-LISTEN:28080,reuseaddr,fork TCP:${WINIP}:28080