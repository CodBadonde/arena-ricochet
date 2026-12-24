# Android builds

## Getting a test build on your phone

1. On the phone, open the repo's **Releases** page: https://github.com/CodBadonde/arena-ricochet/releases
2. Open the newest **Test build 0.1.N** and tap the `.apk` file to download it.
3. Open the download. If Android asks, allow installs from that app (browser or Files), then tap **Install**.

Every merge to `main` publishes a new test build automatically. New builds install over old ones.
If Android ever says the app "conflicts with an existing package", uninstall Slam Stones once and install again (this happens only if the debug signing key changed, see below).

Pull requests also build an APK and publish it as a **Preview: PR #N** pre-release (replaced on every push), so a change can be tried on the phone before merging. It is also on the PR's **Checks** tab → *Android build* → *Artifacts* (zipped, needs a GitHub login).

## How the pipeline works

`.github/workflows/android.yml`, on `ubuntu-latest`:

1. Downloads Godot 4.8 stable and its export templates from the official GitHub release (cached).
2. Prepares a debug keystore (from the `ANDROID_DEBUG_KEYSTORE_BASE64` repo secret if set, otherwise generated once and kept in the Actions cache) and writes Godot editor settings pointing at the runner's Android SDK and JDK 17.
3. Imports the project and runs the headless simulation tests (`tests/run_tests.gd`).
4. Tests and builds the reminders library into `addons/reminders.aar` (see below), and the Google Play library into `addons/playgames.aar` ([GOOGLE_SIGN_IN.md](GOOGLE_SIGN_IN.md)).
5. Sets `version/code` to the workflow run number and exports `build/arena-ricochet-0.1.N.apk` (arm64, debug, Gradle build).
6. Checks the APK contains both libraries, then uploads it as an artifact; on `main` also creates a pre-release `test-build-N` with the APK attached.

### Making the debug key permanent (optional)

The cached key is evicted if no build runs for 7 days. To pin it, create a keystore once and store it as a repo secret:

```
keytool -genkeypair -keystore debug.keystore -storepass android -alias androiddebugkey \
  -keypass android -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Android Debug,O=Android,C=US"
base64 -w0 debug.keystore
```

Paste the output into **Settings → Secrets and variables → Actions → New repository secret**, name `ANDROID_DEBUG_KEYSTORE_BASE64`. Never commit keystores.

## The Google Play build (D-090)

Google Play doesn't take our test APKs. It wants a signed release **app bundle** (`.aab`). The same workflow makes one after every test build:

| | Test build | Google Play build |
|---|---|---|
| File | `.apk`, installs straight onto a phone | `.aab`, only for uploading to Play Console |
| Release page | `test-build-N` | `store-build-N` (only from `main`, only once the key below is set) |
| Signed with | debug key | Conor's upload key; Google then signs what players get |
| Test tools, GEMS tab with dollar prices | yes | no (`BuildInfo.is_store()`) |

- `tools/android/check_store_build.sh` stops the build if anything is wrong: app ID, version, Android version, debug mode, a permission that `docs/store` doesn't mention, or files that must not ship.
- Pull requests make and check a bundle too, signed with a throwaway key.
- See the game as the store has it: `godot --path . -- --store`. Test: `--ui-tour --screens=storebuild`, with and without `--store`.
- Uploading is always done by Conor, by hand.

### The upload key

One GitHub secret, `UPLOAD_KEY`: an RSA private key (PKCS#8, base64, one line). `tools/android/upload_keystore.py` turns it into a keystore for the few minutes it is needed. The same key always gives the same certificate, which is how Google knows us, so the fixed values in that file must never change.

- Set it at **Settings → Secrets and variables → Actions → New repository secret**. The easiest way to make one is the page Claude sent Conor. On a computer: `openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 | openssl pkcs8 -topk8 -nocrypt -outform DER | base64 -w0`
- Keep a copy in a password manager: GitHub never shows a secret again. If it is lost, [Google can reset it](https://support.google.com/googleplay/android-developer/answer/9842756?hl=en); players aren't affected.
- Never put it in the repo, a chat or a log. Pull requests never get it.

## Building locally

Install Godot 4.8 stable, its export templates, Android SDK (build-tools) and JDK 17. In **Editor Settings → Export → Android** set the SDK and JDK paths, run `tools/android/build_reminders.sh`, `tools/android/build_playgames.sh` and **Project → Install Android Build Template**, then **Project → Export → Android → Export Project** (debug). App ID: `com.codbadonde.slamstones`.

## The reminders library (D-065)

Phone notifications need a piece of Java that Android can wake while the game is closed. It is in `tools/android/reminders` and has no dependencies. Godot's Gradle build includes every `.aar` in `addons/`, so nothing else is set up. `addons/reminders.aar` is built, not committed.

- Build: `tools/android/build_reminders.sh` (needs `ANDROID_HOME`, or pass an `android.jar`)
- Test: `gradle -p tools/android/reminders test`
- On a phone: Settings, tap the version number seven times, TEST NOTIFICATION, then leave the game. Closing the game with *Force stop* cancels reminders until it is opened again; that is Android's rule.

## Testing without a phone

- Desktop: run the project in the editor; mouse emulates touch.
- Headless tests: `godot --headless --path . -s res://tests/run_tests.gd`
- Screenshot tour (needs a display, e.g. `xvfb-run`): `godot --path . --resolution 2340x1080 -- --tour --shots=/tmp/shots`
