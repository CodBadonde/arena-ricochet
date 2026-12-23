# Google Play sign-in (D-088)

## In plain words

- Android signs players in to Google Play by itself when a game opens. The game uses that to recognise them: their account is linked without a tap, and **on a new phone their progress is back before the first screen**.
- The recovery code stays as a backup, and for players without Google Play.
- We only get a number that stands for the player in our game. No name, email or contacts.
- **It is off until the steps below are done and the server is running.** Until then nothing in the app contacts Google.

| Situation | What happens |
|---|---|
| New player | Account made and linked, silently |
| New phone, same Google account | Progress restored while the game loads; no tutorial |
| Played on the new phone before Google answered | The player sees both saves and picks one |
| Another Google account on the phone | The account stays as it is; Settings, ACCOUNT offers to link the new one |
| No Google Play, no connection, or Google says no | The game and online saving work as before |
| NEW CODE | Google Play is let go of, then this phone links its own again (whoever had the old code may have linked theirs) |
| DELETE ACCOUNT | The link is deleted too |

## Setup (Conor, about 20 minutes, easier on a computer)

Do this in [Google Play Console](https://play.google.com/console), signed in to the developer account. It is free. It can be done now, but it only starts working once the server runs.

1. **Create the app**, if it isn't there yet: *Create app*, name `Slam Stones`, *Game*, *Free*.
2. In the app: **Grow users → Play Games Services → Setup and management → Configuration**. Choose *No, my game doesn't use Google APIs*, name `Slam Stones`, **Create**.
3. **Credentials → Configure** opens Google Cloud. Consent screen: *External*, name `Slam Stones`, your email, save, then **Publish**. Back in Play Console press *Done*.
4. **Add credential → Android**, then *Create OAuth client*:
   - Type: *Android*
   - Package name: `com.codbadonde.slamstones`
   - SHA-1: `A8:29:F2:FD:3E:3C:82:9C:C9:F1:96:6B:ED:1B:84:34:E1:58:4C:0B` (the key our test builds are signed with)
   - *Create*, *Done*, pick it from the list, **Save changes**.
5. **Add credential → Game server**, then *Create OAuth client*:
   - Type: *Web application*, name `Slam Stones server`, *Create*
   - **Download JSON** and keep that file safe. It holds a secret: never post it in a chat or the repo.
   - *Done*, pick it from the list, **Save changes**.
6. **Testers** tab: add your own Gmail address (the one on your phone).
7. Send Claude the **client ID** from step 5. It ends in `.apps.googleusercontent.com` and is not a secret.

**After the first upload to Google Play:** Google signs the store version with its own key, so repeat step 4 with the SHA-1 from **Test and release → Setup → App signing**. Otherwise sign-in works in test builds but not in the store version.

**Before release:** *Play Games Services → Publishing → Publish*, at least two hours before the game goes live, or only testers can sign in.

## Switching it on (Claude)

1. Accounts must be on first ([ONLINE.md](ONLINE.md#accounts-d-057)).
2. Put the client ID in `CLIENT_ID` in `scripts/autoload/google_play.gd`. The build takes Google's project ID from it.
3. Put the JSON file on the server as `google_client.json`, readable only by the game user: `/var/lib/arena-ricochet/` (systemd) or the `arena-tls` volume (Docker). Restart. The log must say `Google Play sign-in is on`.
4. On a phone: link, clear the app's data, open it again. The progress must come back.
5. Data safety form and privacy policy: we keep a Google Play Games player ID (stored scrambled, for account management, deleted with the account). Google lists what its own library collects [here](https://developer.android.com/games/pgs/data-collection).

If the test builds' signing key ever changes (see [ANDROID_BUILD.md](ANDROID_BUILD.md)), step 4 of the setup needs the new SHA-1. The build log prints it.

## How it works (for developers)

```
Phone                                             Our server                        Google
PlayGamesStarter starts Google's library ───────────────────────────────────▶ signs the player in
Account ─ GooglePlay ─ PlayGamesBridge ◀── one-time code ─────────────────────────┘
   └── "google" {auth, id, key} ──▶ AccountServer ─ GoogleCheck ── code + secret ──▶ access token
                                                          └────── players/me ──────▶ player ID
       done / found + save     ◀── AccountStore.google (rules, one account per Google player)
```

- The phone never says who the player is; only Google does, so a changed app can't open someone else's account.
- `google/<hash>.cfg` on the server points to the account. Only a SHA-256 of the player ID is stored, and Google's token is thrown away.
- `tools/android/playgames` is our Java part, built into `addons/playgames.aar` by `tools/android/build_playgames.sh`. `addons/play_games` tells Godot's Android build to download Google's library. Keep the version the same in both.
- GDScript asks Java for its state each frame, because Google answers on another thread.
- `GoogleCheck` must not use `HTTPRequest.use_threads`: a silent Google then holds up the whole server, matches included.
- Tests: `tools/net/google_test.sh <godot>` (in CI, about 35 seconds) with `tools/net/fake_google.py` in Google's place, and `_test_account_google` in the unit tests. On a computer, `--fake-google=NAME` plays the part of that Google player.
- **Not tested yet:** the real Google service, which needs the setup above.
- iPhone later: Sign in with Apple as another way in, the same shape as `AccountStore.google`.

Google's documentation: [server access](https://developer.android.com/games/pgs/android/server-access), [setup](https://developer.android.com/games/pgs/console/setup), [seamless restore](https://developer.android.com/games/pgs/seamless-restore).
