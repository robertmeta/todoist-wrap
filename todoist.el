;;; todoist.el --- Emacs interface for Todoist CLI -*- lexical-binding: t -*-

;; Author: Robert Melton
;; Version: 1.0
;; Package-Requires: ((emacs "27.1"))
;; Keywords: tools, todoist, productivity, tasks

;;; Commentary:

;; This package provides an Emacs interface to the Todoist CLI tool.
;; It allows you to view, create, complete, and manage Todoist tasks from within Emacs.

;;; Code:

(require 'json)

(defgroup todoist nil
  "Interface to Todoist CLI."
  :group 'tools)

(defcustom todoist-command "todoist"
  "Path to the todoist command-line tool."
  :type 'string
  :group 'todoist)

(defcustom todoist-default-filter nil
  "Default filter expression for task list.
If nil, shows all tasks."
  :type '(choice (const :tag "Show all tasks" nil)
                 (string :tag "Filter expression"))
  :group 'todoist)

(defcustom todoist-auto-sync t
  "Whether to automatically sync before operations."
  :type 'boolean
  :group 'todoist)

(defcustom todoist-before-complete-hook nil
  "Hook run before completing a task.
Functions are called with two arguments: TASK-ID and TASK-DATA.
If any function returns nil, the completion is cancelled."
  :type 'hook
  :group 'todoist)

(defcustom todoist-after-complete-hook nil
  "Hook run after successfully completing a task.
Functions are called with two arguments: TASK-ID and TASK-DATA."
  :type 'hook
  :group 'todoist)

(defcustom todoist-before-add-hook nil
  "Hook run before adding a task.
Functions are called with one argument: CONTENT."
  :type 'hook
  :group 'todoist)

(defcustom todoist-after-add-hook nil
  "Hook run after successfully adding a task.
Functions are called with two arguments: TASK-ID and CONTENT."
  :type 'hook
  :group 'todoist)

(defvar todoist-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "RET") 'todoist-view-task-at-point)
    (define-key map (kbd "a") 'todoist-add-task)
    (define-key map (kbd "q") 'todoist-quick-add)
    (define-key map (kbd "e") 'todoist-modify-task-at-point)
    (define-key map (kbd "c") 'todoist-complete-task-at-point)
    (define-key map (kbd "d") 'todoist-delete-task-at-point)
    (define-key map (kbd "g") 'todoist-refresh)
    (define-key map (kbd "r") 'todoist-refresh)
    (define-key map (kbd "n") 'next-line)
    (define-key map (kbd "p") 'previous-line)
    (define-key map (kbd "Q") 'quit-window)
    ;; Filters
    (define-key map (kbd "f") 'todoist-apply-filter)
    (define-key map (kbd "t") 'todoist-today)
    (define-key map (kbd "o") 'todoist-overdue)
    (define-key map (kbd "P") 'todoist-filter-by-project)
    (define-key map (kbd "L") 'todoist-filter-by-label)
    (define-key map (kbd "1") 'todoist-filter-priority-1)
    (define-key map (kbd "2") 'todoist-filter-priority-2)
    (define-key map (kbd "3") 'todoist-filter-priority-3)
    (define-key map (kbd "4") 'todoist-filter-priority-4)
    ;; Views
    (define-key map (kbd "v p") 'todoist-list-projects)
    (define-key map (kbd "v l") 'todoist-list-labels)
    (define-key map (kbd "v k") 'todoist-show-karma)
    (define-key map (kbd "?") 'todoist-help)
    map)
  "Keymap for `todoist-mode'.")

(defvar-local todoist-current-filter nil
  "Current filter applied to the task list.")

(defvar-local todoist-tasks-data nil
  "Cached tasks data for the current buffer.")

;;; Utility functions

(defun todoist--run-command (&rest args)
  "Run todoist command with ARGS and return output.
Signals an error if the command fails."
  (with-temp-buffer
    (let* ((exit-code (apply #'call-process todoist-command nil t nil args))
           (output (buffer-string)))
      (if (zerop exit-code)
          (string-trim output)
        (error "Todoist command failed: %s" output)))))

(defun todoist--sync ()
  "Sync todoist cache if auto-sync is enabled."
  (when todoist-auto-sync
    (message "Syncing with Todoist...")
    (todoist--run-command "sync")
    (message "Sync complete")))

(defun todoist--parse-task-line (line)
  "Parse a single task LINE from todoist output.
Returns a plist with task data.
Format: ID PRIORITY [DATE] PROJECT_PATH CONTENT
The todoist CLI uses columns with multi-space separators."
  (when (and line (not (string-empty-p line)))
    ;;  First extract ID and priority (single space separated)
    (when (string-match "^\\([0-9]+\\) \\(p[1-4]\\) +" line)
      (let* ((id (match-string 1 line))
             (priority (match-string 2 line))
             (rest (substring line (match-end 0)))
             due project content)
        ;; Check for date (format: DD/MM/YY(Day) HH:MM)
        (if (string-match "^\\([0-9/]+([^)]+) [0-9:]+\\) +" rest)
            (progn
              (setq due (match-string 1 rest))
              (setq rest (substring rest (match-end 0))))
          (setq due nil))
        ;; Now match project (starts with #) and content (separated by 5+ spaces)
        (when (string-match "^\\(#[^#]+?\\)     +\\(.+\\)$" rest)
          (setq project (string-trim (match-string 1 rest)))
          (setq content (string-trim (match-string 2 rest))))
        (list :id id
              :priority priority
              :due due
              :project project
              :content content)))))

(defun todoist--parse-task-list-output (output)
  "Parse OUTPUT from todoist list command.
Returns a list of task plists."
  (let ((lines (split-string output "\n" t)))
    (mapcar #'todoist--parse-task-line lines)))

(defun todoist--get-task-at-point ()
  "Get the task data at point."
  (get-text-property (point) 'todoist-task-data))

(defun todoist--get-task-id-at-point ()
  "Get the task ID at point."
  (get-text-property (point) 'todoist-task-id))

(defun todoist--get-projects ()
  "Get list of all projects for completion.
Returns list of project names without # prefix."
  (let* ((output (todoist--run-command "projects"))
         (lines (split-string output "\n" t))
         (projects nil))
    (dolist (line lines)
      (when (string-match "^[0-9]+\\s-+#\\(.+\\)$" line)
        (push (match-string 1 line) projects)))
    (nreverse projects)))

(defun todoist--get-labels ()
  "Get list of all labels for completion.
Returns list of label names without @ prefix."
  (let* ((output (todoist--run-command "labels"))
         (lines (split-string output "\n" t))
         (labels nil))
    (dolist (line lines)
      (when (string-match "^[0-9]+\\s-+@\\(.+\\)$" line)
        (push (match-string 1 line) labels)))
    (nreverse labels)))

;;; Display functions

(defun todoist--format-priority (priority)
  "Format PRIORITY for display."
  (or priority ""))

(defun todoist--format-date (date)
  "Format DATE for display.
Input format: 26/01/12(Mon) 00:00"
  (if (and date (not (string-empty-p date)))
      ;; Extract just the day part: 26/01/12(Mon) -> Mon
      (if (string-match "([^)]+)" date)
          (substring (match-string 0 date) 1 -1)
        date)
    ""))

(defun todoist--insert-task (task)
  "Insert TASK into the current buffer with text properties."
  (let* ((id (plist-get task :id))
         (content (plist-get task :content))
         (priority (todoist--format-priority (plist-get task :priority)))
         (project (or (plist-get task :project) "#Inbox"))
         (due (todoist--format-date (plist-get task :due)))
         (line-start (point))
         (speech-text (format "%s, %s, %s, %s"
                              content
                              priority
                              project
                              (if (string-empty-p due) "no date" due))))
    (insert (format "%-11s %-3s %-8s %-30s %s\n"
                    (truncate-string-to-width id 11 nil nil t)
                    (truncate-string-to-width priority 3 nil nil t)
                    (truncate-string-to-width due 8 nil nil t)
                    (truncate-string-to-width project 30 nil nil t)
                    content))
    (put-text-property line-start (point) 'todoist-task-id id)
    (put-text-property line-start (point) 'todoist-task-data task)
    (put-text-property line-start (point) 'emacspeak-speak speech-text)))

(defun todoist--display-tasks (tasks)
  "Display TASKS in the current buffer."
  (let ((inhibit-read-only t))
    (erase-buffer)
    (insert (format "%-11s %-3s %-8s %-30s %s\n"
                    "ID" "PRI" "DUE" "PROJECT" "TASK"))
    (insert (make-string 100 ?-) "\n")
    (if tasks
        (mapc #'todoist--insert-task tasks)
      (insert "No tasks found.\n"))
    (goto-char (point-min))
    (forward-line 2)))  ; Skip header lines

;;; Interactive commands - Task operations

(defun todoist-view-task-at-point ()
  "View detailed information about the task at point."
  (interactive)
  (let ((task-id (todoist--get-task-id-at-point)))
    (if task-id
        (let ((details (todoist--run-command "show" task-id)))
          (with-current-buffer (get-buffer-create "*Todoist Task*")
            (let ((inhibit-read-only t))
              (erase-buffer)
              (insert details)
              (goto-char (point-min))
              (view-mode))
            (display-buffer (current-buffer))))
      (message "No task at point"))))

(defun todoist-add-task ()
  "Add a new task interactively."
  (interactive)
  (let* ((content (read-string "Task: "))
         (priority (completing-read "Priority: " '("1" "2" "3" "4") nil nil nil nil "4"))
         (projects (todoist--get-projects))
         (project (if projects
                      (completing-read "Project (optional): " projects nil nil)
                    (read-string "Project (optional): ")))
         (due (read-string "Due date (optional, e.g., today, tomorrow, 2026-02-15): "))
         (labels-list (todoist--get-labels))
         (labels (if labels-list
                     (mapconcat 'identity
                                (completing-read-multiple "Labels (optional): " labels-list nil nil)
                                ",")
                   (read-string "Labels (comma-separated, optional): ")))
         (args (list "add" content "-p" priority)))
    (when (run-hook-with-args-until-failure 'todoist-before-add-hook content)
      (when (not (string-empty-p project))
        (setq args (append args (list "-N" project))))
      (when (not (string-empty-p due))
        (setq args (append args (list "-d" due))))
      (when (not (string-empty-p labels))
        (setq args (append args (list "-L" labels))))
      (todoist--sync)
      (apply #'todoist--run-command args)
      (message "Task added: %s" content)
      (run-hook-with-args 'todoist-after-add-hook nil content)
      (todoist-refresh))))

(defun todoist-quick-add ()
  "Quick add a task using natural language."
  (interactive)
  (let ((content (read-string "Quick add (natural language): ")))
    (when (run-hook-with-args-until-failure 'todoist-before-add-hook content)
      (todoist--sync)
      (todoist--run-command "quick" content)
      (message "Task added")
      (run-hook-with-args 'todoist-after-add-hook nil content)
      (todoist-refresh))))

(defun todoist-modify-task-at-point ()
  "Modify the task at point."
  (interactive)
  (let* ((task-id (todoist--get-task-id-at-point))
         (task (todoist--get-task-at-point)))
    (if task-id
        (let* ((current-content (plist-get task :content))
               (content (read-string "New content (leave empty to keep): " current-content))
               (priority (completing-read "Priority (1-4, empty to keep): "
                                         '("" "1" "2" "3" "4") nil nil))
               (projects (todoist--get-projects))
               (project (if projects
                           (completing-read "Project (empty to keep): " projects nil nil)
                         (read-string "Project (empty to keep): ")))
               (due (read-string "Due date (empty to keep): "))
               (args (list "modify" task-id)))
          (when (not (string-empty-p content))
            (setq args (append args (list "-c" content))))
          (when (not (string-empty-p priority))
            (setq args (append args (list "-p" priority))))
          (when (not (string-empty-p project))
            (setq args (append args (list "-N" project))))
          (when (not (string-empty-p due))
            (setq args (append args (list "-d" due))))
          (todoist--sync)
          (apply #'todoist--run-command args)
          (message "Task modified")
          (todoist-refresh))
      (message "No task at point"))))

(defun todoist-complete-task-at-point ()
  "Complete the task at point."
  (interactive)
  (let* ((task-id (todoist--get-task-id-at-point))
         (task (todoist--get-task-at-point)))
    (if task-id
        (when (run-hook-with-args-until-failure 'todoist-before-complete-hook task-id task)
          (todoist--sync)
          (todoist--run-command "close" task-id)
          (message "Task completed!")
          (run-hook-with-args 'todoist-after-complete-hook task-id task)
          (todoist-refresh))
      (message "No task at point"))))

(defun todoist-delete-task-at-point ()
  "Delete the task at point after confirmation."
  (interactive)
  (let* ((task-id (todoist--get-task-id-at-point))
         (task (todoist--get-task-at-point))
         (content (plist-get task :content)))
    (if task-id
        (when (yes-or-no-p (format "Delete task: %s? " content))
          (todoist--sync)
          (todoist--run-command "delete" task-id)
          (message "Task deleted")
          (todoist-refresh))
      (message "No task at point"))))

;;; Interactive commands - Views and filters

;;;###autoload
(defun todoist-list-tasks (&optional filter)
  "List all Todoist tasks.
If FILTER is provided, apply that filter expression."
  (interactive)
  (todoist--sync)
  (let* ((filter (or filter todoist-default-filter))
         (args (if filter (list "list" "-f" filter) (list "list")))
         (output (apply #'todoist--run-command args))
         (tasks (todoist--parse-task-list-output output))
         (buffer (get-buffer-create "*Todoist Tasks*")))
    (with-current-buffer buffer
      (todoist-mode)
      (setq todoist-current-filter filter)
      (setq todoist-tasks-data tasks)
      (todoist--display-tasks tasks))
    (display-buffer buffer)))

;;;###autoload
(defun todoist-today ()
  "Show tasks due today."
  (interactive)
  (todoist-list-tasks "today"))

(defun todoist-overdue ()
  "Show overdue tasks."
  (interactive)
  (todoist-list-tasks "overdue"))

(defun todoist-apply-filter ()
  "Apply a custom filter to the task list."
  (interactive)
  (let ((filter (read-string "Filter expression: ")))
    (todoist-list-tasks filter)))

(defun todoist-filter-by-project ()
  "Filter tasks by project."
  (interactive)
  (let ((project (read-string "Project name: ")))
    (todoist-list-tasks (format "#%s" project))))

(defun todoist-filter-by-label ()
  "Filter tasks by label."
  (interactive)
  (let ((label (read-string "Label name: ")))
    (todoist-list-tasks (format "@%s" label))))

(defun todoist-filter-priority-1 ()
  "Show priority 1 tasks."
  (interactive)
  (todoist-list-tasks "p1"))

(defun todoist-filter-priority-2 ()
  "Show priority 2 tasks."
  (interactive)
  (todoist-list-tasks "p2"))

(defun todoist-filter-priority-3 ()
  "Show priority 3 tasks."
  (interactive)
  (todoist-list-tasks "p3"))

(defun todoist-filter-priority-4 ()
  "Show priority 4 tasks."
  (interactive)
  (todoist-list-tasks "p4"))

(defun todoist-refresh ()
  "Refresh the current view."
  (interactive)
  (let ((line (line-number-at-pos)))
    (todoist-list-tasks todoist-current-filter)
    (goto-char (point-min))
    (forward-line (1- line))))

;;;###autoload
(defun todoist-list-projects ()
  "Show all Todoist projects."
  (interactive)
  (let ((output (todoist--run-command "projects"))
        (buffer (get-buffer-create "*Todoist Projects*")))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert output)
        (goto-char (point-min))
        (view-mode)))
    (display-buffer buffer)))

;;;###autoload
(defun todoist-list-labels ()
  "Show all Todoist labels."
  (interactive)
  (let ((output (todoist--run-command "labels"))
        (buffer (get-buffer-create "*Todoist Labels*")))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert output)
        (goto-char (point-min))
        (view-mode)))
    (display-buffer buffer)))

;;;###autoload
(defun todoist-show-karma ()
  "Show Todoist karma statistics."
  (interactive)
  (let ((output (todoist--run-command "karma"))
        (buffer (get-buffer-create "*Todoist Karma*")))
    (with-current-buffer buffer
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert output)
        (goto-char (point-min))
        (view-mode)))
    (display-buffer buffer)))

(defun todoist-help ()
  "Show help for todoist-mode keybindings."
  (interactive)
  (let ((help-text "Todoist Mode Keybindings:

Task Operations:
  RET - View task details
  a   - Add new task
  q   - Quick add (natural language)
  e   - Edit/modify task at point
  c   - Complete task at point
  d   - Delete task at point
  g/r - Refresh view

Filters:
  f   - Apply custom filter
  t   - Show today's tasks
  o   - Show overdue tasks
  P   - Filter by project
  L   - Filter by label
  1-4 - Filter by priority (p1-p4)

Views:
  v p - View projects
  v l - View labels
  v k - View karma

Navigation:
  n/p - Next/previous line
  Q   - Quit window
  ?   - Show this help"))
    (with-current-buffer (get-buffer-create "*Todoist Help*")
      (let ((inhibit-read-only t))
        (erase-buffer)
        (insert help-text)
        (goto-char (point-min))
        (help-mode))
      (display-buffer (current-buffer)))))

;;; Major mode

(define-derived-mode todoist-mode special-mode "Todoist"
  "Major mode for viewing and managing Todoist tasks.

\\{todoist-mode-map}"
  (setq buffer-read-only t)
  (setq truncate-lines t))

;;; Emacspeak integration

(defun todoist--emacspeak-speak-line ()
  "Speak the current line for Emacspeak users."
  (when (and (boundp 'emacspeak-mode) emacspeak-mode)
    (let ((speech-text (get-text-property (point) 'emacspeak-speak)))
      (when speech-text
        (dtk-speak speech-text)))))

(with-eval-after-load 'emacspeak
  (add-hook 'todoist-mode-hook
            (lambda ()
              (add-hook 'post-command-hook #'todoist--emacspeak-speak-line nil t)))

  (defadvice todoist-list-tasks (after emacspeak activate)
    "Provide auditory icon when opening task list."
    (when (ems-interactive-p)
      (emacspeak-icon 'open-object)))

  (defadvice todoist-add-task (after emacspeak activate)
    "Provide auditory icon when adding task."
    (when (ems-interactive-p)
      (emacspeak-icon 'item)))

  (defadvice todoist-complete-task-at-point (after emacspeak activate)
    "Provide auditory icon when completing task."
    (when (ems-interactive-p)
      (emacspeak-icon 'task-done)))

  (defadvice todoist-delete-task-at-point (after emacspeak activate)
    "Provide auditory icon when deleting task."
    (when (ems-interactive-p)
      (emacspeak-icon 'delete-object))))

;;; Evil mode integration

(with-eval-after-load 'evil
  (evil-set-initial-state 'todoist-mode 'emacs))

(provide 'todoist)

;;; todoist.el ends here
