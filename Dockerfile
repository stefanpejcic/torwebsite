FROM alpine:latest
LABEL maintainer="Stefan Pejcic <stefan@pejcic.rs>"

RUN apk --no-cache --no-progress add tor torsocks && \
    mkdir -p /var/lib/tor/hidden_service /etc/boot-container

COPY scripts/torhost.sh /etc/profile.d
COPY scripts/bootstrap.sh /etc/boot-container

HEALTHCHECK --interval=4m --timeout=50s --retries=2 \
  CMD torsocks wget --no-verbose --tries=1 --spider `cat /var/lib/tor/hidden_service/hostname /var/lib/tor/hidden_service/*/hostname 2>/dev/null | head -n1` || exit 1

ENTRYPOINT ["sh", "/etc/boot-container/bootstrap.sh"]
