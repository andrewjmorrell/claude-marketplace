#!/usr/bin/env bash
#
# install.sh — Install skills from the Claude Skills Marketplace into a target project.
#
# Usage:
#   ./scripts/install.sh <skill-ids> <target-project-path>
#   ./scripts/install.sh --category <category> <target-project-path>
#   ./scripts/install.sh --list
#   ./scripts/install.sh --list-categories
#
# Examples:
#   ./scripts/install.sh commit-work /path/to/project
#   ./scripts/install.sh commit-work,commit-push,pr-summary /path/to/project
#   ./scripts/install.sh --category workflow /path/to/project
#   ./scripts/install.sh code-check /path/to/project
#   ./scripts/install.sh --list
#
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MARKETPLACE_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
CATALOG="$MARKETPLACE_ROOT/catalog/catalog.json"

# Colors for output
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

# Check for jq dependency
if ! command -v jq &> /dev/null; then
    error "jq is required but not installed. Install it with: brew install jq"
    exit 1
fi

# Check catalog exists
if [[ ! -f "$CATALOG" ]]; then
    error "Catalog not found at $CATALOG"
    exit 1
fi

# --list: Print all available skills
list_skills() {
    echo -e "\n${BOLD}Available Skills${NC}\n"
    echo -e "${BOLD}%-20s %-12s %s${NC}" "ID" "CATEGORY" "DESCRIPTION"
    echo "-------------------------------------------------------------------"
    jq -r '.plugins[] | "\(.id)|\(.category)|\(.description)"' "$CATALOG" | while IFS='|' read -r id cat desc; do
        printf "%-20s %-12s %s\n" "$id" "$cat" "$desc"
    done
    echo ""
}

# --list-categories: Print categories
list_categories() {
    echo -e "\n${BOLD}Categories${NC}\n"
    jq -r '.categories[] | "  \(.id) — \(.description)"' "$CATALOG"
    echo ""
}

# Get plugin IDs for a category
get_category_plugins() {
    local category="$1"
    jq -r --arg cat "$category" '.plugins[] | select(.category == $cat) | .id' "$CATALOG"
}

# Install a single skill by ID
install_skill() {
    local skill_id="$1"
    local target="$2"
    local target_claude="$target/.claude"

    # Look up the plugin in the catalog
    local plugin
    plugin=$(jq -r --arg id "$skill_id" '.plugins[] | select(.id == $id)' "$CATALOG")

    if [[ -z "$plugin" || "$plugin" == "null" ]]; then
        error "Skill '$skill_id' not found in catalog"
        return 1
    fi

    local plugin_type
    plugin_type=$(echo "$plugin" | jq -r '.category')

    # Handle agent-only entries (no skill/command files to copy)
    if [[ "$plugin_type" == "agents-general" || "$plugin_type" == "agents-platform" ]]; then
        local agent_file
        agent_file=$(echo "$plugin" | jq -r '.agentFile // empty')
        if [[ -n "$agent_file" ]]; then
            mkdir -p "$target_claude/agents"
            cp "$MARKETPLACE_ROOT/$agent_file" "$target_claude/agents/"
            success "Installed agent: $skill_id"
        fi
        return 0
    fi

    # Copy skill definition
    local skill_path
    skill_path=$(echo "$plugin" | jq -r '.skill // .entrypoint.skill // empty')
    if [[ -n "$skill_path" ]]; then
        local skill_dir
        skill_dir=$(dirname "$skill_path")
        mkdir -p "$target_claude/$skill_dir"
        cp "$MARKETPLACE_ROOT/$skill_path" "$target_claude/$skill_path"
        success "Installed skill definition: $skill_path"
    fi

    # Copy command file
    local command_path
    command_path=$(echo "$plugin" | jq -r '.commandFile // .entrypoint.command // empty')
    if [[ -n "$command_path" ]]; then
        mkdir -p "$target_claude/commands"
        cp "$MARKETPLACE_ROOT/$command_path" "$target_claude/commands/"
        success "Installed command: $command_path"
    fi

    # Copy associated agents (for code-check)
    local agents
    agents=$(echo "$plugin" | jq -r '.agents // empty')
    if [[ -n "$agents" && "$agents" != "null" ]]; then
        mkdir -p "$target_claude/agents"

        # Handle agents as array of file paths (marketplace.json format)
        local agent_files
        agent_files=$(echo "$plugin" | jq -r 'if .agents | type == "array" then .agents[] else empty end' 2>/dev/null)

        if [[ -n "$agent_files" ]]; then
            while IFS= read -r agent_file; do
                if [[ -f "$MARKETPLACE_ROOT/$agent_file" ]]; then
                    cp "$MARKETPLACE_ROOT/$agent_file" "$target_claude/agents/"
                    success "Installed agent: $(basename "$agent_file")"
                fi
            done <<< "$agent_files"
        fi

        # Handle agents as object with general/platform arrays (catalog.json format)
        local general_agents platform_agents
        general_agents=$(echo "$plugin" | jq -r '.agents.general // empty | .[]?' 2>/dev/null)
        platform_agents=$(echo "$plugin" | jq -r '.agents.platform // empty | .[]?' 2>/dev/null)

        for agent_name in $general_agents $platform_agents; do
            local agent_src="$MARKETPLACE_ROOT/agents/${agent_name}.md"
            if [[ -f "$agent_src" ]]; then
                cp "$agent_src" "$target_claude/agents/"
                success "Installed agent: ${agent_name}.md"
            fi
        done
    fi

    # Install dependencies
    local deps
    deps=$(echo "$plugin" | jq -r '.dependencies // empty | .[]?' 2>/dev/null)
    for dep in $deps; do
        info "Installing dependency: $dep"
        install_skill "$dep" "$target"
    done

    success "Installed skill: ${BOLD}$skill_id${NC}"
}

