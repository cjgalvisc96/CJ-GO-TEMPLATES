-- name: AddDummy :exec
INSERT INTO dummies (id, name, description)
VALUES (@id, @name, @description);

-- name: GetDummy :one
SELECT id, name, description
FROM dummies
WHERE id = @id AND deleted_at IS NULL;

-- name: ListDummies :many
SELECT id, name, description
FROM dummies
WHERE deleted_at IS NULL
ORDER BY created_at, id
LIMIT sqlc.arg(page_limit)::bigint OFFSET sqlc.arg(page_offset)::bigint;

-- name: CountDummies :one
SELECT count(*)
FROM dummies
WHERE deleted_at IS NULL;

-- name: UpdateDummy :execrows
UPDATE dummies
SET name = @name, description = @description, updated_at = now()
WHERE id = @id AND deleted_at IS NULL;

-- name: DeleteDummy :exec
UPDATE dummies
SET deleted_at = now()
WHERE id = @id AND deleted_at IS NULL;
