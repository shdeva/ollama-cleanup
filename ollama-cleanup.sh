#!/bin/bash
# Script to list and uninstall models from the Ollama container/system.

# --- Configuration Variables (These will be set by the script itself) ---
CONTAINER_NAME=""
OLLAMA_CMD="ollama"
CORE_SCRIPT_SOURCE_DIR="$( cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )" # Directory where this script resides

if ! source "$CORE_SCRIPT_SOURCE_DIR/config"; then
    echo "Error: Could not load configuration helper. Please rerun setup."
    exit 1
fi

# --- Utility Functions ---

# Function to run model listing (system or container specific)
list_models() {
    echo "Fetching installed models..."
    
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
        if ! docker exec "$CONTAINER_NAME" ollama list > /dev/null 2>&1; then
            echo "Error: Could not list models."
            echo "Please ensure the Ollama container '$CONTAINER_NAME' is running."
            return 1
        fi
        
        MODEL_NAMES=()
        # Use awk to reliably extract the first column (model name) and skip the header.
        mapfile -t MODEL_NAMES < <(docker exec "$CONTAINER_NAME" ollama list | awk 'NR>1 {print $1}')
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
                echo -e "\n[SUCCESS] Successfully uninstalled $model_name."
            else
                echo -e "\n[ERROR] Failed to uninstall $model_name. Check permissions or if the model exists."
            fi
        elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
            # Container Mode
            if docker exec "$CONTAINER_NAME" ollama rm "$model_name"; then
                echo -e "\n[SUCCESS] Successfully uninstalled $model_name."
            else
                echo -e "\n[ERROR] Failed to uninstall $model_name. Check permissions or if the model exists."
            fi
        fi
    else
        echo -e "\n[CANCELLED] Model uninstallation cancelled."
    fi
}

# --- Interactive Menu ---

# Main loop
main_loop() {
    while true; do
        if [[ -t 1 ]] && command -v clear >/dev/null 2>&1; then
            clear 2>/dev/null || true
        fi
        echo -e "\n================================================="
        echo "Ollama Cleanup"
        echo "================================================="
        
        # 1. Display Options
        echo "Select an action:"
        echo
        echo "  [L] List Models & Uninstall"
        echo "  [R] Update & Reconfigure Environment"
        echo "  [U] Uninstall Ollama Cleanup"
        echo "  [Q] Quit"
        echo
        read -r -p "Action? [L/R/U/Q]: " action

        case "$action" in
            [Ll])
                # Logic for listing/uninstalling
                if ! list_models; then
                    echo "Exiting due to critical setup failure."
                    break
                fi

                echo -e "\n================================================="
                echo "Available Models:"
                for i in "${!MODEL_NAMES[@]}"; do
                    model_name=${MODEL_NAMES[$i]}
                    echo "$((i+1)). $model_name"
                done
                echo "================================================="

                read -r -p "Enter the number of the model to uninstall, or 'q' to quit: " choice

                if [[ "$choice" =~ ^[0-9]+$ ]]; then
                    index=$((choice - 1))
                    if [[ $index -ge 0 && $index -lt ${#MODEL_NAMES[@]} ]]; then
                        SELECTED_MODEL=${MODEL_NAMES[$index]}
                        uninstall_model "$SELECTED_MODEL"
                    else
                        echo "Error: Invalid number selected. Please choose a number from the list (1-${#MODEL_NAMES[@]})."
                    fi
                elif [[ "$choice" =~ ^[Qq]$ ]]; then
                    echo "Returning to the main menu."
                else
                    echo "Invalid input. Exiting cleanup mode."
                fi
                ;;
            [Rr])
                if reconfigure; then
                    :
                else
                    status=$?
                    [[ $status -eq 2 ]] && continue
                fi
                ;;
            [Uu])
                if bash "$CORE_SCRIPT_SOURCE_DIR/uninstall.sh"; then
                    return 0
                else
                    echo "Uninstall cancelled or failed."
                fi
                ;;
            [Qq])
                echo "Exiting script."
                break
                ;;
            *)
                echo "Invalid action selected."
                ;;
        esac
        
        read -r -p "Press Enter to return to the main menu, or Ctrl+C to exit."
    done
}

# --- Initialization ---

if ! load_configuration; then
    echo "Error: Could not load saved configuration; fix or remove $SETTINGS_FILE." >&2
    exit 1
fi

# 2. Run the main loop
main_loop
