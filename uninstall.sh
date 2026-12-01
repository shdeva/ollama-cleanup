#!/usr/bin/env bash
# Remove the installation for the current user.
set -e

install_dir="$HOME/.local/bin/ollama-cleanup"
settings_dir="$HOME/.config/ollama-cleanup"
profile_file="$HOME/.profile"

echo "This will remove $install_dir and the saved Ollama Cleanup settings."
read -r -p "Type YES to uninstall: " confirmation
if [[ "$confirmation" != "YES" ]]; then
    echo "Uninstall cancelled."
    exit 2
fi

# Match only the alias created by setup, leaving other profile content intact.
printf -v quoted_script '%q' "$install_dir/ollama-cleanup.sh"
export OLLAMA_CLEAN_ALIAS="alias ollama-clean='bash $quoted_script'"
if [[ -f "$profile_file" ]] && grep -Fqx -- "$OLLAMA_CLEAN_ALIAS" "$profile_file"; then
    profile_temp=$(mktemp "${profile_file}.ollama-clean.XXXXXXXX")
    if ! awk '$0 != ENVIRON["OLLAMA_CLEAN_ALIAS"] { print }' "$profile_file" > "$profile_temp"; then
        rm -f -- "$profile_temp"
        echo "Error: Could not prepare profile cleanup." >&2
        exit 1
    fi
    if ! cat "$profile_temp" > "$profile_file"; then
        echo "Error: Could not update $profile_file; prepared content is in $profile_temp." >&2
        exit 1
    fi
    rm -f -- "$profile_temp"
fi

rm -f -- "$settings_dir/settings"
if [[ -d "$settings_dir" ]]; then
    rmdir -- "$settings_dir" 2>/dev/null || true
fi
rm -rf -- "$install_dir"

echo "Ollama Cleanup was removed. Run 'unalias ollama-clean' in any open shell to clear its alias."
