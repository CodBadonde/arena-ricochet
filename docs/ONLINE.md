# Online multiplayer (M2 groundwork, D-037)

## In plain words

- **One game, two jobs.** The same Godot project runs as the phone app and as a **game server** with no screen. The server runs the real physics, damage and abilities and decides who wins. Phones only send "I launched this way, this hard" and "I pressed my ability", then draw what the server says happened. A hacked phone can't give itself extra health or speed.
- **Smooth movement.** The server sends the state of every fighter 20 times a second. Phones draw it 0.1 s in the past so they can glide smoothly between two updates, and replay hits, KOs and ability effects at the right moment.
- **Picking a hero (D-086).** Once the players are together, everyone has 20 seconds to pick, and only one of each hero can be in a match. The server decides who locked in first. See [Hero picks](#hero-picks-d-086).
- **Finding a match.** QUICK MATCH puts you in a queue. You pick 1v1, 4 or 8 players. As soon as enough people are waiting, or after 8 seconds (12 for 8 players), bots fill the empty seats and the hero picks begin. CREATE ROOM gives a 5-letter code (like `K7QXM`); friends type it and JOIN; the host chooses how many bots and presses PICK HEROES.
- **Emotes (D-040).** The phone sends "emote 3"; the server checks the wait and tells everyone. Bots answer too.
- **If someone loses their connection**, a bot plays for them and their seat is kept. The phone shows RECONNECTING and keeps trying for 45 seconds, then drops them back into the match as it is now. This also works if the app was closed and opened again within 3 minutes. If someone chooses LEAVE MATCH, the bot keeps the fighter.
- **Launches feel instant.** Your own fighter flies the moment you let go, even on a slow connection. The phone works out the flight (walls and all) with the same rules as the server and plays it slightly slow until the server's version catches up. Hits are never guessed: if you reach someone first, your fighter waits at the point of contact until the server says what happened.
- **Everything is encrypted**, and the app refuses an internet server that can't prove it is ours.
- **Your progress is saved online (D-057)**, once there is a server. See [Accounts](#accounts-d-057).
- **Crash reports and play counts (D-096)** from players who say yes, once there is a server. See [INSIGHTS.md](INSIGHTS.md).
- **Without paying for hosting** you can already play online: with no server address set, your phone becomes the server by itself. Friends on the same Wi-Fi type the address shown under **WI-FI PLAY**. Or run the server on a computer (below).

## What is built (and what is not yet)

| Built | Later |
|---|---|
| Headless server (`-- --server`), server pack in every test build | Hosting box on the internet (needs Conor's account) |
| Quick match (Elimination or Capture), private rooms with join codes, bots fill seats | Skill-based matchmaking, regions |
| Server runs physics, damage, abilities, floor paint and results; own launches show at once | Instant ability presses (still one round trip) |
| Snapshot interpolation, event replay, Capture paint sync; rewards worked out on the server (D-091) | Proof of battles played on the phone |
| Version check, input checks, command rate limit, packet size limit | Built-in default server address (one line once the server exists) |
| Encryption (DTLS); reconnect to a running match; spectate after a KO | Spectating a match you didn't play in |
| Unit tests + a real two-phone smoke test in CI | Load test on the real box; several servers side by side |

Online matches always use the default physics (`resources/default_tuning.tres`). The PHYSICS SETTINGS sliders only change offline games.

## Try it

**On one phone (no server needed):** PLAY ONLINE → QUICK MATCH. You play against bots, but every launch goes through the real network code.

**Two phones on the same Wi-Fi:** phone A: PLAY ONLINE → WI-FI PLAY shows its address (e.g. `192.168.1.23`) → DONE → CREATE ROOM. Phone B: WI-FI PLAY, type that address, DONE, type the room code, JOIN. Phone A presses START.

**On a computer (developers):**

```
godot --headless --path . -- --server            # server on UDP port 7777
godot --path . -- --net-bot --name=ANA           # an app window that plays by itself
tools/net/smoke_test.sh path/to/godot            # server + 2 headless phones on a bad connection, one cut off mid-match
```

`--net-bot` also takes `--room=create|join --code-file=FILE`, `--shots=DIR` (screenshots), `--fighter=ID`, `--addr=IP`.

## Hero picks (D-086)

`scripts/net/hero_draft.gd` has the rules, `NetRoom` runs them (state `PICK`), `scripts/ui/match_lobby.gd` shows them.

- The arena is drawn first, so people can pick for it.
- Tapping a hero shows it to everyone. LOCK IN takes it for good, and whoever was looking at the same one has to choose again.
- Time up: you get the hero you were looking at, or your usual one, or any free one you have.
- All your heroes taken (a new player has four): you may borrow a free Common hero for that match.
- Bots choose last if they can: never the hero a player is looking at, nor one a player with few heroes may need.
- Once every player has locked in, bots hurry and the clock is cut short. Then 3.5 seconds to see the line-up.
- Leaving gives your seat to a bot. A lost connection keeps your seat, during the picks too.
- On our server the account decides which heroes, skins, borders and titles you have, not the phone (D-091). In Wi-Fi play the phone is believed.
- Times are in `NetProtocol`: `PICK_TIME`, `READY_TIME`. Pictures: `--ui-tour --screens=lobby`.

## How many players one server holds (measured 2026-12-22)

`tools/net/load_test.sh <godot> <players>` runs a server and simulated phones: real encrypted connections that play quick match over and over (2/3 Elimination, 1/3 Capture, mostly 4 fighters per match). Server and phones shared one 4-core 2.8 GHz Xeon cloud machine; in the pinned runs the server only got the cores listed.

| Server cores | Players | Matches at once | Work per tick (limit 16.7 ms) | Verdict |
|---|---|---|---|---|
| 1 | 60 | 15 | 6 to 8 ms | comfortable |
| 1 | 100 | 25 | 11 to 14 ms | full speed, near the limit |
| 2 | 160 | 40 | 14 to 15 ms | full speed, near the limit |
| 4, shared with the phones | 160 | 40 | 10 to 12 ms | full speed |

- Nobody was disconnected and every run held 60 steps a second once everyone was in.
- **The default limit is 100 players** (`--max-players=N`), which leaves room to spare on 2 cores. Cheap plans share their processor with other customers, so run the test against the real box before raising it. Player 101 is told the server is full.
- Matches of 8 cost about twice as much as matches of 4.
- Traffic is about 17 kB/s per player, roughly 60 MB per hour of play. 100 players around the clock would be about 4.5 TB a month.
- Memory is about 100 MB. The processor is what runs out.
- `--stats=60` prints these figures every minute on a live server. `rate` falling below 60 means it is overloaded.

## Which host (prices checked 2026-12-22)

**Recommendation: [OVHcloud VPS-1 in the UK](https://www.ovhcloud.com/en-gb/vps/vps-uk/)**, £3.31 a month plus VAT (£3.97 with VAT): 2 cores, 4 GB, unlimited traffic, protection against flood attacks included. VPS-2 (4 cores, 8 GB) is £6.29 (£7.55 with VAT) when more is needed. The page doesn't say whether that price needs a longer commitment, so check at checkout.

| Provider | Closest 2-core, 4 GB plan | Included traffic | Notes |
|---|---|---|---|
| [OVHcloud](https://www.ovhcloud.com/en-gb/vps/vps-uk/) | £3.31 + VAT | unlimited | UK data centre, anti-DDoS included |
| [Hetzner CX23](https://www.hetzner.com/cloud/cost-optimized) | €5.99 + VAT | 20 TB | shown as unavailable; Germany or Finland, no UK |
| [Hetzner CPX22](https://www.hetzner.com/cloud/regular-performance) | €16.99 to €19.99 + VAT | 20 TB | also shown as unavailable |
| [Vultr](https://www.vultr.com/pricing/) | $20 | 3 TB | London; pay by the hour |
| [DigitalOcean](https://www.digitalocean.com/pricing/droplets) | $24 | 4 TB | London |
| [Akamai (Linode)](https://www.akamai.com/cloud/pricing/cpu) | $24 | 4 TB | London not confirmed on the price page |

## Putting the server on the internet (next step, needs Conor)

Every test build release now includes `arena-ricochet-server-0.1.N.pck`. It runs on the stock Godot 4.8 Linux binary.

1. **Conor:** create an account with the provider in your name (see the comparison above), pick the UK and Ubuntu 24.04, and share access (an SSH key or a provider API token stored as a GitHub secret, never in the repo).
2. Open **UDP ports 7777** (matches) **and 7778** (accounts) in the provider's firewall.
3. Install the server with Docker (`server/Dockerfile`) or systemd (`server/arena-ricochet.service`).
4. Trust it: on first start the server makes its own key and certificate in `--tls-dir`. Copy **`server.crt`** (public) into the repo as `resources/net/server.crt`; the app then only talks to that server. **`server.key`** is secret: it stays on the server, with one backup kept by Conor. Losing it means every player has to update the app.
   Then set `SERVER` in `scripts/net/account_protocol.gd` to the server's address: that one line switches on accounts, rewards on the server, the official matches, and the question about crash reports in the app.
   Back up the accounts folder (`--accounts-dir`) every day, somewhere other than the server: it is every player's progress.
5. Run `tools/net/load_test.sh` style clients against it (`-- --load-clients=50 --addr=...`) and set `--max-players`.
6. Later: a domain name instead of the number, e.g. `play.<domain>`.

When there are many players, the same server pack can run on a game-server host such as Edgegap that starts servers near players and charges per match.

## Accounts (D-057)

- **Nothing to sign up for.** The first time the app reaches our server it makes an account by itself: a random number, with no name, email or password.
- **Saved online:** level, Coins, Gems, fighters, titles, borders, season, challenges, match record, player name and selected fighter. A few seconds after anything changes, the phone sends it. Sound and control settings stay on each phone.
- **New phone:** Settings, ACCOUNT, I HAVE A CODE, and type the 16-letter code from the old phone. Up to 5 phones can share an account.
- **Google Play (D-088)**, once set up: the account is linked by itself and comes back on a new phone with no code. See [GOOGLE_SIGN_IN.md](GOOGLE_SIGN_IN.md).
- **No connection:** play as normal. The phone keeps its own copy and sends it later.
- **Two phones played apart:** what was done on both adds up (D-091). The player only has to choose when Google Play leads to a different account than the phone's.
- **Code leaked:** NEW CODE stops the old code and signs out every other phone.
- **DELETE ACCOUNT** removes the online copy and its backup from the server. The phone keeps its progress. Google Play requires this button, plus a web page where people can ask for the same; the page is still to do.

**Faked Coins and unlocks** don't work once the server is on: see [Rewards](#rewards-d-091).

For developers:

- `scripts/autoload/account.gd` (phone), `scripts/net/account_client.gd`, `account_server.gd`, `account_store.gd` (rules and files), `account_protocol.gd` (messages, codes), `scripts/economy/save_data.gd` (what is saved, and checking it).
- It has its own port and version number, so changing `NetProtocol.VERSION` never stops anyone saving. Bump `SaveData.FORMAT` when older apps can't use a new save.
- Try it: `godot --headless --path . -- --server`, then the app with `-- --account-server=127.0.0.1:7778`.
- `tools/net/account_test.sh <godot>` plays two phones through everything above against a real server (in CI, about 45 seconds).
- Measured: a full save is 9 kB and takes the server about 2 ms.

## Rewards (D-091)

- **The phone tells the server what the player did, never what they have.** "Won this battle", "bought this hero", "opened a Drop". The server applies the game's own rules to its own copy, and that copy counts.
- **Nothing feels slower.** The phone does everything at once with the same rules, and normally has the same result. Without a connection it keeps the list and sends it later.
- **Online matches are paid from what the server saw.** Only those give Trophies, and a lost match can't be kept quiet to save a winning streak.
- **Each real day pays once.** Turning the phone's date on or back earns nothing extra. Play without a connection counts on its own days, up to 14 days back.
- **Prices, odds, daily limits** are checked on the server, and what a Drop holds is fixed by a number the server gives out.
- **Progress from before the server is kept**, see the switch below.

**What a cheater can still do:** battles against bots are played on the phone, so the server can't see them. It holds them to what is possible, counts at most 300 a day and never gives Trophies for them. So a changed app can earn like someone who plays bots all day, but no more. A leaderboard should use Trophies.

**Two switches on the server:**

| Option | When |
|---|---|
| `--no-imports` | Add it before the game opens to strangers. Until then a phone with progress from before the server brings it along unchecked, which is what testers need, but it could be made up. Such accounts are marked `imported`. |
| `--test-tools` | Only on a private test server: makes the test tools in Settings work, and believes the phone about heroes and looks. Without it the server takes test Coins away again at the next save. |

For developers:

- `scripts/economy/ledger.gd` is the list and the rules both sides share (`Ledger.apply`). `scripts/net/reward_rules.gd` is what the server believes. `AccountStore._play` puts them together. `NetRoom.receipts` are the results of online matches.
- A new way to earn or spend needs an entry kind in `Ledger`, a shape in `RewardRules.SHAPES` and a line in `PlayerProfile`. `_test_rewards_same_on_both` must do it too.
- **Update the server before the app** when prices, rewards or items change: the server's version of the rules wins.
- `tools/net/rewards_test.sh <godot>` plays a real match with two accounts and compares phone and server (in CI).
- Measured on the development machine: 1 to 2 ms for a normal save, about 9 ms for 100 battles at once.
- For real purchases (#87): grant them from Google's receipt and keep them outside `seal`, or deleting an account and starting again could bring spent Gems back.

## Player safety (D-094)

- **Names** go through a filter on the phone (it says so while you type) and again on the server.
- **PLAY FAIR:** the rules, agreed to once before choosing a name or playing on our server.
- **REPORT and BLOCK:** next to each person on the scoreboard, by tapping them in the lobby, or in Settings, PLAYERS. Only people met in the last 24 hours can be reported. Blocked players are never put in the same quick match or room, and the list is saved with the account.
- **Three different players reporting the same name** change it without waiting for anyone: PLAYER1234, kept for 1 day, then 7, then 30 if it happens again. The player is told.
- **Conor's desk:** Settings, PLAYERS, REPORTS. Shows who was reported and why, most reported first. Give a new name, ban from online play (1 day, 7 days, for good), lift a ban, close the case, or give or take back Coins and Gems. FIND works with any player ID (players see theirs in Settings, ACCOUNT). Every tap asks SURE?, and everything is written to `admin_log.txt` on the server.
- **Bans** stop online play only. A ban follows the Google Play account to a new game account. Someone without Google can start again, but with nothing.
- **Playing on our server needs an account**, or bans and reports would mean nothing. It is made by itself.
- Wi-Fi play has the name filter but no report or block: there is no server, and you know who you're playing.

**Switch-on:** all of it starts with the server. To open the desk, put Conor's player ID in `admins.txt` in the accounts folder, one ID a line:

```
echo "K7QXM-2AB9C  # Conor" >> /home/game/accounts/admins.txt
```

Whoever has Conor's recovery code can use the desk too, so keep it private.

For developers: `name_filter.gd` (word lists, in ROT13), `safety_desk.gd` (reports, bans, the desk), `NetServer` "Player safety", `player_card.gd`, `players_popup.gd`, `admin_popup.gd`, `rules_popup.gd`. The player id (`AccountProtocol.tag_of`) travels in a player's look as `tag`; only our server puts it there. `load_test.sh` style clients have no accounts, so test a server with `--test-tools`. Pictures: `--ui-tour --screens=safety`.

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

- `scripts/net/net_protocol.gd`: message ids, constants, body packing. Bump `VERSION` whenever packets change (the history is beside the constant).
- `scripts/net/net_room.gd`: one match on the server, no sockets (unit-tested).
- `scripts/net/net_server.gd`: ENet host, lobby, rooms, rate limits, seats kept for lost phones (`sessions`). Rooms are stepped on worker threads, so `NetRoom.step` must touch only its own room.
- `scripts/net/net_security.gd`: DTLS options. Local addresses are encrypted but not checked (another phone can't have a known certificate); all others must match `resources/net/server.crt`, or the phone's certificate authorities if that file is missing.
- `scripts/net/net_predictor.gd`: your own launch, shown at once and corrected by every snapshot.
- `scripts/net/net_stats.gd`: the `--stats` line.
- `tools/net/lag_proxy.py`: a bad connection on demand (delay, jitter, loss, cut one phone off).
- `scripts/net/net_client.gd`: phone connection.
- `scripts/net/net_mirror.gd`: phone copy of the match; drives the normal `SimWorld` signals so `Match` and every view work unchanged.
- `scripts/autoload/online.gd`: keeps the connection across screens, hosts a server inside the app.
- Channels: 0 reliable (lobby, events, paint, result), 1 unreliable ordered (snapshots). 60 server ticks a second, a snapshot every 3 ticks, stats every 10th snapshot.
