# Answers for Play Console (draft)

Google's forms change, so read each question before answering. If the game changes, these have to change too.

## App content

| Question | Answer | Why |
|---|---|---|
| Privacy policy | `[WEBSITE]`/privacy | |
| Ads | No | No adverts and no advertising code |
| Sign-in needed to use the app? | No, everything is open | Accounts are made by the game itself |
| Advertising ID | No | The app doesn't ask for that permission |
| Government, financial, health or news app | No | |
| Target age | 13 to 15, 16 to 17, 18 and over | See below |
| Sensitive permissions | None | Internet, network and Wi-Fi state, vibration, notifications, start after reboot (for reminders) |

**Target age.** Choosing any group under 13 brings in Google's Families rules. The risk with 13 and over: Google [can refuse a page](https://support.google.com/googleplay/android-developer/answer/9867159?hl=en) whose pictures look made for young children. Ours show armoured fighters and lava, so this should be fine, but it is Google's call. Teenagers are still children under UK rules, so the [ICO Children's Code](https://ico.org.uk/for-organisations/uk-gdpr-guidance-and-resources/childrens-information/childrens-code-guidance-and-resources/introduction-to-the-childrens-code/) needs a risk check before real online play.

## Data safety

Which column applies depends on the build that is uploaded. Today `SERVER` is empty, so nothing leaves the phone (a private room on the same Wi-Fi goes from phone to phone, encrypted).

| Question | Build without the server | Build with the server |
|---|---|---|
| Does the app collect or share data? | No | Collects: yes. Shares: no |
| Encrypted on the way? | | Yes |
| Can people ask for deletion? | | Yes, in the app and at `[WEBSITE]`/delete-account |
| Personal info: name | | Yes: the player name they choose |
| Personal info: user IDs | | Yes: a random account number, and a scrambled Google Play Games player ID if Google is linked |
| App activity: other actions | | Yes: progress, match record, unlocked items, blocked players, reports |
| App activity: other user-generated content | | Yes: the player name |
| App info and performance: crash logs | | Yes, only from players who say yes (D-096) |
| App info and performance: diagnostics | | Yes: Android version and phone model with a crash report, from players who say yes. Once Google sign-in is on, also collected by Google's own library |
| App activity: app interactions | | The same: play counts, from players who say yes, and Google's library |
| Everything else (location, contacts, photos, messages, payments, device IDs) | | No |
| Required or optional? | | Name, account number, progress: required. Google link, crash logs: optional. Diagnostics and app interactions: optional from us, but Google's library may not be: check on the day |
| What for? | | App functionality, account management, fraud prevention and security. Crash logs, diagnostics and app interactions: analytics. Google's library: analytics |

- The server uses the internet address to answer the phone and to limit repeated tries. It isn't kept in the accounts, and it must not be used to work out where someone is. **Check the server's own logs when it is set up.**
- The hosting company works for us, so using it isn't "sharing" in Google's sense.
- Google sign-in (#78, D-088): how it works and the setup steps are in [GOOGLE_SIGN_IN.md](../GOOGLE_SIGN_IN.md). Its library [collects some data itself](https://developer.android.com/games/pgs/data-collection), and Google leaves it to us to choose the matching boxes. The two rows above are our reading: check them on the day.
- Crash reports and play counts (#79, D-096): what they hold is in [INSIGHTS.md](../INSIGHTS.md). They carry nothing that tells one player from another, but Google still counts them as collected.
- Purchases (#87) add rows.

## Age rating questionnaire

Email: `[CONTACT EMAIL]`. Category: Game.

| Topic | Answer |
|---|---|
| Violence | Yes, mild and unrealistic. Fantasy characters shown as round tokens bump into each other. No blood, no injuries, no deaths: a beaten token bursts and is out of the match |
| Weapons | Some heroes are drawn with one (sword, crossed blades, bomb). They aren't used on people |
| Fear | No horror. A few cartoon monsters |
| Sexual content, nudity | No |
| Bad language | No |
| Alcohol, tobacco, drugs | No |
| Gambling, or games that look like gambling | No |
| Random items | Free crates for winning, with the odds shown. They can't be bought, with money or with Gems |
| Real-money purchases | No (change this with #87) |
| Rewards for coming back | Yes: 14 login gifts, daily and weekly challenges, a season that ends |
| Can players interact? | Yes, once online: player names and set emotes. No chat, no pictures, no voice. Names are filtered, players can report and block each other, and we can rename or ban |
| Shares location | No |

**Likely result (a guess):** PEGI 7. Since June 2026, [rewards for coming back](https://www.reedsmith.com/articles/pegi-launches-interactive-risk-categories-overhauls-age-ratings-for-loot-boxes-in-game-spending-and-communication-features/) alone mean at least PEGI 7. Losing things by not coming back means at least 12, and so do time-limited offers for money. If the form asks what players lose by staying away: season rewards already earned are handed over when the season ends, and a missed login gift waits. Trophies drop a little for everyone at a new season, whether they play or not.
