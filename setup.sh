#!/bin/bash
# Script to set up the cleanup utility in the environment at $HOME/.local/bin/ollama-cleanup.

SCRIPT_DIR="$( cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )"
ALIAS_NAME="ollama-clean"
PROFILE_FILE="$HOME/.profile"
CORE_SCRIPT_NAME="ollama-cleanup.sh"
BIN_DIR="$HOME/.local/bin/ollama-cleanup" # Target directory for all executables

echo "--- Ollama Cleanup Setup Script ---"

# --- 1. Initialize and Clone Repository ---
echo -e "\n--- STEP 1/4: Initializing Directory and Cloning Repository ---"

# Create the target directory if it doesn't exist
echo "1a. Creating target directory: $BIN_DIR"
mkdir -p "$BIN_DIR"
if [ $? -ne 0 ]; then
    echo "❌ FATAL ERROR: Could not create directory $BIN_DIR. Check permissions and manually run 'mkdir -p $BIN_DIR'."
    exit 1
fi

# Clone the repository contents into the new directory
REPO_URL="https://github.com/shdeva/ollama-cleanup.git"
echo "1b. Cloning repository from $REPO_URL into $BIN_DIR..."
if ! git clone --depth 1 "$REPO_URL" "$BIN_DIR"; then
    echo "❌ FATAL ERROR: Failed to clone the repository. Check network connectivity or permissions."
    exit 1
fi

# --- 2. Dependency Check ---
# The core script must now exist *inside* the cloned directory structure.
CORE_SCRIPT_PATH="$BIN_DIR/$CORE_SCRIPT_NAME"

if [ ! -f "$CORE_SCRIPT_PATH" ]; then
    echo "❌ ERROR: The core script '$CORE_SCRIPT_PATH' was not found in the directory after cloning."
    echo "This indicates the cloning or the repository structure might have changed."
    exit 1
fi

# --- Interactivity Start ---
echo -e "\n--- STEP 2/4: Ollama Deployment Detection ---"
read -r -p "Is Ollama installed system-wide (directly available via 'ollama') or running inside a Docker container? (system | container): " DEPLOYMENT_TYPE

CONTAINER_NAME=""
IS_CONTAINER=false

case "$DEPLOYMENT_TYPE" in
    container)
        read -r -p "If in a container, what is the container name? (e.g., ollama): " CONTAINER_NAME
        if [[ -z "$CONTAINER_NAME" ]]; then
            echo "❌ ERROR: Container name cannot be empty. Exiting."
            exit 1
        fi
        IS_CONTAINER=true
        ;;
    system)
        echo "ℹ️ Detected system-wide deployment. No container name needed."
        ;;
    *)
        echo "❌ INVALID INPUT: Please enter 'system' or 'container'. Exiting."
        exit 1
        ;;
esac

# --- 3. Dynamic Logic Generation ---
echo -e "\n--- STEP 3/4: Generating Core Logic for ${CORE_SCRIPT_NAME} ---"

# The dynamic logic generation is complex and remains identical to the previous version, 
# replacing $CORE_SCRIPT_PATH with the absolute path within the newly cloned repo.

if $IS_CONTAINER; then
    # Logic for container deployment
    echo "#!/bin/bash
# Script to list and uninstall models from the Ollama container: $CONTAINER_NAME

CONTAINER_NAME=\"$CONTAINER_NAME\"
OLLAMA_CMD=\"ollama\"

# Function to display usage instructions
usage() {
    echo \"Usage: \$0\"
    echo \"This script lists models running in the '$CONTAINER_NAME' container and allows interactive uninstallation.\"
}

