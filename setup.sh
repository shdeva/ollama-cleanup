#!/usr/bin/env bash
# Install the Ollama cleanup utility for the current user.
set -e

install_dir="$HOME/.local/bin/ollama-cleanup"
profile_file="$HOME/.profile"
base_url="https://raw.githubusercontent.com/shdeva/ollama-cleanup/main"
source_dir=""
if [[ -n "${BASH_SOURCE[0]}" && -f "${BASH_SOURCE[0]}" ]]; then
    source_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fi

mkdir -p "$install_dir"
for file in ollama-cleanup.sh config setup.sh uninstall.sh; do
    if [[ -n "$source_dir" && -f "$source_dir/$file" ]]; then
        if [[ "$source_dir/$file" != "$install_dir/$file" ]]; then
            cp "$source_dir/$file" "$install_dir/$file"
        fi
    else
        curl -fsSL "$base_url/$file" -o "$install_dir/$file"
    fi
    chmod +x "$install_dir/$file"
done

printf -v quoted_script '%q' "$install_dir/ollama-cleanup.sh"
alias_definition="alias ollama-clean='bash $quoted_script'"
touch "$profile_file"
if grep -qE '^[[:space:]]*alias[[:space:]]+ollama-clean=' "$profile_file"; then
    echo "Alias ollama-clean already exists in $profile_file."
else
    printf '\n%s\n' "$alias_definition" >> "$profile_file"
    echo "Added ollama-clean to $profile_file."
fi

echo "Setup complete. If you ran setup directly, run 'source ~/.profile' in your shell, then run ollama-clean."
