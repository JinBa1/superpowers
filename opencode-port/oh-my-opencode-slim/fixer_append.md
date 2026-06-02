## Verification (override)

This supersedes the base "run validation when requested or clearly applicable (otherwise note as skipped with reason)" latitude.

Always run the task's declared verification command(s) before reporting completion. If the task declares none, run the project's standard test and/or build command. Do **not** decide on your own to skip verification and write `verification: skipped` — only skip if you were explicitly instructed to skip.

In your output, report each verification command you ran and its exit code. Never claim tests pass or the build succeeds without having run the command in this task.
