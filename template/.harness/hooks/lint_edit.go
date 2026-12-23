//go:build ignore

// Lint and format the Go file an agent just edited.
//
// Reads the tool call as JSON on stdin and fails when problems remain. `go run` turns every failure
// into exit code 1, so .claude/settings.json makes it 2, which hands the problems to the agent. Code that does not compile yet is left alone: an import is often added one edit before
// the code that uses it, and `task check:linter` still catches it.
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"go/format"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
)

func main() {
	var call struct {
		Input struct {
			Path string `json:"file_path"`
		} `json:"tool_input"`
	}
	root, err := filepath.Abs(os.Getenv("CLAUDE_PROJECT_DIR"))
	if err != nil || json.NewDecoder(os.Stdin).Decode(&call) != nil {
		return
	}
	file, err := filepath.Rel(root, call.Input.Path)
	if err != nil || strings.HasPrefix(file, ".") || filepath.Ext(file) != ".go" {
		return // not a Go file of this project
	}
	if problems := check(root, file); problems != "" {
		fmt.Fprintln(os.Stderr, problems)
		os.Exit(1)
	}
}

// check formats the file and returns what is still wrong with it.
func check(root, file string) string {
	path := filepath.Join(root, file)
	source, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	formatted, err := format.Source(source)
	if err != nil {
		return file + ":" + err.Error()
	}
	if !bytes.Equal(source, formatted) {
		if err := os.WriteFile(path, formatted, 0o600); err != nil { // keeps the mode of the file
			return err.Error()
		}
	}

	lint := exec.Command("task", "check:linter", "PATHS=./"+filepath.ToSlash(filepath.Dir(file)))
	lint.Dir = root
	output, _ := lint.Output()
	var problems []string
	for line := range strings.Lines(string(output)) {
		if strings.HasPrefix(line, file+":") &&
			!strings.Contains(line, "(typecheck)") && !strings.Contains(line, "(goimports)") {
			problems = append(problems, strings.TrimSpace(line))
		}
	}
	return strings.Join(problems, "\n")
}
