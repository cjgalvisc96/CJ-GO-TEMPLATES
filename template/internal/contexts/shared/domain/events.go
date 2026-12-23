package domain

import (
	"context"
	"time"

	"github.com/google/uuid"
)

// Event is a fact that happened in the domain.
type Event interface {
	EventName() string
	Metadata() EventMetadata
}

// EventMetadata identifies an occurrence of an event; embed it in every event type.
type EventMetadata struct {
	ID         uuid.UUID
	OccurredAt time.Time
}

// NewEventMetadata stamps an event that happens now.
func NewEventMetadata() EventMetadata {
	return EventMetadata{ID: uuid.New(), OccurredAt: time.Now().UTC()}
}

// Metadata returns the metadata itself, which makes embedding it enough to satisfy Event.
func (m EventMetadata) Metadata() EventMetadata { return m }

// EventPublisher is the port that delivers domain events to whoever subscribed.
type EventPublisher interface {
	Publish(ctx context.Context, events ...Event) error
}

// EventRecorder is embedded in aggregate roots to keep events until they are published.
type EventRecorder struct {
	events []Event
}

// Record remembers an event for later publication.
func (r *EventRecorder) Record(event Event) {
	r.events = append(r.events, event)
}

// PullEvents returns the recorded events and forgets them.
func (r *EventRecorder) PullEvents() []Event {
	events := r.events
	r.events = nil
	return events
}