# Parse arguments
if [[ $# -eq 0 ]]; then
    echo -e "${BOLD}Claude Skills Marketplace Installer${NC}"
    echo ""
    echo "Usage:"
    echo "  ./scripts/install.sh <skill-ids> <target-path>"
    echo "  ./scripts/install.sh --category <category> <target-path>"
    echo "  ./scripts/install.sh --list"
    echo "  ./scripts/install.sh --list-categories"
    echo ""
    echo "Run ./scripts/install.sh --list to see available skills."
    exit 0
fi

case "$1" in
    --list)
        list_skills
        exit 0
        ;;
    --list-categories)
        list_categories
        exit 0
        ;;
    --category)
        if [[ $# -lt 3 ]]; then
            error "Usage: ./scripts/install.sh --category <category> <target-path>"
            exit 1
        fi
        category="$2"
        target="$3"

        if [[ ! -d "$target" ]]; then
            error "Target directory does not exist: $target"
            exit 1
        fi

        info "Installing all skills in category: $category"
        plugin_ids=$(get_category_plugins "$category")

        if [[ -z "$plugin_ids" ]]; then
            error "No plugins found in category '$category'"
            list_categories
            exit 1
        fi

        while IFS= read -r plugin_id; do
            install_skill "$plugin_id" "$target"
        done <<< "$plugin_ids"

        echo ""
        success "All ${BOLD}$category${NC} skills installed to $target/.claude/"
        ;;
    *)
        if [[ $# -lt 2 ]]; then
            error "Usage: ./scripts/install.sh <skill-ids> <target-path>"
            exit 1
        fi

        skill_ids="$1"
        target="$2"

        if [[ ! -d "$target" ]]; then
            error "Target directory does not exist: $target"
            exit 1
        fi

        # Split comma-separated IDs
        IFS=',' read -ra ids <<< "$skill_ids"
        for id in "${ids[@]}"; do
            id=$(echo "$id" | xargs)  # trim whitespace
            install_skill "$id" "$target"
        done

        echo ""
        success "Installation complete. Skills installed to ${BOLD}$target/.claude/${NC}"
        ;;
esac
