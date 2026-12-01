#!/bin/bash
# Script to list and uninstall models from the Ollama container/system.

# --- Configuration Variables (These will be set by the script itself) ---
CONTAINER_NAME=""
OLLAMA_CMD=""
CORE_SCRIPT_SOURCE_DIR="$( cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )" # Directory where this script resides

# --- Utility Functions ---

# Function to display usage instructions
usage() {
    echo "Usage: $0"
    echo "This script lists models running in the '$CONTAINER_NAME' container and allows interactive uninstallation."
}

# Function to list models
list_models() {
    echo "Fetching installed models from the '$CONTAINER_NAME' container..."

    # Check if the container is up and the command exists
    if [[ "$OLLAMA_CMD" == "ollama" ]]; then
        # System Mode Logic
        if ! ollama list > /dev/null 2>&1; then
            echo "Error: Could not list models."
            echo "Please ensure Ollama is installed and executable in your PATH."
            return 1
        fi
        
        # Capture model names using standard system 'ollama list' output
        MODEL_NAMES=()
        mapfile -t MODEL_NAMES < <(ollama list | awk 'NR>1 {print $1}')
    elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
        # Container Mode Logic
        if ! docker exec "$CONTAINER_NAME" $OLLAMA_CMD list > /dev/null 2>&1; then
            echo "Error: Could not list models."
            echo "Please ensure the Ollama container '$CONTAINER_NAME' is running."
            return 1
        fi
        
        MODEL_NAMES=()
        # Use awk to reliably extract the first column (model name) and skip the header.
        mapfile -t MODEL_NAMES < <(docker exec "$CONTAINER_NAME" $OLLAMA_CMD list | awk 'NR>1 {print $1}')
    fi

    if [ ${#MODEL_NAMES[@]} -eq 0 ]; then
        echo "No models found."
        return 0
    fi
    return 0
}

# Function to uninstall a model (system or container specific)
uninstall_model() {
    local model_name=$1
    echo "-------------------------------------------------"
    echo "Attempting to uninstall model: $model_name"
    read -r -p "Are you absolutely sure you want to uninstall '$model_name'? (y/N): " confirmation

    if [[ "$confirmation" =~ ^[Yy]$ ]]; then
        if [[ "$OLLAMA_CMD" == "ollama" ]]; then
            # System Mode
            if ollama rm "$model_name"; then
                echo "\n[SUCCESS] Successfully uninstalled $model_name."
            else
                echo "\n[ERROR] Failed to uninstall $model_name. Check permissions or if the model exists."
            fi
        elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
            # Container Mode
            if docker exec "$CONTAINER_NAME" ollama rm "$model_name"; then
                echo "\n[SUCCESS] Successfully uninstalled $model_name."
            else
                echo "\n[ERROR] Failed to uninstall $model_name. Check permissions or if the model exists."
            fi
        fi
    else
        echo "\n[CANCELLED] Model uninstallation cancelled."
    fi
}

# Main loop
main_loop() {
    while true; do
        # 1. List models
        if ! list_models; then
            echo "Exiting script due to connection error."
            break
        fi

        # 2. Display numbered list
        echo -e "\n================================================="
        echo "Available Models:"
        # Count models based on the array size for reliable numbering
        for i in "${!MODEL_NAMES[@]}"; do
            model_name=${MODEL_NAMES[$i]}
            echo "$((i+1)). $model_name"
        done
        echo "================================================="

        # 3. Get user selection
        read -r -p "Enter the number of the model to uninstall, or 'q' to quit: " choice

        if [[ "$choice" =~ ^[Qq]$ ]]; then
            echo "Exiting script."
            break
        fi

        # Validate input
        if [[ "$choice" =~ ^[0-9]+$ ]]; then
            index=$((choice - 1))
            if [[ $index -ge 0 && $index -lt ${#MODEL_NAMES[@]} ]]; then
                SELECTED_MODEL=${MODEL_NAMES[$index]}
                uninstall_model "$SELECTED_MODEL"
            else
                echo "Error: Invalid number selected. Please choose a number from the list (1-${#MODEL_NAMES[@]})."
            fi
        else
            echo "Error: Invalid input. Please enter a number or 'q'."
        fi

        echo -e "\n-------------------------------------------------\n"
        read -r -p "Press Enter to list models again, or press Ctrl+C to exit."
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