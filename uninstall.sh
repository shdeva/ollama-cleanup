#!/bin/bash
# Script to safely remove the ollama-clean utility components.

SCRIPT_DIR="$( cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )"
ALIAS_NAME="ollama-clean"
PROFILE_FILE="$HOME/.profile"

echo "--- Ollama Cleanup Utility Removal Tool ---"

# 1. Alias Removal
echo "1. Checking for alias definition in $PROFILE_FILE..."

# Check if the alias exists in the profile file
if grep -q "alias ${ALIAS_NAME}" "$PROFILE_FILE"; then
    # Use sed to remove the line containing the alias definition
    sed -i "/alias ${ALIAS_NAME}/d" "$PROFILE_FILE"
    echo "✅ Success: Removed the '$ALIAS_NAME' alias definition from $PROFILE_FILE."
else
    echo "ℹ️ Info: Alias '$ALIAS_NAME' was not found in $PROFILE_FILE. Skipping alias removal."
fi

# 2. File Removal (Core files)
echo -e "\n2. Removing associated utility files from the directory..."

# List files to remove (Be cautious, this removes all related files)
FILES_TO_REMOVE=(
    "ollama-cleanup.sh"
    "ollama-cleanup-setup.sh"
    "ollama-cleanup-uninstall.sh"
)

for file in "${FILES_TO_REMOVE[@]}"; do
    if [ -f "$file" ]; then
        rm -f "$file"
        echo "✅ Success: Removed file $file."
    else
        echo "ℹ️ Info: File $file not found, skipping removal."
    fi
done

# 3. Directory Cleanup (Optional but helpful)
echo -e "\n3. Cleanup of the parent directory structure..."
echo "⚠️ WARNING: Are you sure you want to remove the entire 'ollama-clean' directory? (This cannot be undone)"
read -r -p "Type 'YES' in uppercase to proceed with directory removal: " confirmation

if [[ "$confirmation" == "YES" ]]; then
    # Use 'rm -rf' for forceful, recursive deletion of the directory
    rm -rf "$SCRIPT_DIR"
    echo "✅ Success: Entire directory structure removed."
else
    echo "Operation cancelled. Directory structure remains for manual cleanup."
fi

echo "================================================="
echo "✨ Cleanup Complete! ✨"
echo "The alias and associated scripts have been removed/cleaned up."
echo "================================================="