FROM alpine:3.24

# Use only the signed repositories belonging to this Alpine release.
RUN sed -i 's|http://|https://|g' /etc/apk/repositories \
    && apk add --no-cache python3 py3-rich

COPY tools/readme/render_svg.py /opt/microtest-renderer/render_svg.py
WORKDIR /root
