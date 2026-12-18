package api

import (
	"crypto/ecdsa"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/binary"
	"encoding/json"
	"strconv"
	"strings"
	"testing"

	"github.com/fxamacker/cbor/v2"

	"photorack/internal/auth"
)

// softKey is a software authenticator: one passkey (P-256) made and used the way a phone would.
type softKey struct {
	rpID, origin string
	key          *ecdsa.PrivateKey
	credID       []byte
	handle       []byte
	count        uint32
}

var b64 = base64.RawURLEncoding

func (k *softKey) authData(flags byte, attested []byte) []byte {
	h := sha256.Sum256([]byte(k.rpID))
	out := append(h[:], flags)
	out = binary.BigEndian.AppendUint32(out, k.count)
	return append(out, attested...)
}

func clientData(typ, challenge, origin string) []byte {
	b, _ := json.Marshal(map[string]any{"type": typ, "challenge": challenge, "origin": origin, "crossOrigin": false})
	return b
}

// create answers the server's registration options.
func (k *softKey) create(t *testing.T, opts map[string]any) map[string]any {
	t.Helper()
	pk := opts["publicKey"].(map[string]any)
	if pk["rp"].(map[string]any)["id"] != k.rpID {
		t.Fatalf("rp: %v", pk["rp"])
	}
	sel := pk["authenticatorSelection"].(map[string]any)
	if sel["residentKey"] != "required" || sel["userVerification"] != "required" {
		t.Fatalf("selection: %v", sel)
	}
	k.handle, _ = b64.DecodeString(pk["user"].(map[string]any)["id"].(string))
	var err error
	k.key, err = ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	k.credID = make([]byte, 16)
	rand.Read(k.credID)
	pub, _ := k.key.PublicKey.Bytes() // 0x04 | x | y
	cose, _ := cbor.Marshal(map[int]any{1: 2, 3: -7, -1: 1, -2: pub[1:33], -3: pub[33:]})
	att := make([]byte, 16) // AAGUID
	att = binary.BigEndian.AppendUint16(att, uint16(len(k.credID)))
	att = append(append(att, k.credID...), cose...)
	k.count = 1
	obj, _ := cbor.Marshal(map[string]any{"fmt": "none", "attStmt": map[string]any{}, "authData": k.authData(0x45, att)})
	id := b64.EncodeToString(k.credID)
	return map[string]any{"id": id, "rawId": id, "type": "public-key", "response": map[string]any{
		"clientDataJSON":    b64.EncodeToString(clientData("webauthn.create", pk["challenge"].(string), k.origin)),
		"attestationObject": b64.EncodeToString(obj),
	}}
}

// get answers the server's sign-in options.
func (k *softKey) get(t *testing.T, opts map[string]any, handle []byte) map[string]any {
	t.Helper()
	pk := opts["publicKey"].(map[string]any)
	if pk["userVerification"] != "required" {
		t.Fatalf("sign-in options: %v", pk)
	}
	k.count++
	cd := clientData("webauthn.get", pk["challenge"].(string), k.origin)
	ad := k.authData(0x05, nil)
	cdh := sha256.Sum256(cd)
	digest := sha256.Sum256(append(append([]byte{}, ad...), cdh[:]...))
	sig, err := ecdsa.SignASN1(rand.Reader, k.key, digest[:])
	if err != nil {
		t.Fatal(err)
	}
	id := b64.EncodeToString(k.credID)
	return map[string]any{"id": id, "rawId": id, "type": "public-key", "response": map[string]any{
		"clientDataJSON":    b64.EncodeToString(cd),
		"authenticatorData": b64.EncodeToString(ad),
		"signature":         b64.EncodeToString(sig),
		"userHandle":        b64.EncodeToString(handle),
	}}
}

func TestPasskeysNeedHTTPS(t *testing.T) {
	e := newEnv(t) // http://example.test
	alice := e.login("alice")
	if f := alice.mustJSON("GET", "/meta/info", nil, 200)["features"].(map[string]any); f["passkeys"] != "" {
		t.Fatalf("features: %v", f)
	}
	if code, b := alice.do("POST", "/auth/passkeys/register/begin", map[string]any{"password": "alice-password-1"}, nil); code != 409 || !strings.Contains(string(b), "passkeys_unavailable") {
		t.Fatalf("register on http: %d %s", code, b)
	}
	if code, _ := (&client{e: e}).do("POST", "/auth/passkey/login/begin", nil, nil); code != 409 {
		t.Fatalf("sign-in on http: %d", code)
	}
	l := alice.mustJSON("GET", "/auth/passkeys", nil, 200)
	if l["info"].(map[string]any)["available"] != false || len(l["passkeys"].([]any)) != 0 {
		t.Fatalf("list: %v", l)
	}
}

