// Package contracts declares what each bounded context offers to the others.
//
// Like a .proto file, it holds the messages that cross a boundary and the operations on
// offer. The owning context implements them; consumers depend on this package only.
package contracts

import "context"

// DummySummary is the public view of a dummy.
type DummySummary struct {
	ID   string
	Name string
}

// DummyService is what other contexts may ask the dummy context.
type DummyService interface {
	// GetDummy returns the dummy with that id; found is false when there is none.
	GetDummy(ctx context.Context, id string) (summary DummySummary, found bool, err error)
}
