---
name: edit-files
description: Use whenever you are about to edit, change, or create a file in this project. All file changes must go through the Edit tool (or Write for new files), never Bash.
---

# Editing files

Every change to an existing file is made with the Edit tool. New files are created with the Write tool.

Never modify files through Bash. That rules out:

- `sed -i`, `awk`, `perl -i`
- Python or other scripts that read, replace and rewrite a file
- heredoc or redirect writes such as `cat > file`, `echo >> file`, `printf > file`
- `tee`, `cp`/`mv` over an existing file to change its content

## Why

- Edit shows the user each change as a reviewable diff.
- Edit fails loudly when the old text does not match; a script's replace can silently do nothing.
- Bundling edits with a build in one Bash command hides the changes from the user.

## Bash is still fine for

Reading, searching, building, running and testing.
