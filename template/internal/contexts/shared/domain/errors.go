package domain

import (
	"errors"
	"fmt"
)

// ErrorKind classifies a domain error; the API derives the HTTP status from it.
type ErrorKind int

// The kinds of domain error. KindUnknown is any error the domain did not raise.
const (
	KindUnknown ErrorKind = iota
	KindInvalid
	KindNotFound
	KindConflict
)

// Error is a business rule that was broken, safe to show to a client.
type Error struct {
	Kind    ErrorKind
	Code    string
	Message string
}

func (e *Error) Error() string { return e.Message }

// NewInvalidError reports a violated invariant of an entity or value object.
func NewInvalidError(code, message string) *Error {
	return &Error{Kind: KindInvalid, Code: code, Message: message}
}

// NewNotFoundError reports a missing aggregate.
func NewNotFoundError(entity, id string) *Error {
	return &Error{
		Kind: KindNotFound, Code: entity + "NotFound", Message: fmt.Sprintf("%s not found: %s", entity, id),
	}
}

// NewConflictError reports a clash with an existing aggregate (e.g. uniqueness).
func NewConflictError(code, message string) *Error {
	return &Error{Kind: KindConflict, Code: code, Message: message}
}

// KindOf returns the kind of a domain error, however deeply it is wrapped.
func KindOf(err error) ErrorKind {
	if domainError, ok := errors.AsType[*Error](err); ok {
		return domainError.Kind
	}
	return KindUnknown
}
