package api

import _ "embed"

// The API description, served on /openapi.yaml. The integration tests validate every
// response against it, so it cannot drift from the code.
//
//go:embed openapi.yaml
var openAPISpec []byte

//go:embed docs.html
var docsPage []byte
