-- The desired schema. Edit this file, then run `task atlas:diff NAME=add_something`: Atlas
-- compares it with the migrations and writes the missing one.
-- Every table carries the same base columns: a prefixed id, timestamps and a soft-delete mark.

CREATE TABLE "dummies" (
    "id"          varchar(64) PRIMARY KEY,
    "name"        varchar(200) NOT NULL,
    "description" text         NOT NULL,
    "created_at"  timestamptz  NOT NULL DEFAULT now(),
    "updated_at"  timestamptz  NOT NULL DEFAULT now(),
    "deleted_at"  timestamptz
);
CREATE INDEX "ix_dummies_deleted_at" ON "dummies" ("deleted_at");
