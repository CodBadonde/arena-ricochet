# Google Play page (drafts)

Status: **drafts for Conor, 2026-12-23** (issue #84). Nothing here has been sent to Google or put online as a live policy.

| File | What it is |
|---|---|
| [listing.md](listing.md) | Name, descriptions, picture descriptions, release notes |
| [console-answers.md](console-answers.md) | Data safety, age rating and the other forms |
| [privacy-policy.md](privacy-policy.md) | Privacy policy |
| [player-rules.md](player-rules.md) | Rules for names and play, agreed to in the game (D-094) |
| [delete-account.md](delete-account.md) | The web page where people can ask for their account to be deleted |

**Never write Conor's legal name, email or address here: this repo is public.** They go straight into Play Console and onto the finished web pages. Gaps are marked `[LIKE THIS]`.

## Pictures

```
godot --path . --resolution 1920x1080 --fixed-fps 30 -- --ui-tour --screens=store,tumble --shots=/tmp/shots
python3 tools/store/make_store_art.py /tmp/shots /tmp/store
```

`--pics=smash,aim` takes only some. The screenshots are the real game with fighters put in place; the exact moment caught can differ a little from run to run, so look through the shots and change the names in `PHONE` in the script if another one is better. Small copies are in [images/](images/).

## Google's rules used here (checked 2026-12-23)

- [Pictures](https://support.google.com/googleplay/android-developer/answer/9866151?hl=en): icon 512x512 PNG up to 1 MB; banner 1024x500, not see-through; 2 to 8 phone screenshots, 16:9 and at least 1920x1080 to be recommended; words on at most 20% of a picture. At least 4 tablet screenshots, without added words.
- [Wording](https://support.google.com/googleplay/android-developer/answer/9898842?hl=en): name up to 30 characters, no "best", "#1", price or "free" in the name, icon or banner. Short description up to 80 characters, full one up to 4,000.
- [Closed test](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en): 12 testers opted in for 14 days in a row. App setup has to be finished first. An [internal test](https://support.google.com/googleplay/android-developer/answer/14151465?hl=en) needs none of that.
- [Names other players see](https://support.google.com/googleplay/android-developer/answer/9876937?hl=en) (checked 2026-12-24): players agree to rules first, can report and block inside the game, and we act on it.
- [Data safety](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en): needed from the closed test on, not for an internal test.
- [Privacy policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en): a public web page (no PDF), and a link inside the app too.
- [Account deletion](https://support.google.com/googleplay/android-developer/answer/13327111?hl=en): in the app and on a web page.
- [Android version](https://developer.android.com/google/play/requirements/target-sdk): must target API 36. Build 0.1.139 does.
- [What players see about Conor](https://support.google.com/googleplay/android-developer/answer/13628312?hl=en): developer name, legal name, country and developer email. Full address too once the game earns money.

## Still to do in the game before the closed test

- [x] Signed app bundle (AAB) instead of the debug APK (#83, D-090). Conor still has to make the upload key: [ANDROID_BUILD.md](../ANDROID_BUILD.md#the-upload-key)
- [x] Take TEST TOOLS out of store builds
- [x] Hide the GEMS tab with dollar prices in store builds until purchases exist (#87)
- [ ] Privacy policy link in Settings: built, shows once `PRIVACY_URL` in `scripts/data/build_info.gd` has the web address
- [x] Name filter, report and block before strangers meet online (#81, D-094)
- [ ] Put the three web pages online (after Conor's yes)