func TestPasskeys(t *testing.T) {
	e := newEnv(t)
	e.srv.Cfg.BaseURL, e.srv.Cfg.BaseOrigin = "https://photos.example.test", "https://photos.example.test"
	e.srv.loginRL = auth.NewLimiter(100, 100) // many sign-ins from one address in this test
	alice, bob := e.login("alice"), e.login("bob")
	if f := alice.mustJSON("GET", "/meta/info", nil, 200)["features"].(map[string]any); f["passkeys"] != "photos.example.test" {
		t.Fatalf("features: %v", f)
	}
	k := &softKey{rpID: "photos.example.test", origin: "https://photos.example.test"}

	// Adding one needs the password.
	if code, _ := alice.do("POST", "/auth/passkeys/register/begin", map[string]any{"password": "wrong"}, nil); code == 200 {
		t.Fatal("register with a wrong password")
	}
	opts := alice.mustJSON("POST", "/auth/passkeys/register/begin", map[string]any{"password": "alice-password-1"}, 200)
	cred := k.create(t, opts)
	// Another user cannot finish alice's registration.
	if code, _ := bob.do("POST", "/auth/passkeys/register/finish", map[string]any{"name": "x", "credential": cred}, nil); code != 400 {
		t.Fatalf("bob finished alice's registration: %d", code)
	}
	added := alice.mustJSON("POST", "/auth/passkeys/register/finish", map[string]any{"name": "  My   phone ", "credential": cred}, 200)
	if added["name"] != "My phone" {
		t.Fatalf("added: %v", added)
	}
	id := int(added["id"].(float64))
	// The same registration cannot be finished twice.
	if code, _ := alice.do("POST", "/auth/passkeys/register/finish", map[string]any{"credential": cred}, nil); code != 400 {
		t.Fatalf("second finish: %d", code)
	}
	if e.auditCount("passkey_added", "My phone") != 1 {
		t.Fatal("no audit entry")
	}

	// Signing in with it: no user name, no password, no code.
	anon := &client{e: e}
	begin := anon.mustJSON("POST", "/auth/passkey/login/begin", nil, 200)
	res := anon.mustJSON("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": k.get(t, begin["options"].(map[string]any), k.handle), "client": "mobile"}, 200)
	if res["user"].(map[string]any)["username"] != "alice" || res["token"] == "" {
		t.Fatalf("sign-in: %v", res)
	}
	signedIn := &client{e: e, token: res["token"].(string)}
	if signedIn.mustJSON("GET", "/auth/me", nil, 200)["user"].(map[string]any)["username"] != "alice" {
		t.Fatal("the session is not alice's")
	}
	// The sign-in token is used up.
	if code, _ := anon.do("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": k.get(t, begin["options"].(map[string]any), k.handle)}, nil); code != 401 {
		t.Fatalf("token reused: %d", code)
	}
	// Another account's handle is refused.
	begin = anon.mustJSON("POST", "/auth/passkey/login/begin", nil, 200)
	if code, _ := anon.do("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": k.get(t, begin["options"].(map[string]any), e.srv.Auth.PasskeyHandle(e.userID("bob")))}, nil); code != 401 {
		t.Fatalf("wrong handle: %d", code)
	}
	// A passkey of another site is refused.
	begin = anon.mustJSON("POST", "/auth/passkey/login/begin", nil, 200)
	other := *k
	other.origin = "https://evil.example"
	if code, _ := anon.do("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": other.get(t, begin["options"].(map[string]any), k.handle)}, nil); code != 401 {
		t.Fatalf("other origin: %d", code)
	}

	l := alice.mustJSON("GET", "/auth/passkeys", nil, 200)["passkeys"].([]any)
	if len(l) != 1 || l[0].(map[string]any)["lastUsedAt"] == nil {
		t.Fatalf("list: %v", l)
	}
	if len(bob.mustJSON("GET", "/auth/passkeys", nil, 200)["passkeys"].([]any)) != 0 {
		t.Fatal("bob sees alice's passkey")
	}
	path := "/auth/passkeys/" + strconv.Itoa(id)
	if code, _ := bob.do("PATCH", path, map[string]any{"name": "mine"}, nil); code != 404 {
		t.Fatalf("bob renamed: %d", code)
	}
	if code, _ := bob.do("DELETE", path, nil, nil); code != 404 {
		t.Fatalf("bob deleted: %d", code)
	}
	if code, _ := alice.do("PATCH", path, map[string]any{"name": "Pixel"}, nil); code != 204 {
		t.Fatalf("rename: %d", code)
	}
	if code, _ := alice.do("DELETE", path, nil, nil); code != 204 {
		t.Fatalf("delete: %d", code)
	}
	// A removed passkey no longer signs in.
	begin = anon.mustJSON("POST", "/auth/passkey/login/begin", nil, 200)
	if code, _ := anon.do("POST", "/auth/passkey/login/finish", map[string]any{"token": begin["token"], "credential": k.get(t, begin["options"].(map[string]any), k.handle)}, nil); code != 401 {
		t.Fatalf("removed passkey: %d", code)
	}

	// An admin's reset of bob's two-step verification (a lost phone) removes his passkeys too.
	bk := &softKey{rpID: k.rpID, origin: k.origin}
	opts = bob.mustJSON("POST", "/auth/passkeys/register/begin", map[string]any{"password": "bob-password-1"}, 200)
	bob.mustJSON("POST", "/auth/passkeys/register/finish", map[string]any{"credential": bk.create(t, opts)}, 200)
	e.setFull("alice", true, true)
	alice.mustJSON("PATCH", "/admin/users/"+strconv.FormatInt(e.userID("bob"), 10), map[string]any{"resetTotp": true}, 200)
	var n int
	e.srv.DB.R.QueryRow(`SELECT COUNT(*) FROM passkeys`).Scan(&n)
	if n != 0 {
		t.Fatalf("%d passkeys left after the reset", n)
	}
}

func TestPasskeyNeedsSecondStep(t *testing.T) {
	e := newEnv(t)
	e.srv.Cfg.BaseURL, e.srv.Cfg.BaseOrigin = "https://photos.example.test", "https://photos.example.test"
	alice := e.login("alice")
	e.setFull("alice", false, true) // two-step verification turned on after signing in
	if code, _ := alice.do("POST", "/auth/passkeys/register/begin", map[string]any{"password": "alice-password-1", "code": "000000"}, nil); code != 403 {
		t.Fatalf("register without the code: %d", code)
	}
}
