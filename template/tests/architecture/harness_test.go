package architecture_test

import (
	"io/fs"
	"os"
	"path"
	"path/filepath"
	"regexp"
	"strings"
	"testing"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// The instructions agents follow must match the project: every task, link and skill they name
// exists.

var root = filepath.Join("..", "..")

var (
	taskDefinition = regexp.MustCompile(`(?m)^  ([\w:]+):$`)
	// `task name` in inline code, and "task name" starting a line of a code block.
	taskMention = regexp.MustCompile("(?m)(?:`|^)task ([a-z]+(?::[a-z]+)*)")
	link        = regexp.MustCompile(`\]\(([^)#\s]+)`)
)

func read(t *testing.T, file string) string {
	t.Helper()
	content, err := os.ReadFile(filepath.Join(root, file))
	require.NoError(t, err)
	return string(content)
}

func documents(t *testing.T) []string {
	t.Helper()
	found := []string{"AGENTS.md", "README.md"}
	for _, folder := range []string{"docs", ".harness"} {
		err := fs.WalkDir(os.DirFS(root), folder, func(file string, _ fs.DirEntry, err error) error {
			if path.Ext(file) == ".md" {
				found = append(found, file)
			}
			return err
		})
		require.NoError(t, err)
	}
	return found
}

func TestEveryTaskNamedInTheDocumentsExists(t *testing.T) {
	tasks := map[string]bool{"help": true} // an alias of the default task
	for _, match := range taskDefinition.FindAllStringSubmatch(read(t, "Taskfile.yml"), -1) {
		tasks[match[1]] = true
	}
	for _, document := range documents(t) {
		for _, match := range taskMention.FindAllStringSubmatch(read(t, document), -1) {
			assert.True(t, tasks[match[1]], "%s names a task that does not exist: %s", document, match[1])
		}
	}
}

func TestEveryRelativeLinkResolves(t *testing.T) {
	for _, document := range documents(t) {
		for _, match := range link.FindAllStringSubmatch(read(t, document), -1) {
			if target := match[1]; !strings.Contains(target, ":") {
				assert.NoError(t, exists(path.Join(path.Dir(document), target)), "%s links to %s", document, target)
			}
		}
	}
}

func exists(file string) error {
	_, err := os.Stat(filepath.Join(root, file))
	return err
}

func TestEverySkillAndAgentIsNamedAfterItsFile(t *testing.T) {
	skills, err := fs.Glob(os.DirFS(root), ".harness/skills/*/SKILL.md")
	require.NoError(t, err)
	agents, err := fs.Glob(os.DirFS(root), ".harness/agents/*.md")
	require.NoError(t, err)
	require.NotEmpty(t, skills)
	require.NotEmpty(t, agents)

	for _, file := range append(skills, agents...) {
		name := strings.TrimSuffix(path.Base(file), ".md")
		if name == "SKILL" {
			name = path.Base(path.Dir(file))
		}
		_, header, _ := strings.Cut(read(t, file), "---\n")
		header, _, _ = strings.Cut(header, "---\n")
		assert.Contains(t, header, "name: "+name+"\n", file)
		assert.Contains(t, header, "\ndescription:", file)
	}
}

func TestToolSpecificFilesLinkToTheHarness(t *testing.T) {
	links := []string{"CLAUDE.md", ".claude/agents", ".claude/commands", ".claude/rules", ".claude/skills"}
	for _, file := range links {
		info, err := os.Lstat(filepath.Join(root, file))
		require.NoError(t, err)
		assert.NotZero(t, info.Mode()&fs.ModeSymlink, "%s must be a link, not a copy", file)
		assert.NoError(t, exists(file), "%s is a dangling link", file)
	}
}
