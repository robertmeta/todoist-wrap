# todoist.el - Emacs Interface for Todoist CLI

<p align="center">
  <img src="logo.png" alt="todoist-wrap logo" width="200">
</p>

An Emacs package providing a full-featured interface to the Todoist CLI tool, with enhanced accessibility support for Emacspeak users.

## Features

- **View and manage tasks** in an interactive list
- **Create, modify, and complete** tasks
- **Delete tasks** with confirmation
- **Filter tasks** by project, label, priority, date
- **Quick add** with natural language input
- **View projects and labels**
- **Show karma** statistics
- **Today view** for quick daily planning
- **Enhanced Emacspeak support** with custom line reading and auditory icons
- **Evil mode integration** (starts in Emacs state)

## Requirements

- Emacs 27.1 or later
- [Todoist CLI](https://github.com/sachaos/todoist) installed and configured
- Optional: Emacspeak for enhanced audio feedback
- Optional: Todoist Premium for completed tasks and reminders

## Installation

### Install and Configure Todoist CLI

```bash
# Install todoist CLI (macOS with Homebrew)
brew install todoist

# Or download from releases:
# https://github.com/sachaos/todoist/releases

# Configure with your API token
# Get token from: https://todoist.com/prefs/integrations
todoist sync
```

Follow the prompts to authenticate with your Todoist account.

### Install the Emacs package

#### Manual Installation

1. Clone this repository:
   ```bash
   git clone https://github.com/robertmeta/todoist-wrap.git
   ```

2. Add to your Emacs configuration:
   ```elisp
   (use-package todoist
     :ensure nil
     :load-path "~/path/to/todoist-wrap"
     :commands (todoist-list-tasks todoist-today todoist-quick-add)
     :bind (("M-t" . todoist-list-tasks)
            ("s-t" . todoist-today)
            ("s-M-t" . todoist-quick-add)))
   ```

## Usage

### Commands

- `M-x todoist-list-tasks` - Open the main tasks list
- `M-x todoist-today` - Show today's tasks
- `M-x todoist-list-projects` - View all projects
- `M-x todoist-list-labels` - View all labels
- `M-x todoist-show-karma` - Display karma statistics
- `M-x todoist-quick-add` - Quick add task with natural language

### Keybindings in todoist-mode

| Key   | Command                          |
|-------|----------------------------------|
| `RET` | View task details                |
| `a`   | Add new task                     |
| `q`   | Quick add (natural language)     |
| `e`   | Edit/modify task                 |
| `c`   | Complete task                    |
| `d`   | Delete task (with confirmation)  |
| `g`   | Refresh view                     |
| `r`   | Refresh view (alternative)       |
| `n/p` | Next/previous line               |
| `Q`   | Quit window                      |

#### Filters

| Key | Command                |
|-----|------------------------|
| `f` | Apply custom filter    |
| `t` | Show today's tasks     |
| `o` | Show overdue tasks     |
| `P` | Filter by project      |
| `L` | Filter by label        |
| `1-4` | Filter by priority   |

#### Views

| Key | Command                |
|-----|------------------------|
| `vp` | View projects         |
| `vl` | View labels           |
| `vk` | View karma            |

### Display Format

Tasks are displayed in a table format:

```
ID        PRIORITY  PROJECT       DUE         TASK
--------------------------------------------------------------------------------
12345678  p1        Work          Today       Complete project proposal
12345679  p2        Personal      Tomorrow    Buy groceries
12345680  p3        Work          Wed         Review pull requests
```

## Emacspeak Support

This package includes comprehensive Emacspeak integration:

### Custom Line Reading

When navigating with Emacspeak, lines are read in a cleaner format:
- **Visual**: `12345678  p1  Work  Today  Complete project proposal`
- **Spoken**: "Complete project proposal, priority 1, Work project, due today"

The spoken format:
- Starts with the task content (most important)
- States the priority level
- Mentions the project
- Announces the due date
- Skips visual formatting noise

### Auditory Icons

- **Opening task list**: "open-object" sound
- **Creating task**: "item" sound
- **Completing task**: "task-done" sound
- **Deleting task**: "delete-object" sound

## Configuration

### Customization Variables

```elisp
;; Path to todoist command (if not in PATH)
(setq todoist-command "/usr/local/bin/todoist")

;; Default filter for main view
(setq todoist-default-filter nil)  ; nil shows all tasks

;; Enable automatic sync before operations
(setq todoist-auto-sync t)
```

### Example Configuration

```elisp
(use-package todoist
  :ensure nil
  :load-path "~/projects/robertmeta/todoist-wrap"
  :commands (todoist-list-tasks todoist-today todoist-quick-add)
  :init
  (setq todoist-auto-sync t)
  (setq todoist-default-filter nil)
  :bind (("M-t" . todoist-list-tasks)
         ("s-t" . todoist-today)
         ("s-M-t" . todoist-quick-add)))
```

## Workflow Examples

### Daily planning workflow

1. `M-x todoist-today` - See today's tasks
2. Press `a` - Add new task
3. Fill in task details
4. Press `c` on completed tasks
5. Press `g` to refresh

### Quick task capture

1. `M-x todoist-quick-add`
2. Enter task using natural language: "Buy milk tomorrow #Shopping @errands p1"
3. Task is created with project, label, priority, and date automatically

### Project-based work

1. `M-x todoist-list-tasks`
2. Press `P` - Filter by project
3. Select project
4. Work through tasks with `c` to complete
5. Press `a` to add more tasks to the project

## Todoist Filter Expressions

The todoist CLI supports powerful filter expressions:

- `today` - Tasks due today
- `overdue` - Overdue tasks
- `p1`, `p2`, `p3`, `p4` - Filter by priority
- `@label` - Tasks with specific label
- `#project` - Tasks in specific project
- `7 days` - Tasks due in next 7 days
- `no date` - Tasks without due date

You can combine filters:
- `today & p1` - High priority tasks due today
- `@work | @personal` - Tasks with either label
- `#Work & overdue` - Overdue work tasks

## Development

### Project Structure

```
todoist-wrap/
├── README.md           # This file
├── CLAUDE.md          # Development guide for AI assistance
├── todoist.el         # Main package file
├── LICENSE            # MIT License
└── .gitignore         # Git ignore patterns
```

### Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

### Known Limitations

- Output parsing depends on todoist CLI format stability
- Some premium features (completed tasks list, reminders) require Todoist Premium subscription
- Subtask management not yet fully implemented
- No offline mode (requires internet connection for sync)

### Roadmap

- [ ] Subtask display and management
- [ ] Section support
- [ ] Inline task editing
- [ ] Bulk operations (multi-select)
- [ ] Custom sorting options
- [ ] Task scheduling/postpone helpers
- [ ] Integration with org-mode
- [ ] Comments and collaboration features
- [ ] Recurring task management
- [ ] Task templates

## License

MIT License - see LICENSE file for details.

## Acknowledgments

- Built for the [Todoist CLI](https://github.com/sachaos/todoist) by Sacha Chua
- Emacspeak integration inspired by T.V. Raman's Emacspeak project
- Created as an accessibility-first interface to Todoist
- Follows the pattern established by jira-wrap, gh-wrap, and other -wrap projects

## See Also

- [Todoist CLI](https://github.com/sachaos/todoist) - The underlying CLI tool
- [Emacspeak](https://github.com/tvraman/emacspeak) - The complete audio desktop
- [jira-wrap](https://github.com/robertmeta/jira-wrap) - Similar package for Jira
- [gh-wrap](https://github.com/robertmeta/gh-wrap) - Similar package for GitHub
