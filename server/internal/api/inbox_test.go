package api

import (
	"fmt"
	"testing"
	"time"
)

func TestInboxSharesLinksAndSharedUploads(t *testing.T) {
	sharedAddQuiet = 50 * time.Millisecond
	e := newEnv(t)
	alice, bob := e.login("alice"), e.login("bob")
	carol := e.addUser("carol")
	bobID := e.userID("bob")
	inbox := func(c *client) (items []map[string]any, unread int) {
		m := c.mustJSON("GET", "/inbox", nil, 200)
		for _, it := range m["items"].([]any) {
			items = append(items, it.(map[string]any))
		}
		return items, int(m["unread"].(float64))
	}

	// A folder shared with bob: one item for bob, nothing for alice or carol.
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Trip"}, 201)
	alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "username": "bob", "rights": []string{"read"}}, 201)
	items, unread := inbox(bob)
	if unread != 1 || len(items) != 1 || items[0]["kind"] != "share" || items[0]["data"].(map[string]any)["name"] != "Trip" {
		t.Fatalf("bob inbox: %v %d", items, unread)
	}
	if _, n := inbox(alice); n != 0 {
		t.Fatalf("alice got %d", n)
	}
	// Changing the rights of the same share is not a new share.
	alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Trip", "username": "bob", "rights": []string{"read", "create"}}, 200)
	if _, n := inbox(bob); n != 1 {
		t.Fatalf("re-share notified again: %d", n)
	}
	// Shared with Everyone: bob and carol, not alice.
	alice.mustJSON("POST", "/fs/mkdir", map[string]any{"path": "/personal/Party"}, 201)
	alice.mustJSON("POST", "/shares", map[string]any{"path": "/personal/Party", "groupId": 1, "rights": []string{"read"}}, 201)
	if _, n := inbox(carol); n != 1 {
		t.Fatalf("carol: %d", n)
	}
	if _, n := inbox(alice); n != 0 {
		t.Fatalf("alice notified of her own share: %d", n)
	}

	// Mark read: one, then all.
	items, _ = inbox(bob)
	if code, _ := bob.do("POST", "/inbox/read", map[string]any{"ids": []int64{int64(items[0]["id"].(float64))}}, nil); code != 204 {
		t.Fatalf("read: %d", code)
	}
	if m := bob.mustJSON("GET", "/inbox/unread", nil, 200); m["unread"].(float64) != 1 {
		t.Fatalf("after one read: %v", m)
	}
	if code, _ := bob.do("POST", "/inbox/read", map[string]any{}, nil); code != 400 {
		t.Fatalf("empty read: %d", code)
	}
	bob.do("POST", "/inbox/read", map[string]any{"all": true}, nil)
	if _, n := inbox(bob); n != 0 {
		t.Fatalf("after read all: %d", n)
	}
	// Another user's items cannot be marked.
	ci, _ := inbox(carol)
	bob.do("POST", "/inbox/read", map[string]any{"ids": []int64{int64(ci[0]["id"].(float64))}}, nil)
	if _, n := inbox(carol); n != 1 {
		t.Fatal("bob marked carol's item")
	}

	// Uploads into a shared folder: one item per uploader and folder for those who can read it.
	e.mkShared(alice, "/shared/Summer")
	alice.putRules(rule("/shared/Summer", "user", bobID, "read"))
	for i := 0; i < 3; i++ {
		e.uploadID(alice, "/shared/Summer", fmt.Sprintf("s%d.jpg", i))
	}
	deadline := time.Now().Add(5 * time.Second)
	for {
		items, unread = inbox(bob)
		if unread == 1 || time.Now().After(deadline) {
			break
		}
		time.Sleep(20 * time.Millisecond)
	}
	if unread != 1 || items[0]["kind"] != "shared_add" || items[0]["count"].(float64) != 3 || items[0]["data"].(map[string]any)["name"] != "Summer" {
		t.Fatalf("shared add: %v %d", items, unread)
	}
	if _, n := inbox(carol); n != 1 { // carol cannot read Summer: still only the Party share
		t.Fatalf("carol notified about a folder she cannot read: %d", n)
	}

	// A public link opened twice: one item with count 2 for its owner.
	alice.putRules(rule("/shared/Summer", "user", bobID, "read", "share"))
	lk := bob.mustJSON("POST", "/links", map[string]any{"path": "/shared/Summer"}, 201)
	anon := &client{e: e}
	anon.mustJSON("GET", "/public/"+lk["token"].(string), nil, 200)
	anon.mustJSON("GET", "/public/"+lk["token"].(string), nil, 200)
	items, _ = inbox(bob)
	if items[0]["kind"] != "link_opened" || items[0]["count"].(float64) != 2 {
		t.Fatalf("link opened: %v", items[0])
	}

	// Clear.
	if code, _ := bob.do("DELETE", "/inbox", nil, nil); code != 204 {
		t.Fatalf("clear: %d", code)
	}
	if items, _ := inbox(bob); len(items) != 0 {
		t.Fatalf("after clear: %v", items)
	}
}
