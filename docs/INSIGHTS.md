# Crash reports and play counts (D-096)

So we can see what breaks and where players stop. **Off until our server is on** (`SERVER` in `scripts/net/account_protocol.gd`): without it the game doesn't ask, count, write down or send anything.

## For players

- One question before the first screen, YES or NO THANKS, both the same size. Nothing is kept or sent before a yes. The switch is in Settings, PRIVACY.
- Saying no later throws away what hasn't been sent. What was sent can't be found again: it was only added to totals.
- No name, account number, advertising id or location, and no number that tells one player from another. "Came back after 7 days" is worked out on the phone and sent as a count.

## What we get

| | What | Limits |
|---|---|---|
| Counts per day | New players, tutorial and tour steps, 1st to 100th battle, days opened, minutes, back after 1, 7 and 30 days, battles started, finished and left (solo, online, private) | Only the list in `InsightRules.keys()` |
| Problems | What went wrong, where in the code, which screen, game version, Android version, phone model | Quoted values are cut out of error messages, because one could be a player's name. Deleted 90 days after they were last seen |

**Only players who say yes are counted**, so use it for shares (how many finish the tutorial) and not for how many players there are. Google Play Console has that.

| Kind of problem | Means |
|---|---|
| `crash` | The game closed by itself |
| `freeze` | It stopped responding and Android closed it |
| `memory` | Android needed the memory while the game was on screen: look at this for cheaper phones |
| `stopped` | It was gone and the phone can't say why (before Android 11; can also be a flat battery) |
| `error` | A mistake in our scripts; the game went on. **Test builds only**: Godot leaves these checks out of the Google Play build |

For the exact line of a `crash` in the Google Play build, look in Play Console under Android vitals.

## Reading it

On the server, also while it is running:

```
godot --headless --main-pack arena-ricochet-server.pck -- --insights-report --accounts-dir=/var/lib/arena-ricochet/accounts --days=28
```

## For developers

- `scripts/autoload/insights.gd` (phone), `scripts/data/insight_rules.gd` (what may be sent; used by both sides), `scripts/net/insight_store.gd` (server: adds up, report), `scripts/ui/insights_ask.gd` (the question), `tools/android/exitinfo` (asks Android why the game closed).
- It uses the account server's port and encryption, but a connection of its own that carries no account. Files are in `<accounts-dir>/insights`.
- A new count: add it to `InsightRules.keys()`, call `Insights.count()` or `count_once()`, **and check that `docs/store` still tells the truth.** Update the server first: it drops counts it doesn't know. Purchases (#87) will need one.
- Never sends during a battle. A failed try is repeated later, and a message that arrives twice counts once.
- `tools/net/insights_test.sh <godot>` kills the app in the middle of a battle and reads the report back (in CI).
