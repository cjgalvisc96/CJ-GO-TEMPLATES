package infrastructure

import (
	"crypto/rand"
	"crypto/subtle"
	"encoding/base64"
	"fmt"
	"runtime"
	"strings"

	"golang.org/x/crypto/argon2"
)

// The second recommended option of RFC 9106: 64 MiB of memory per password.
const (
	argonTime    = 3
	argonMemory  = 64 * 1024
	argonThreads = 4
	saltLength   = 16
	keyLength    = 32
)

// Argon2Hasher implements application.PasswordHasher with Argon2id.
type Argon2Hasher struct {
	// Hashing is slow and takes memory on purpose; this bounds how many run at once.
	slots  chan struct{}
	noUser string
}

// NewArgon2Hasher returns a hasher that uses one processor per password.
func NewArgon2Hasher() *Argon2Hasher {
	hasher := &Argon2Hasher{slots: make(chan struct{}, runtime.GOMAXPROCS(0))}
	hasher.noUser = hasher.Hash("nobody has this password")
	return hasher
}

// Hash implements application.PasswordHasher. The result carries its settings, so they can
// change without breaking the hashes already stored.
func (h *Argon2Hasher) Hash(password string) string {
	salt := make([]byte, saltLength)
	_, _ = rand.Read(salt) // never fails: see crypto/rand
	key := h.key(password, salt, argonTime, argonMemory, argonThreads)
	encode := base64.RawStdEncoding.EncodeToString
	return fmt.Sprintf("$argon2id$v=%d$m=%d,t=%d,p=%d$%s$%s",
		argon2.Version, argonMemory, argonTime, argonThreads, encode(salt), encode(key))
}

// Verify implements application.PasswordHasher.
func (h *Argon2Hasher) Verify(password, hash string) bool {
	known := hash != ""
	if !known {
		hash = h.noUser
	}
	parts := strings.Split(hash, "$") // "", "argon2id", version, settings, salt, key
	if len(parts) != 6 || parts[1] != "argon2id" {
		return false
	}
	var memory, time uint32
	var threads uint8
	if _, err := fmt.Sscanf(parts[3], "m=%d,t=%d,p=%d", &memory, &time, &threads); err != nil {
		return false
	}
	salt, saltErr := base64.RawStdEncoding.DecodeString(parts[4])
	want, keyErr := base64.RawStdEncoding.DecodeString(parts[5])
	if saltErr != nil || keyErr != nil {
		return false
	}
	got := h.key(password, salt, time, memory, threads)
	return subtle.ConstantTimeCompare(got, want) == 1 && known
}

func (h *Argon2Hasher) key(password string, salt []byte, time, memory uint32, threads uint8) []byte {
	h.slots <- struct{}{}
	defer func() { <-h.slots }()
	return argon2.IDKey([]byte(password), salt, time, memory, threads, keyLength)
}
