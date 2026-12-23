package domain

import (
	"fmt"
	"strings"

	"github.com/google/uuid"
)

// NewID generates an identity of the form `<prefix>-<uuid>`, e.g. `dummy-3f2a9c1e-…`.
//
// Every aggregate wraps it in its own type and prefix: an id then says what it identifies,
// and the id of one aggregate is never accepted as another's. The UUID is a version 7, which grows
// with time: it keeps the order of rows that the database's clock gave the same creation time.
func NewID(prefix string) string {
	return prefix + "-" + uuid.Must(uuid.NewV7()).String()
}

// ParseID checks that raw is an identity with that prefix.
func ParseID(prefix, raw string) (string, error) {
	suffix, found := strings.CutPrefix(raw, prefix+"-")
	if parsed, err := uuid.Parse(suffix); !found || err != nil || parsed.String() != suffix {
		return "", NewInvalidError("InvalidID", fmt.Sprintf("invalid %s id: %q", prefix, raw))
	}
	return raw, nil
}
