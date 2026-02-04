# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an Emacs Lisp package that provides an interface to the Todoist CLI tool (`todoist`). It's a single-file package (`todoist.el`) that wraps the Todoist CLI and provides an interactive Emacs interface for viewing and managing Todoist tasks, projects, and labels, with enhanced Emacspeak support for accessibility.

## Architecture

### Core Components

- **Command Execution Layer** (`todoist--run-command`): Wraps calls to the external `todoist` CLI tool, handling output parsing and error handling
- **Task Parsing** (`todoist--parse-task-list-output`): Parses CLI output into Emacs property lists
- **Display Layer** (`todoist--display-tasks`, `todoist--insert-task`): Renders tasks in a tabular format with text properties for navigation
- **Text Properties**: Each task line stores `:todoist-task-id` and `:todoist-task-data` as text properties for point-based operations
- **Emacspeak Integration**: Custom line reading (`todoist--emacspeak-speak-line`) and auditory icons for accessibility

### Data Flow

1. User invokes command (e.g., `todoist-list-tasks`)
2. Command runs `todoist` CLI with appropriate arguments
3. Output parsed into property lists
4. Tasks inserted into buffer with text properties
5. Text properties enable all point-based operations (complete, modify, delete, etc.)

### Key Design Patterns

- Uses text properties (`todoist-task-id`, `todoist-task-data`, `emacspeak-speak`) to attach metadata to display lines
- Buffer-local variables (`todoist-current-project`, `todoist-current-filters`) track current view state
- All task operations use `todoist--get-task-at-point` to get the current task
- Refresh preserves line position after reloading data

## Development Commands

Since this is an Emacs Lisp package without a build system:

### Testing in Emacs

```elisp
;; Load the package
(load-file "todoist.el")

;; Or with use-package
(use-package todoist
  :ensure nil
  :load-path "~/projects/robertmeta/todoist-wrap")
```

### Manual Testing

1. Ensure todoist CLI is installed and configured: `todoist sync`
2. Load `todoist.el` in Emacs
3. Run `M-x todoist-list-tasks`

### Testing todoist CLI Output

When debugging parsing issues, test the CLI directly:

```bash
# Test plain output format
todoist list

# Test with filters
todoist list -f "today"

# Test projects
todoist projects

# Test labels
todoist labels
```

## Known Constraints

- **External Dependency**: Requires `todoist` CLI to be installed and configured
- **Output Parsing**: Parsing logic depends on todoist CLI output format
- **Interactive Creation**: Some operations may use todoist CLI's interactive features
- **Single File Package**: All code in one file (`todoist.el`) - no module system
- **Premium Features**: Some features (completed tasks, reminders) require Todoist premium

## Interactive Commands

Main entry points and standalone commands:

- `todoist-list-tasks` - Main entry point, list all tasks
- `todoist-today` - Quick filter for today's tasks
- `todoist-list-projects` - Show all projects
- `todoist-list-labels` - Show all labels
- `todoist-show-karma` - Display karma stats
- `todoist-quick-add` - Quick add using natural language

## Todoist CLI Capabilities

### Task Management
- **list** - Show all tasks (with optional filter)
- **show** - Show task detail
- **add** - Add task with priority, labels, project, date, reminders
- **modify** - Modify task attributes
- **close** - Complete/close task
- **delete** - Delete task
- **quick** - Quick add with natural language

### Organization
- **projects** - List all projects
- **add-project** - Create new project
- **labels** - List all labels

### Additional
- **completed-list** - Show completed tasks (premium only)
- **karma** - Show karma statistics
- **sync** - Sync cache with Todoist servers

### Filters
Todoist supports powerful filter expressions:
- `today` - Tasks due today
- `overdue` - Overdue tasks
- `p1` - Priority 1 tasks
- `@label` - Tasks with specific label
- `#project` - Tasks in specific project
- Custom filter expressions supported

## Code Conventions

- Use `todoist--` prefix for private functions
- Use `todoist-` prefix for interactive commands and customization variables
- Buffer-local variables use `defvar-local`
- Emacspeak integration uses `with-eval-after-load` and advice to avoid hard dependency
- Evil mode integration also uses `with-eval-after-load` to avoid hard dependency

## Customization Hooks

todoist-wrap provides hooks for customizing workflow behavior:

- **`todoist-before-complete-hook`** - Called before completing a task. Functions receive `(task-id task-data)`. If any function returns `nil`, the completion is cancelled.
- **`todoist-after-complete-hook`** - Called after successfully completing a task. Functions receive `(task-id task-data)`.
- **`todoist-before-add-hook`** - Called before adding a task. Functions receive `(content)`.
- **`todoist-after-add-hook`** - Called after adding a task. Functions receive `(task-id content)`.

### Common Use Cases

1. **Automated Logging**: Track completed tasks in org-mode or other system
2. **Custom Notifications**: Alert when high-priority tasks are added
3. **Integration**: Sync with other productivity tools
4. **Validation**: Enforce task naming conventions

## Future Enhancements

Potential improvements not yet implemented:
- Multiple selection for bulk operations
- Drag and drop task reordering
- Inline task editing
- Subtask management
- Section support
- Collaboration features (comments, sharing)
- Rich task details view
- Custom sorting options
- Persistent filter configurations
