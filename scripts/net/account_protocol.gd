class_name AccountProtocol
extends RefCounted
## Messages between the phone and the account server (D-057), and the keys and
## codes that open an account. Pure data, no nodes.
##
## An account is a random id. A phone opens it with its own secret key; a new
## phone gets in with the recovery code, or by itself through Google Play once the
## account is linked (D-088). The phone makes id, key and code, so asking twice
## after a lost reply is harmless. No name, email or password is needed.
##
## Every connection carries one request, `var_to_bytes([VERSION, action, args])`,
## and one reply, `var_to_bytes([status, info])`.

## Bump only when old apps can no longer be served: unlike matches, saving must
## keep working for players who haven't updated.
const VERSION: int = 1
## Address of our server, for accounts and matches. Empty until there is one:
## progress then stays on the phone and nothing is sent anywhere. Set it together
## with resources/net/server.crt (docs/ONLINE.md).
const SERVER: String = ""
const DEFAULT_PORT: int = 7778
const MAX_REQUEST: int = 64 * 1024

# Actions
## {id, key, code, base, seal} and what SYNC has. `base` is the save the phone starts
## from, `seal` the server's signature if it once came from there ("" if not).
const CREATE: String = "create"
## {id, key, log, more, day, choices}. `log` is what the player did (Ledger.entries),
## `more` says another part follows, `day` is the phone's date and `choices` a save with
## what the player picks freely ({} = nothing new).
const SYNC: String = "sync"
const RECOVER: String = "recover"    # {code, key}
const NEW_CODE: String = "new_code"  # {id, key, code}: also signs out every other phone
const DELETE: String = "delete"      # {id, key}
## {auth, key, id, replace, move}. `auth` is Google's one-time code. With id "": find
## the account linked to that Google player. Otherwise link this one; `replace` lets
## go of the Google player it had, `move` takes the player from another account.
const GOOGLE: String = "google"
## {batch, counts, reports}: crash reports and play counts (Insights, D-096). Carries
## no id or key on purpose: it is never about an account.
const INSIGHTS: String = "insights"

## {id, key, do, tag, ...}: the desk for reports, only for accounts in admins.txt (SafetyDesk).
const ADMIN: String = "admin"

# Reply statuses
## {rev, save, seal, upto, time}: the account's save now, after the phone's entry
## number `upto`, and the server's clock. Also `notices` ([[number, text], ...] to show the
## player; SYNC's `notice` says up to which it has them), `name_locked` (the player can't
## change their name until then) and `admin`: may use the desk for reports.
const OK_SAVED: String = "saved"
const FOUND: String = "found"        # {id, rev, save, seal, saved_at}
const DONE: String = "done"
const GONE: String = "gone"          # no such account (deleted)
const SIGNED_OUT: String = "signed_out"
const NO_MATCH: String = "no_match"  # no account has that code
const TAKEN: String = "taken"        # id or code already in use: make new ones
const NO_GOOGLE: String = "no_google"        # Google didn't confirm the player
const OTHER_GOOGLE: String = "other_google"  # the account is linked to another Google player
const BUSY: String = "busy"          # too many tries, or the server is full
const REFUSED: String = "refused"    # not for this account
const BAD: String = "bad"            # malformed request, or an app too old

const CODE_LENGTH: int = 16
const TAG_LENGTH: int = 10


static func encode(message: Array) -> PackedByteArray:
	return var_to_bytes(message)


## [version, action, args] or [] if malformed.
static func decode_request(bytes: PackedByteArray) -> Array:
	var msg: Array = NetProtocol.decode(bytes) if bytes.size() <= MAX_REQUEST else []
	if msg.size() < 3 or typeof(msg[1]) != TYPE_STRING or typeof(msg[2]) != TYPE_DICTIONARY:
		return []
	return msg


## [status, info] or [] if malformed.
static func decode_reply(bytes: PackedByteArray) -> Array:
	if bytes.size() < 8:
		return []
	var msg: Variant = bytes_to_var(bytes)
	if typeof(msg) != TYPE_ARRAY or msg.size() < 2 or typeof(msg[0]) != TYPE_STRING or typeof(msg[1]) != TYPE_DICTIONARY:
		return []
	return msg


## A random id (32 hex characters). Not secret.
static func make_id() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()


## A phone's own secret (64 hex characters).
static func make_key() -> String:
	return Crypto.new().generate_random_bytes(32).hex_encode()


## A recovery code: 16 of 32 letters and digits, 80 random bits, so it can't be guessed.
static func make_code() -> String:
	var out: String = ""
	for byte: int in Crypto.new().generate_random_bytes(CODE_LENGTH):
		out += NetProtocol.CODE_ALPHABET[byte % NetProtocol.CODE_ALPHABET.length()]
	return out


## The player id others may see (D-094): always the same for an account, but the
## account's own id can't be worked out from it.
static func tag_of(id: String) -> String:
	var out: String = ""
	for byte: int in ("slam-stones-player/" + id).sha256_buffer().slice(0, TAG_LENGTH):
		out += NetProtocol.CODE_ALPHABET[byte % NetProtocol.CODE_ALPHABET.length()]
	return out


## Tags become file names, so nothing else may pass.
static func is_tag(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and value.length() == TAG_LENGTH and clean_code(value) == value


## "K7QXM2AB9C" -> "K7QXM-2AB9C".
static func pretty_tag(tag: String) -> String:
	return tag.left(5) + "-" + tag.substr(5)


## "K7QXM2AB9CDEFGH3" -> "K7QX-M2AB-9CDE-FGH3".
static func pretty_code(code: String) -> String:
	var parts: PackedStringArray = []
	for i: int in range(0, code.length(), 4):
		parts.append(code.substr(i, 4))
	return "-".join(parts)


## Tidies a typed code: any case, with or without dashes and spaces.
static func clean_code(text: String) -> String:
	var out: String = ""
	for ch: String in text.to_upper():
		if NetProtocol.CODE_ALPHABET.contains(ch):
			out += ch
	return out


static func is_code(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and value.length() == CODE_LENGTH and clean_code(value) == value


## Lower-case hex of exactly `length`. Ids become file names, so nothing else may pass.
static func is_hex(value: Variant, length: int) -> bool:
	if typeof(value) != TYPE_STRING or value.length() != length:
		return false
	for ch: String in value:
		if not "0123456789abcdef".contains(ch):
			return false
	return true
