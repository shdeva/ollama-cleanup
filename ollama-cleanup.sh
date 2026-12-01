#!/bin/bash
# Script to list and uninstall models from the Ollama container/system.

# --- Configuration Variables (These will be set by the script itself) ---
CONTAINER_NAME=""
OLLAMA_CMD=""
CORE_SCRIPT_SOURCE_DIR="$( cd "$(dirname "${BASH_SOURCE[0]}")" && pwd )" # Directory where this script resides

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

# Reconfigures the environment variables ($CONTAINER_NAME, $OLLAMA_CMD)
reconfigure() {
    echo -e "\n--- Reconfigure Ollama Environment ---"
    echo "Do you want to detect the deployment environment again?"
    read -r -p "Type 'r' to re-run detection and 's' to skip: " reconfig_choice

    if [[ "$reconfig_choice" =~ ^[Rr]$ ]]; then
        echo -e "\n--- Ollama Deployment Detection ---"
        echo "Is Ollama running system-wide (directly available via 'ollama') or inside a Docker container? (system | container): "
        read -r -p "Type 'system' or 'container': " DEPLOYMENT_TYPE
        
        CONTAINER_NAME=""
        IS_CONTAINER=false

        case "$DEPLOYMENT_TYPE" in
            container)
                echo "What is the container name? (e.g., ollama): "
                read -r CONTAINER_NAME
                if [[ -z "$CONTAINER_NAME" ]]; then
                    echo "❌ ERROR: Container name cannot be empty. Aborting reconfiguration."
                    return 1
                fi
                IS_CONTAINER=true
                echo "Configuration set for Container: $CONTAINER_NAME"
                OLLAMA_CMD="docker exec \"$CONTAINER_NAME\" ollama"
                ;;
            system)
                echo "Configuration set for System: (Default system ollama)"
                OLLAMA_CMD="ollama"
                ;;
            *)
                echo "❌ INVALID INPUT: Please enter 'system' or 'container'. Aborting reconfiguration."
                return 1
                ;;
        esac
    else
        echo "Skipping reconfiguration."
    fi
}

# Main loop
main_loop() {
    while true; do
        echo -e "\n================================================="
        echo "Ollama Model Manager"
        echo "================================================="
        
        # 1. Display Options
        echo "Select an action:"
        echo "  [L] List Models & Uninstall"
        echo "  [R] Reconfigure Environment (If details changed)"
        echo "  [Q] Quit"
        read -r -p "Action? [L/R/Q]: " action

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
                else
                    echo "Invalid input. Exiting cleanup mode."
                    break
                fi
                ;;
            [Rr])
                reconfigure
                ;;
            [Qq])
                echo "Exiting script."
                break
            *)
                echo "Invalid action selected."
                ;;
        esac
        
        read -r -p "Press Enter to return to the main menu, or Ctrl+C to exit."
    done
}

# --- Initialization ---

# 1. Initial Check & Configuration (Called only when the script starts fresh)
if [ -z "$CONTAINER_NAME" ]; then
    echo "--- Initializing Configuration ---"
    if [[ "$OLLAMA_CMD" == "ollama" ]]; then
        # System Mode detected (or default)
        CONTAINER_NAME=""
        OLLAMA_CMD="ollama"
        echo "INFO: Defaulting to System Mode (ollama command)."
    else
        # This path should ideally not be reached if the setup script worked correctly
        echo "FATAL: Could not determine initial deployment mode. Please run the setup script first."
        exit 1
    fi
fi


# 2. Run the main loop
main_loop