# Function to list models
list_models() {
    echo \"Fetching installed models from the '$CONTAINER_NAME' container...\"

    # Check if the container is up and the command exists
    if ! docker exec \"\$CONTAINER_NAME\" \$OLLAMA_CMD list > /dev/null 2>&1; then
        echo \"Error: Could not list models.\"
        echo \"Please ensure the Ollama container '$CONTAINER_NAME' is running and the 'ollama' command is available inside it.\"
        return 1
    fi

    MODEL_NAMES=()
    # Use awk to reliably extract the first column (model name) and skip the header.
    mapfile -t MODEL_NAMES < <(docker exec \"\$CONTAINER_NAME\" \$OLLAMA_CMD list | awk 'NR>1 {print \$1}')

    if [ ${#MODEL_NAMES[@]} -eq 0 ]; then
        echo \"No models found installed in the container.\"
        return 0
    fi
    return 0
}

# Function to uninstall a model
uninstall_model() {
    local model_name=\$1
    echo \"-------------------------------------------------\"
    echo \"Attempting to uninstall model: \$model_name\"
    read -r -p \"Are you absolutely sure you want to uninstall '\$model_name'? (y/N): \" confirmation

    if [[ \"\$confirmation\" =~ ^[Yy]$ ]]; then
        # Execute the removal command
        if docker exec \"\$CONTAINER_NAME\" \$OLLAMA_CMD rm \"\$model_name\"; then
            echo -e \"\\n[SUCCESS] Successfully uninstalled \$model_name.\"
        else
            echo -e \"\\n[ERROR] Failed to uninstall \$model_name. Check permissions or if the model exists.\"
        fi
    else
        echo -e \"\\n[CANCELLED] Model uninstallation cancelled.\"
    fi
}

# Main loop
main_loop() {
    while true; do
        # 1. List models
        if ! list_models; then
            echo \"Exiting script due to connection error.\"
            break
        fi

        # 2. Display numbered list
        echo -e \"\\n=================================================\"
        echo \"Available Models:\"
        # Count models based on the array size for reliable numbering
        for i in \"\${!MODEL_NAMES[@]}\"; do
            model_name=\${MODEL_NAMES[\$i]}
            echo \"\$((i+1)). \$model_name\"
        done
        echo \"=================================================\"

        # 3. Get user selection
        read -r -p \"Enter the number of the model to uninstall, or 'q' to quit: \" choice

        if [[ \"\$choice\" =~ ^[Qq]$ ]]; then
            echo \"Exiting script.\"
            break
        fi

        # Validate input
        if [[ \"\$choice\" =~ ^[0-9]+$ ]]; then
            index=\$((choice - 1))
            if [[ \$index -ge 0 && \$index -lt \${#MODEL_NAMES[@]} ]]; then
                SELECTED_MODEL=\${MODEL_NAMES[\$index]}
                uninstall_model \"\$SELECTED_MODEL\"
            else
                echo \"Error: Invalid number selected. Please choose a number from the list (1-\${#MODEL_NAMES[@]}).\"
            fi
        else
            echo \"Error: Invalid input. Please enter a number or 'q'.\"
        fi

        echo -e \"\\n-------------------------------------------------\\n\"
        read -r -p \"Press Enter to list models again, or press Ctrl+C to exit.\"
    done
}

# Execute the main loop
main_loop\" > \"$CORE_SCRIPT_PATH\"
else
    # Logic for system deployment
    echo "#!/bin/bash
# Script to list and uninstall models from the Ollama system installation.

CONTAINER_NAME=\"local\" # Placeholder name, not used in system mode
OLLAMA_CMD=\"ollama\"

# Function to display usage instructions
usage() {
    echo \"Usage: \$0\"
    echo \"This script lists models running locally and allows interactive uninstallation.\"
}

# Function to list models
list_models() {
    echo \"Fetching installed models from the local system...\"

    # Check if the container is up and the command exists
    if ! ollama list > /dev/null 2>&1; then
        echo \"Error: Could not list models.\"
        echo \"Please ensure Ollama is installed and executable in your path.\"
        return 1
    fi

    MODEL_NAMES=()
    # Use awk to reliably extract the first column (model name) and skip the header.
    mapfile -t MODEL_NAMES < <(ollama list | awk 'NR>1 {print $1}')

    if [ ${#MODEL_NAMES[@]} -eq 0 ]; then
        echo \"No models found installed locally.\"
        return 0
    fi
    return 0
}

# Function to uninstall a model
uninstall_model() {
    local model_name=\$1
    echo \"-------------------------------------------------\"
    echo \"Attempting to uninstall model: \$model_name\"
    read -r -p \"Are you absolutely sure you want to uninstall '\$model_name'? (y/N): \" confirmation

    if [[ \"\$confirmation\" =~ ^[Yy]$ ]]; then
        # Execute the removal command
        if ollama rm \"\$model_name\"; then
            echo -e \"\\n[SUCCESS] Successfully uninstalled \$model_name.\"
        else
            echo -e \"\\n[ERROR] Failed to uninstall \$model_name. Check permissions or if the model exists.\"
        fi
    else
        echo -e \"\\n[CANCELLED] Model uninstallation cancelled.\"
    fi
}

# Main loop
main_loop() {
    while true; do
        # 1. List models
        if ! list_models; then
            echo \"Exiting script due to connection error.\"
            break
        fi

        # 2. Display numbered list
        echo -e \"\\n=================================================\"
        echo \"Available Models:\"
        # Count models based on the array size for reliable numbering
        for i in \"\${!MODEL_NAMES[@]}\"; do
            model_name=\${MODEL_NAMES[\$i]}
            echo \"\$((i+1)). \$model_name\"
        done
        echo \"=================================================\"

        # 3. Get user selection
        read -r -p \"Enter the number of the model to uninstall, or 'q' to quit: \" choice

        if [[ \"\$choice\" =~ ^[Qq]$ ]]; then
            echo \"Exiting script.\"
            break
        fi

        # Validate input
        if [[ \"\$choice\" =~ ^[0-9]+$ ]]; then
            index=\$((choice - 1))
            if [[ \$index -ge 0 && \$index -lt \${#MODEL_NAMES[@]} ]]; then
                SELECTED_MODEL=\${MODEL_NAMES[\$index]}
                uninstall_model \"\$SELECTED_MODEL\"
            else
                echo \"Error: Invalid number selected. Please choose a number from the list (1-\${#MODEL_NAMES[@]}).\"
            fi
        else
            echo \"Error: Invalid input. Please enter a number or 'q'.\"
        fi

        echo -e \"\\n-------------------------------------------------\\n\"
        read -r -p \"Press Enter to list models again, or press Ctrl+C to exit.\"
    done
}

# Execute the main loop
main_loop\" > \"$CORE_SCRIPT_PATH\"
fi

# --- Post-Generation Steps ---

# 1. Set permissions on the core script
echo "1. Setting executable permissions on $CORE_SCRIPT_PATH..."
chmod +x "$CORE_SCRIPT_PATH"

# 2. Define alias and check if it already exists in the profile
ALIAS_DEFINITION="alias ${ALIAS_NAME}='bash ${CORE_SCRIPT_PATH}'"

# Check if the alias is already defined in the profile file to avoid duplicates
if grep -q "alias ${ALIAS_NAME}" "$PROFILE_FILE"; then
    echo "2. Alias '$ALIAS_NAME' already appears to be defined in $PROFILE_FILE. Skipping alias addition."
else
    echo "2. Defining alias: ${ALIAS_NAME} = $ALIAS_DEFINITION"

    # 3. Add the alias to ~/.profile
    echo "3. Appending alias definition to $PROFILE_FILE..."
    echo "$ALIAS_DEFINITION" >> "$PROFILE_FILE"
    if [ $? -eq 0 ]; then
        echo "Successfully appended alias definition."
    else
        echo "⚠️ WARNING: Could not write to $PROFILE_FILE. You might need to run this script manually as root or check permissions."
    fi
fi

# 4. Source the profile file
echo "4. Sourcing $PROFILE_FILE to activate the alias immediately..."
if source "$PROFILE_FILE"; then
    echo "✅ Success: Alias '$ALIAS_NAME' is now active in this terminal session."
else
    echo "⚠️ WARNING: Could not source $PROFILE_FILE. You must manually run 'source ~/.profile' or start a new terminal session for the alias to take effect."
fi

echo "================================================="
echo "🚀 Setup Complete!"
echo "To run the cleanup anytime, just type: ${ALIAS_NAME}"
echo "================================================="
echo "NOTE: For the alias to be permanent across new terminal sessions, the setup script already appended the definition to ~/.profile. You may need to restart your terminal or run 'source ~/.profile' manually after rebooting."