#!/bin/bash
# Runs on every apply: prints what the steps above recorded
# shellcheck source=/dev/null
. "$CHEZMOI_WORKING_TREE/lib/install-status.sh"
summary
