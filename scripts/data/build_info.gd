class_name BuildInfo
extends RefCounted
## Which kind of build this is (D-090). The Google Play build is exported with the
## feature "store" (.github/workflows/android.yml); test builds and the editor
## don't have it. On a computer, `-- --store` shows the game as the store has it.

## Our privacy policy on the web. Empty until the page is online (docs/store):
## Google wants the link inside the app too.
const PRIVACY_URL: String = ""
## The full player rules on the web (docs/store/player-rules.md), the same way.
const RULES_URL: String = ""


## The store build has no developer tools and shows nothing that can't be used yet.
static func is_store() -> bool:
	return OS.has_feature("store") or "--store" in OS.get_cmdline_user_args()
