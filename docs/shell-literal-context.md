# Explicit shell literal protection

The keyboard avoids automatic spelling changes in narrowly identified shell
command positions: immediately after `sudo`, `doas`, or `nohup`, after their
explicit end-of-options marker, after `sudo/doas -u USER`, or on a line
beginning with a conventional `$` or `user@host:path$` prompt. The raw,
bounded cursor context is local and is not uploaded. The shell guard does not
introduce a command word list or modify the spelling dictionary; manual
suggestions and user-approved fixes remain available. A guessed command is
not automatically learned into the prose profile.

Ordinary ambiguous words (`run`, `which`, `command`, `use`, `exec`) do not
activate this protection on their own. A prompt can be truncated by the host,
so this is a conservative aid rather than a complete shell parser or a
guarantee that every technical literal will be protected. In terminal or code
fields where exact text matters, disabling autocorrection remains the
strongest guarantee.

## Reproducible local evidence

On a fresh, frozen synthetic off-centre contact set using 741 unique command
names drawn from installed executable names and declared Zsh completion
commands, explicit shell-context literal preservation improved from 672/741
to 741/741. In ambiguous prose contexts the same method preserved 223/247,
unchanged; this broader technical-literal criterion still fails the 99%
target. Separate 187 mechanically generated prose typo controls retained
139 correct, unchanged. The older 1,214-case CLI regression improved by
three literal retentions. These are native, synthetic-contact comparisons,
not actual Gboard or physical iPhone results.

The 14,648-case historical motor/valid-literal decision corpus, 14,075-case
fresh motor decision corpus, and 5,098 clean-token controls were unchanged
under the narrow guard. The Swift integration regression covers cold
fallback, warm suggestions, manual selection, newline/prompt context and
user-reviewed mappings. Device and simulator verification are required
before a release is considered complete.

## Exact boundary-computation improvement

The existing frequent completion IDs are partitioned by initial letter,
preserving their within-bucket order. Candidate prefixes are checked against
immutable mapped-index string views before allocating display strings. The
candidate ranking and full records (raw boundary decision, visible decision,
and first suggestion) remained exactly equal on 14,648 + 14,075 motor/control
records and 5,098 clean records outside the newly explicit shell contexts.

A same-process, same-row, alternating AB/BA native C-ABI CPU benchmark on a
pinned Linux virtual CPU recorded representative p95 595 to 450 microseconds,
full 14,075-case p95 793 to 537 microseconds, and 5,098 clean p95 147 to 32
microseconds. Each row ran twice. This is local virtual CPU evidence, not a
physical iPhone latency, memory or hosted simulator measurement. The hard
physical latency and memory criteria remain to be verified.
