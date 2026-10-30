# fish ships an `oc` completion for the OpenShift CLI that runs
# `oc completion fish | source`. Our `oc` is the OpenCode Docker wrapper,
# so shadow it and delegate to OpenCode's own completions.
complete -c oc -w opencode
