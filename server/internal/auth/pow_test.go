package auth

import (
	"slices"
	"testing"
	"time"
)

func solve(c PowChallenge) *PowAnswer {
	a := &PowAnswer{PowChallenge: c}
	for i := 0; i < c.Count; i++ {
		n := int64(0)
		for !PowValid(c.Salt, i, n, c.Bits) {
			n++
		}
		a.Nonces = append(a.Nonces, n)
	}
	return a
}

func TestPow(t *testing.T) {
	p := NewPow(make([]byte, 32))
	p.Bits = 8
	a := solve(p.Issue("1.2.3.4|bob"))
	if p.Verify(a, "1.2.3.4|eve") || p.Verify(a, "9.9.9.9|bob") {
		t.Fatal("answer accepted for somebody else")
	}
	easier := *a
	easier.Bits = 0
	if p.Verify(&easier, "1.2.3.4|bob") {
		t.Fatal("difficulty can be lowered by the client")
	}
	wrong := *a
	wrong.Nonces = append([]int64{}, a.Nonces...)
	for PowValid(a.Salt, 3, wrong.Nonces[3], a.Bits) {
		wrong.Nonces[3]++
	}
	if p.Verify(&wrong, "1.2.3.4|bob") || p.Verify(nil, "1.2.3.4|bob") {
		t.Fatal("wrong answer accepted")
	}
	if !p.Verify(a, "1.2.3.4|bob") {
		t.Fatal("correct answer refused")
	}
	if p.Verify(a, "1.2.3.4|bob") {
		t.Fatal("answer accepted twice")
	}
	c := p.Issue("x")
	c.Expires = time.Now().Add(-time.Second).Unix()
	c.Sig = p.sign(c, "x")
	if p.Verify(solve(c), "x") {
		t.Fatal("expired answer accepted")
	}
}

// The same vector is checked by web/src/lib/pow.test.ts and mobile/test/pow_test.dart.
func TestPowVector(t *testing.T) {
	want := []int64{}
	for i := 0; i < 3; i++ {
		n := int64(0)
		for !PowValid("photorack-vector", i, n, 12) {
			n++
		}
		want = append(want, n)
	}
	if !slices.Equal(want, []int64{5216, 721, 678}) {
		t.Fatalf("got %v", want)
	}
}

func TestLockoutLimits(t *testing.T) {
	l := NewLockout()
	l.SetLimits(3, time.Minute)
	for i := 0; i < 2; i++ {
		l.Fail("a")
	}
	if n := l.Failures("a"); n != 2 || len(l.Active()) != 0 {
		t.Fatalf("failures %d, locks %v", n, l.Active())
	}
	l.Fail("a")
	act := l.Active()
	if len(act) != 1 || act[0].Key != "a" || time.Until(act[0].Until) > time.Minute || l.Failures("a") != 3 {
		t.Fatalf("locks %v failures %d", act, l.Failures("a"))
	}
}
