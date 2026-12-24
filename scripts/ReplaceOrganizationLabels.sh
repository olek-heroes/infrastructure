#!/usr/bin/env bash
# Sync labels across the olek-heroes repositories visible to the authenticated gh account.
# Labels omitted from LABELS are deleted, including their assignments to issues and PRs.
# Edit LABELS, then run: ./scripts/ReplaceOrganizationLabels.sh
set -euo pipefail
shopt -s nocasematch

HOST="github.com"
ORGANIZATION="olek-heroes"

# Flat triplets: name, six-digit hex color (optional #), description (may be empty).
LABELS=(
    # Dependencies.
    "deps" "000000" "General tag for updating dependencies."
    "deps/bun" "ddeedd" "Tag for updating Bun's dependencies."
    "deps/docker" "ddddee" "Tag for updating Dockerfile images."
    "deps/docker-compose" "ffddff" "Tag for updating Docker Compose images."
    "deps/actions" "ddffdd" "Tag for updating GitHub Actions workflows."

    # Issues.
    "bug" "ff5555" "Something isn't working, not optimized enough, etc."
    "enhancement" "5555ff" "New feature or request to the codebase or the application itself."
    "documentation" "55ff55" "Improvements or additions to documentation."
    "question" "ddcc55" "Further information is requested."
    "translation" "ff55ff" "Issue related to translations."
)

find_label() {
    local needle="$1" candidate
    shift
    for candidate in "$@"; do
        if [[ "$candidate" == "$needle" ]]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

if (( ${#LABELS[@]} % 3 != 0 )); then
    printf 'error: LABELS must contain name/color/description triplets\n' >&2
    exit 1
fi

desired_names=()
for ((i = 0; i < ${#LABELS[@]}; i += 3)); do
    name="${LABELS[i]}"
    color="${LABELS[i + 1]#\#}"
    if [[ -z "$name" || "$name" == *$'\n'* || ! "$color" =~ ^[[:xdigit:]]{6}$ ]]; then
        printf 'error: invalid name or color in LABELS at index %s\n' "$i" >&2
        exit 1
    fi
    if find_label "$name" ${desired_names[@]+"${desired_names[@]}"} >/dev/null; then
        printf 'error: duplicate label %s in LABELS\n' "$name" >&2
        exit 1
    fi
    LABELS[i + 1]="$color"
    desired_names+=("$name")
done

if ! command -v gh >/dev/null 2>&1; then
    printf 'error: gh CLI is required (https://cli.github.com/)\n' >&2
    exit 1
fi
if ! gh auth status --hostname "$HOST"; then
    printf 'error: authenticate with gh auth login --hostname %s\n' "$HOST" >&2
    exit 1
fi

sync_repository() {
    local repository="$1" repo_flag="$HOST/$1"
    local existing_labels existing_name name color description i
    local existing_names=() rename_args=()

    if ! existing_labels=$(gh api --hostname "$HOST" --paginate \
        "repos/$repository/labels?per_page=100" --jq '.[].name'); then
        printf 'error: could not list labels for %s\n' "$repository" >&2
        return 1
    fi
    if [[ -n "$existing_labels" ]]; then
        while IFS= read -r name; do
            existing_names+=("$name")
        done <<< "$existing_labels"
    fi

    for ((i = 0; i < ${#LABELS[@]}; i += 3)); do
        name="${LABELS[i]}"
        color="${LABELS[i + 1]}"
        description="${LABELS[i + 2]}"

        if existing_name=$(find_label "$name" ${existing_names[@]+"${existing_names[@]}"}); then
            printf '  ~ %s (#%s)\n' "$name" "$color"
            rename_args=()
            if [ "$existing_name" != "$name" ]; then
                rename_args=(--name "$name")
            fi
            gh label edit --repo "$repo_flag" --color "$color" --description "$description" \
                ${rename_args[@]+"${rename_args[@]}"} -- "$existing_name" || return 1
        else
            printf '  + %s (#%s)\n' "$name" "$color"
            gh label create --repo "$repo_flag" --color "$color" --description "$description" \
                -- "$name" || return 1
        fi
    done

    for name in ${existing_names[@]+"${existing_names[@]}"}; do
        if find_label "$name" ${desired_names[@]+"${desired_names[@]}"} >/dev/null; then
            continue
        fi
        printf '  - %s\n' "$name"
        gh label delete --repo "$repo_flag" --yes -- "$name" || return 1
    done
}

# Capture the exit status before consuming output, including failures on later pages.
if ! repositories=$(gh api --hostname "$HOST" --paginate \
    "orgs/$ORGANIZATION/repos?type=all&per_page=100" --jq '.[] | [.full_name, .archived] | @tsv'); then
    printf 'error: could not list repositories for %s\n' "$ORGANIZATION" >&2
    exit 1
fi
if [[ -z "$repositories" ]]; then
    printf 'No repositories found in %s.\n' "$ORGANIZATION"
    exit 0
fi

failed_repositories=()
while IFS=$'\t' read -r repository archived; do
    if [[ "$archived" == true ]]; then
        printf 'error: %s is archived and its labels are read-only\n' "$repository" >&2
        failed_repositories+=("$repository")
        continue
    fi

    printf 'Syncing labels in %s...\n' "$repository"
    if ! sync_repository "$repository"; then
        failed_repositories+=("$repository")
    fi
done <<< "$repositories"

if (( ${#failed_repositories[@]} > 0 )); then
    printf 'Label sync failed for:\n' >&2
    printf '  %s\n' "${failed_repositories[@]}" >&2
    exit 1
fi
printf 'Label sync complete for %s.\n' "$ORGANIZATION"
