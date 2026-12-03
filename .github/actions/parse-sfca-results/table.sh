#!/usr/bin/env bash
# Write a Markdown table of the violations in a Salesforce Code Analyzer JSON report.
#
# Usage: table.sh [results-file]
#
# Writes violations-table to $GITHUB_OUTPUT as a multi-line value, and prints the
# table to stdout. Rows sort by file name, then by line number within each file.
# A missing report, or one with no violations, gives the header row alone.

set -euo pipefail

file="${1:-sfca_results.json}"
out="${GITHUB_OUTPUT:-/dev/stdout}"
delimiter="SFCA_TABLE_EOF"

table=$(
  echo "| File | Line | Rule | Severity | Message |"
  echo "| ---- | ---- | ---- | -------- | ------- |"
  if [ -f "$file" ]; then
    jq -r '
			# nomention: an @word, such as @IsTest in a PMD message, shows as inline
			# code, so that GitHub does not make it a mention of a user. The word
			# itself does not change, and an @word already in backticks, or in an
			# email address, is left as it is.
			def nomention:
				split("`") as $p | ($p | length) as $n
				| [range(0; $n) as $k
					| if $k % 2 == 1 and ($n % 2 == 1 or $k != $n - 1) then $p[$k]
						else $p[$k] | gsub("(?<![A-Za-z0-9_.@/])(?<m>@[A-Za-z0-9_](?:[A-Za-z0-9_./-]*[A-Za-z0-9_])?)"; "<code>\(.m)</code>")
						end]
				| join("`");
			.violations
			| map(. as $v | ($v.locations[$v.primaryLocationIndex]) as $loc
				| { file: $loc.file, line: $loc.startLine, rule: $v.rule, severity: $v.severity, message: $v.message })
			| sort_by(.file, .line)
			| .[]
			| "| \(.file) | \(.line) | \(.rule) | \(.severity) | \(.message | gsub("\\|"; "\\|") | gsub("\n"; " ") | nomention) |"
		' "$file"
  fi
)

if [ "$out" = "/dev/stdout" ]; then
  echo "$table"
else
  {
    echo "violations-table<<$delimiter"
    echo "$table"
    echo "$delimiter"
  } >> "$out"
fi
