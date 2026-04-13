#!/usr/bin/env bash
#
# uninstall.sh — Remove installed skills from a target project.
#
# Usage:
#   ./scripts/uninstall.sh <skill-ids> <target-project-path>
#   ./scripts/uninstall.sh --all <target-project-path>
#
# Examples:
#   ./scripts/uninstall.sh commit-work /path/to/project
#   ./scripts/uninstall.sh commit-work,commit-push /path/to/project
#   ./scripts/uninstall.sh --all /path/to/project
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MARKETPLACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CATALOG="$MARKETPLACE_ROOT/catalog/catalog.json"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m'

info()    { echo -e "${BLUE}[info]${NC} $*"; }
success() { echo -e "${GREEN}[ok]${NC} $*"; }
warn()    { echo -e "${YELLOW}[warn]${NC} $*"; }
error()   { echo -e "${RED}[error]${NC} $*" >&2; }

if ! command -v jq &> /dev/null; then
    error "jq is required but not installed. Install it with: brew install jq"
    exit 1
fi

uninstall_skill() {
    local skill_id="$1"
    local target="$2"
    local target_claude="$target/.claude"

    local plugin
    plugin=$(jq -r --arg id "$skill_id" '.plugins[] | select(.id == $id)' "$CATALOG")

    if [[ -z "$plugin" || "$plugin" == "null" ]]; then
        warn "Skill '$skill_id' not found in catalog, skipping"
        return 0
    fi

    # Remove skill definition directory
    local skill_path
    skill_path=$(echo "$plugin" | jq -r '.skill // .entrypoint.skill // empty')
    if [[ -n "$skill_path" ]]; then
        local skill_dir
        skill_dir=$(dirname "$skill_path")
        if [[ -d "$target_claude/$skill_dir" ]]; then
            rm -rf "$target_claude/$skill_dir"
            success "Removed skill: $skill_dir"
        fi
    fi

    # Remove command file
    local command_path
    command_path=$(echo "$plugin" | jq -r '.commandFile // .entrypoint.command // empty')
    if [[ -n "$command_path" ]]; then
        local cmd_file="$target_claude/$command_path"
        if [[ -f "$cmd_file" ]]; then
            rm "$cmd_file"
            success "Removed command: $command_path"
        fi
    fi

    # Remove agent file (for standalone agents)
    local agent_file
    agent_file=$(echo "$plugin" | jq -r '.agentFile // empty')
    if [[ -n "$agent_file" ]]; then
        local agent_target="$target_claude/$agent_file"
        if [[ -f "$agent_target" ]]; then
            rm "$agent_target"
            success "Removed agent: $agent_file"
        fi
    fi

    info "Uninstalled: $skill_id"
}

if [[ $# -eq 0 ]]; then
    echo -e "${BOLD}Claude Skills Marketplace Uninstaller${NC}"
    echo ""
    echo "Usage:"
    echo "  ./scripts/uninstall.sh <skill-ids> <target-path>"
    echo "  ./scripts/uninstall.sh --all <target-path>"
    exit 0
fi

case "$1" in
    --all)
        if [[ $# -lt 2 ]]; then
            error "Usage: ./scripts/uninstall.sh --all <target-path>"
            exit 1
        fi
        target="$2"
        target_claude="$target/.claude"

        if [[ -d "$target_claude/skills" ]]; then
            rm -rf "$target_claude/skills"
            success "Removed all skills"
        fi
        if [[ -d "$target_claude/commands" ]]; then
            rm -rf "$target_claude/commands"
            success "Removed all commands"
        fi
        if [[ -d "$target_claude/agents" ]]; then
            rm -rf "$target_claude/agents"
            success "Removed all agents"
        fi

        echo ""
        success "All marketplace skills removed from $target_claude/"
        ;;
    *)
        if [[ $# -lt 2 ]]; then
            error "Usage: ./scripts/uninstall.sh <skill-ids> <target-path>"
            exit 1
        fi

        skill_ids="$1"
        target="$2"

        IFS=',' read -ra ids <<< "$skill_ids"
        for id in "${ids[@]}"; do
            id=$(echo "$id" | xargs)
            uninstall_skill "$id" "$target"
        done

        echo ""
        success "Uninstall complete."
        ;;
esac
