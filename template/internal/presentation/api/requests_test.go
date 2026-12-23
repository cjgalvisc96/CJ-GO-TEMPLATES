package api

import (
	"strings"
	"testing"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func TestDecodeValidates(t *testing.T) {
	payload, err := decode[createDummyRequest](strings.NewReader(`{"name":"Widget"}`))
	require.NoError(t, err)
	assert.Equal(t, "Widget", payload.Name)

	for body, detail := range map[string]string{
		`{}`: "name must satisfy required",
		`{"name":"` + strings.Repeat("x", 201) + `"}`: "name must satisfy max=200",
		`{"name":`:   "the body is not the expected JSON",
		`{"name":1}`: "the body is not the expected JSON",
	} {
		_, err := decode[createDummyRequest](strings.NewReader(body))
		require.EqualError(t, err, detail)
	}

	_, err = decode[string](strings.NewReader(`"not a struct"`))
	require.Error(t, err)
}

func TestParsePage(t *testing.T) {
	limit, offset, err := parsePage("", "")
	require.NoError(t, err)
	assert.Equal(t, []int{defaultPageLimit, 0}, []int{limit, offset})

	limit, offset, err = parsePage("200", "3")
	require.NoError(t, err)
	assert.Equal(t, []int{200, 3}, []int{limit, offset})

	for _, query := range [][2]string{{"0", ""}, {"201", ""}, {"x", ""}, {"", "-1"}, {"", "x"}} {
		_, _, err := parsePage(query[0], query[1])
		assert.Error(t, err, query)
	}
}
