// Package application holds what the use cases of every bounded context share.
package application

import "context"

// UnitOfWork is the port that runs a change as one transaction: it commits when fn returns
// nil and rolls back otherwise. A nested Do joins the transaction already in progress.
type UnitOfWork interface {
	Do(ctx context.Context, fn func(ctx context.Context) error) error
}

// Page is one page of a listing, plus the total across all pages.
type Page[T any] struct {
	Items  []T
	Total  int64
	Limit  int
	Offset int
}
