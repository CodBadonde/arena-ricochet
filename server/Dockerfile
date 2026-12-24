# Slam Stones game server (D-037). Build from the repo root after exporting
# the server pack (see docs/ONLINE.md):
#   godot --headless --path . --export-pack "Linux Server" server/arena-ricochet-server.pck
#   docker build -t arena-ricochet-server server/
#   docker run -d --restart unless-stopped -p 7777:7777/udp -p 7778:7778/udp -v arena-tls:/home/game/tls -v arena-accounts:/home/game/accounts arena-ricochet-server
# The arena-tls volume holds the server's private key: back it up, never put it in the repo.
# The arena-accounts volume holds every player's progress (D-057): back it up daily.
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
RUN mkdir -p tls accounts && chown game:game tls accounts
USER game
VOLUME ["/home/game/tls", "/home/game/accounts"]

EXPOSE 7777/udp 7778/udp
CMD ["godot", "--headless", "--main-pack", "/home/game/arena-ricochet-server.pck", "--", "--server", "--port=7777", "--max-players=100", "--stats=60", "--tls-dir=/home/game/tls", "--accounts-dir=/home/game/accounts", "--google-client=/home/game/tls/google_client.json"]
