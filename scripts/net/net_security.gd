class_name NetSecurity
extends RefCounted
## Encryption for online play (D-043). All traffic is DTLS (TLS for UDP), so
## nobody on the same Wi-Fi or on the way can read or change it.
##
## A server on the internet must also prove who it is: the app either knows its
## certificate (PINNED_CERT, the public half, safe to ship) or checks it against
## the phone's own list of certificate authorities. Servers on the local network
## (another phone) can't have a known certificate, so there the traffic is
## encrypted but the server isn't checked.

## Certificate of our own server, copied here once the server exists.
const PINNED_CERT: String = "res://resources/net/server.crt"
## Name inside certificates made by `server_options`.
const CERT_NAME: String = "arena-ricochet"
const KEY_FILE: String = "server.key"
const CERT_FILE: String = "server.crt"
const KEY_BITS: int = 2048


## True for this device and private network addresses.
static func is_local(address: String) -> bool:
	var a: String = address.strip_edges().to_lower()
	if a == "localhost" or a == "::1" or a.ends_with(".local"):
		return true
	if not a.is_valid_ip_address() or a.contains(":"):
		return false
	var p: PackedStringArray = a.split(".")
	var first: int = int(p[0])
	var second: int = int(p[1])
	return first == 127 or first == 10 or (first == 192 and second == 168) \
		or (first == 172 and second >= 16 and second <= 31) or (first == 169 and second == 254)


static func client_options(address: String) -> TLSOptions:
	if is_local(address):
		return TLSOptions.client_unsafe()
	if ResourceLoader.exists(PINNED_CERT):
		return TLSOptions.client(load(PINNED_CERT) as X509Certificate, CERT_NAME)
	return TLSOptions.client()


## The server's key and certificate from `dir`, made on first use. The key never
## leaves that folder. Null if they can't be read or written.
static func server_options(dir: String) -> TLSOptions:
	var key := CryptoKey.new()
	var cert := X509Certificate.new()
	var key_path: String = dir.path_join(KEY_FILE)
	var cert_path: String = dir.path_join(CERT_FILE)
	if FileAccess.file_exists(key_path) or FileAccess.file_exists(cert_path):
		# Never replace an existing identity: phones may already trust it
		if key.load(key_path) != OK or cert.load(cert_path) != OK:
			return null
		return TLSOptions.server(key, cert)
	DirAccess.make_dir_recursive_absolute(dir)
	var crypto := Crypto.new()
	key = crypto.generate_rsa(KEY_BITS)
	cert = crypto.generate_self_signed_certificate(key, "CN=%s,O=Arena Ricochet,C=GB" % CERT_NAME, "20240101000000", "20491231235959")
	if key.save(key_path) != OK or cert.save(cert_path) != OK:
		return null
	if OS.get_name() == "Linux":
		FileAccess.set_unix_permissions(key_path, FileAccess.UNIX_READ_OWNER | FileAccess.UNIX_WRITE_OWNER)
	return TLSOptions.server(key, cert)


## An unguessable ticket that lets a phone back into its match.
static func make_token() -> String:
	return Crypto.new().generate_random_bytes(16).hex_encode()
