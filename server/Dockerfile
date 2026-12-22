# Arena Ricochet game server (D-037). Build from the repo root after exporting
# the server pack (see docs/ONLINE.md):
#   godot --headless --path . --export-pack "Linux Server" server/arena-ricochet-server.pck
#   docker build -t arena-ricochet-server server/
#   docker run -d --restart unless-stopped -p 7777:7777/udp -v arena-tls:/home/game/tls arena-ricochet-server
# The arena-tls volume holds the server's private key: back it up, never put it in the repo.
FROM ubuntu:24.04

ARG GODOT_RELEASE=4.8-stable
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl unzip \
    && curl -sSLf -o /tmp/godot.zip "https://github.com/godotengine/godot/releases/download/${GODOT_RELEASE}/Godot_v${GODOT_RELEASE}_linux.x86_64.zip" \
    && unzip -q /tmp/godot.zip -d /opt \
    && mv "/opt/Godot_v${GODOT_RELEASE}_linux.x86_64" /usr/local/bin/godot \
    && rm /tmp/godot.zip \
    && apt-get purge -y curl unzip && apt-get autoremove -y && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /usr/sbin/nologin game
WORKDIR /home/game
COPY arena-ricochet-server.pck /home/game/
RUN mkdir -p tls && chown game:game tls
USER game
VOLUME /home/game/tls

EXPOSE 7777/udp
CMD ["godot", "--headless", "--main-pack", "/home/game/arena-ricochet-server.pck", "--", "--server", "--port=7777", "--max-players=100", "--stats=60", "--tls-dir=/home/game/tls"]
