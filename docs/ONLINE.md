# Online multiplayer (M2 groundwork, D-037)

## In plain words

- **One game, two jobs.** The same Godot project runs as the phone app and as a **game server** with no screen. The server runs the real physics, damage and abilities and decides who wins. Phones only send "I launched this way, this hard" and "I pressed my ability", then draw what the server says happened. A hacked phone can't give itself extra health or speed.
- **Smooth movement.** The server sends the state of every fighter 20 times a second. Phones draw it 0.1 s in the past so they can glide smoothly between two updates, and replay hits, KOs and ability effects at the right moment.
- **Picking a fighter.** ONLINE opens its own fighter select first (CONFIRM goes to the lobby). CHANGE in the lobby brings it back without leaving your room or queue; the room list updates for everyone.
- **Finding a match.** QUICK MATCH puts you in a queue. As soon as 4 people are waiting, or after 8 seconds, a match starts and bots fill the empty seats. CREATE ROOM gives a 5-letter code (like `K7QXM`); friends type it and JOIN; the host picks how many bots and presses START.
- **Emotes (D-040).** The phone sends "emote 3"; the server checks the wait and tells everyone. Bots answer too.
- **If someone drops**, a bot takes over their fighter so the match carries on.
- **Without paying for hosting** you can already play online: with no server address set, your phone becomes the server by itself. Friends on the same Wi-Fi type the address shown under **WI-FI PLAY**. Or run the server on a computer (below).

## What is built (and what is not yet)

| Built | Later |
|---|---|
| Headless server (`-- --server`), server pack in every test build | Hosting box on the internet (needs Conor's account) |
| Quick match (Elimination or Capture), private rooms with join codes, bots fill seats | Skill-based matchmaking, regions |
| Server runs physics, damage, abilities, floor paint and results | Own-fighter prediction (instant launch feel on slow connections) |
| Snapshot interpolation, event replay, Capture paint sync | Encryption (DTLS) and accounts; server-side wallet (D-020) |
| Version check, input checks, command rate limit, packet size limit | Reconnect to a running match |
| Bot replaces a player who drops; spectate after a KO | Spectating a match you didn't play in |
| Unit tests + a real two-phone smoke test in CI | Load testing many rooms |

Online matches always use the default physics (`resources/default_tuning.tres`). The PHYSICS SETTINGS sliders only change offline games.

## Try it

**On one phone (no server needed):** PLAY ONLINE → QUICK MATCH. You play against bots, but every launch goes through the real network code.

**Two phones on the same Wi-Fi:** phone A: PLAY ONLINE → WI-FI PLAY shows its address (e.g. `192.168.1.23`) → DONE → CREATE ROOM. Phone B: WI-FI PLAY, type that address, DONE, type the room code, JOIN. Phone A presses START.

**On a computer (developers):**

```
godot --headless --path . -- --server            # server on UDP port 7777
godot --path . -- --net-bot --name=ANA           # an app window that plays by itself
tools/net/smoke_test.sh path/to/godot            # server + 2 headless phones, checks both see the same winner
```

`--net-bot` also takes `--room=create|join --code-file=FILE`, `--shots=DIR` (screenshots), `--fighter=ID`, `--addr=IP`.

## Putting the server on the internet (next step, needs Conor)

Every test build release now includes `arena-ricochet-server-0.1.N.pck`. It runs on the stock Godot 4.8 Linux binary.

1. **Conor:** create an account with a small cloud provider in your name (for example Hetzner Cloud or DigitalOcean; their smallest server, roughly £5 to £10 a month, is plenty for testing), Ubuntu 24.04, and share access (an SSH key or a provider API token stored as a GitHub secret, never in the repo).
2. Open **UDP port 7777** in the provider's firewall.
3. Install the server with Docker (`server/Dockerfile`) or systemd (`server/arena-ricochet.service`).
4. Put the server's address in the app (later: a built-in default and a domain name, e.g. `play.<domain>`).

When there are many players, the same server pack can run on a game-server host such as Edgegap that starts servers near players and charges per match.

## How it fits together (for developers)

```
Phone                                   Server (NetServer, headless)
OnlineScreen ─ Online (autoload) ─ NetClient ──UDP/ENet──▶ peers, quick queue, rooms
                     │                                       │
                     ▼                                       ▼
               NetMirror (SimWorld copy) ◀── snapshots ── NetRoom (authoritative SimWorld + BotBrains)
                     │                 ◀── events ───
                     ▼
               Match + views (unchanged signals)
```

- `scripts/net/net_protocol.gd`: message ids, constants, body packing. Bump `VERSION` whenever packets change (now 2: emotes).
- `scripts/net/net_room.gd`: one match on the server, no sockets (unit-tested).
- `scripts/net/net_server.gd`: ENet host, lobby, rooms, rate limits.
- `scripts/net/net_client.gd`: phone connection.
- `scripts/net/net_mirror.gd`: phone copy of the match; drives the normal `SimWorld` signals so `Match` and every view work unchanged.
- `scripts/autoload/online.gd`: keeps the connection across screens, hosts a server inside the app.
- Channels: 0 reliable (lobby, events, paint, result), 1 unreliable ordered (snapshots). 60 server ticks a second, a snapshot every 3 ticks, stats every 10th snapshot.
