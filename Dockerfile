FROM alpine:3.20
RUN apk add --no-cache bash curl wireguard-tools
COPY wg-notify.sh /usr/local/bin/wg-notify.sh
RUN chmod +x /usr/local/bin/wg-notify.sh
ENTRYPOINT ["/usr/local/bin/wg-notify.sh"]
