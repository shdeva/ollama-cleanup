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
    local output model_name model_size
    echo 
    echo "Fetching installed models..."
    
    if [[ "$OLLAMA_CMD" == "ollama" ]]; then
        # System Mode Logic
        if ! output=$(ollama list); then
            echo "Error: Could not list models."
            echo "Please ensure Ollama is installed and executable in your PATH."
            return 1
        fi
        
    elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
        # Container Mode Logic
        if ! output=$(docker exec "$CONTAINER_NAME" ollama list); then
            echo "Error: Could not list models."
            echo "Please ensure the Ollama container '$CONTAINER_NAME' is running."
            return 1
        fi
        
    else
        echo "Error: Invalid Ollama configuration."
        return 1
    fi

    MODEL_NAMES=()
    MODEL_SIZES=()
    while IFS=$'\t' read -r model_name model_size; do
        [[ -n "$model_name" ]] || continue
        MODEL_NAMES+=("$model_name")
        MODEL_SIZES+=("$model_size")
    done < <(printf '%s\n' "$output" | awk 'NR > 1 && NF {
        size = $3
        if ($4 ~ /^[KMGTPE]?i?B$/) size = size $4
        if (size ~ /^[0-9]+([.][0-9]+)?[[:alpha:]]+$/) {
            unit = size
            sub(/^[0-9]+([.][0-9]+)?/, "", unit)
            size = sprintf("%.1f%s", size + 0, unit)
        } else {
            size = "?"
        }
        print $1 "\t" size
    }')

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

# Validate the entire selection before asking for confirmation or removing models.
uninstall_selected_models() {
    local selection="$1" number index existing duplicate model_name confirmation failed=0
    local max_number=${#MODEL_NAMES[@]}
    local -a numbers=() selected_indices=()

    if [[ ! "$selection" =~ ^[[:space:]]*[0-9]+([[:space:]]*,[[:space:]]*[0-9]+)*[[:space:]]*$ ]]; then
        echo "Invalid selection. Enter numbers separated by commas."
        return 1
    fi
    selection=${selection//[[:space:]]/}
    IFS=',' read -r -a numbers <<< "$selection"
    for number in "${numbers[@]}"; do
        while [[ ${#number} -gt 1 && "$number" == 0* ]]; do number=${number:1}; done
        if [[ ${#number} -gt ${#max_number} ]]; then
            echo "Invalid model number: $number. No models were removed."
            return 1
        fi
        index=$((10#$number - 1))
        if (( index < 0 || index >= ${#MODEL_NAMES[@]} )); then
            echo "Invalid model number: $number. No models were removed."
            return 1
        fi
        duplicate=false
        for existing in "${selected_indices[@]}"; do
            [[ "$existing" == "$index" ]] && duplicate=true
        done
        [[ "$duplicate" == true ]] || selected_indices+=("$index")
    done

    if (( ${#selected_indices[@]} == 1 )); then
        uninstall_model "${MODEL_NAMES[${selected_indices[0]}]}"
        return
    fi

    echo "Selected models:"
    for index in "${selected_indices[@]}"; do
        printf '  [%s] %s\n' "${MODEL_SIZES[$index]}" "${MODEL_NAMES[$index]}"
    done
    read -r -p "Uninstall these models? (y/N): " confirmation || return 1
    if [[ ! "$confirmation" =~ ^[Yy]$ ]]; then
        echo "Uninstall cancelled."
        return 0
    fi
    for index in "${selected_indices[@]}"; do
        model_name=${MODEL_NAMES[$index]}
        if [[ "$OLLAMA_CMD" == "ollama" ]]; then
            if ! ollama rm "$model_name"; then
                echo "Error: Failed to uninstall $model_name." >&2
                failed=1
            fi
        elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
            if ! docker exec "$CONTAINER_NAME" ollama rm "$model_name"; then
                echo "Error: Failed to uninstall $model_name." >&2
                failed=1
            fi
        else
            echo "Error: Invalid Ollama configuration." >&2
            return 1
        fi
    done
    if (( failed )); then
        echo "Some selected models could not be uninstalled."
        return 1
    fi
    echo "Selected models were uninstalled."
}

# Require explicit confirmation before removing the models shown in the list.
uninstall_all_models() {
    local model_name confirmation total_size failed=0

    if (( ${#MODEL_NAMES[@]} == 0 )); then
        return 0
    fi

    echo
    total_size=$(printf '%s\n' "${MODEL_SIZES[@]}" | awk '
        {
            value = $0
            unit = value
            sub(/^[0-9]+([.][0-9]+)?/, "", unit)
            number = value
            sub(/[^0-9.].*$/, "", number)
            if (number !~ /^[0-9]+([.][0-9]+)?$/) { unknown = 1; next }
            if (unit == "B") factor = 1
            else if (unit == "KB") factor = 1000
            else if (unit == "MB") factor = 1000000
            else if (unit == "GB") factor = 1000000000
            else if (unit == "TB") factor = 1000000000000
            else if (unit == "KiB") factor = 1024
            else if (unit == "MiB") factor = 1048576
            else if (unit == "GiB") factor = 1073741824
            else if (unit == "TiB") factor = 1099511627776
            else { unknown = 1; next }
            total += number * factor
        }
        END {
            if (unknown) print "unknown"
            else if (total >= 1000000000000) printf "%.1f TB", total / 1000000000000
            else if (total >= 1000000000) printf "%.1f GB", total / 1000000000
            else if (total >= 1000000) printf "%.1f MB", total / 1000000
            else if (total >= 1000) printf "%.1f KB", total / 1000
            else printf "%.1f B", total
        }')
    echo "Total listed model size: $total_size (actual space freed may vary)."
    if [[ "$OLLAMA_CMD" == "ollama" ]]; then
        echo "Target: system Ollama"
    else
        echo "Target: Docker container $CONTAINER_NAME"
    fi
    read -r -p "Type YES to uninstall all listed models, or press Enter to cancel: " confirmation || return 1
    if [[ "$confirmation" != "YES" ]]; then
        return 2
    fi

    for model_name in "${MODEL_NAMES[@]}"; do
        if [[ "$OLLAMA_CMD" == "ollama" ]]; then
            if ! ollama rm "$model_name"; then
                echo "Error: Failed to uninstall $model_name." >&2
                failed=1
            fi
        elif [[ "$OLLAMA_CMD" == "docker exec \"$CONTAINER_NAME\" ollama" ]]; then
            if ! docker exec "$CONTAINER_NAME" ollama rm "$model_name"; then
                echo "Error: Failed to uninstall $model_name." >&2
                failed=1
            fi
        else
            echo "Error: Invalid Ollama configuration." >&2
            return 1
        fi
    done
    if (( failed )); then
        echo "Some models could not be uninstalled."
        return 1
    fi
    echo "All listed models were uninstalled."
}

# --- Interactive Menu ---

settings_menu() {
    local action show_menu=true
    while true; do
        if [[ "$show_menu" == true ]]; then
            echo -e "\n--- Settings ---"
            echo "  [C] Check for Updates"
            echo "  [R] Reconfigure"
            echo "  [U] Uninstall Ollama Cleanup"
            echo "  [B] Back to Main Menu"
        fi
        read -r -p "Action? [C/R/U/B]: " action || exit 0

        show_menu=true
        case "$action" in
            [Cc])
                update_files
                show_menu=false
                ;;
            [Rr]) configure_environment ;;
            [Uu])
                if bash "$CORE_SCRIPT_SOURCE_DIR/uninstall.sh"; then
                    exit 0
                fi
                ;;
            [Bb]) return 0 ;;
            *) echo "Invalid action selected." ;;
        esac
    done
}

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
        echo "  [L] List Models"
        echo "  [S] Settings"
        echo "  [Q] Quit"
        echo
        read -r -p "Action? [L/S/Q]: " action || break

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
                    echo "$((i+1)). [${MODEL_SIZES[$i]}] $model_name"
                done
                echo "================================================="

                echo "Enter model number or 'q' to quit. You may also enter multiple numbers separated by commas or 'a' to uninstall all."
                read -r -p "Action?: " choice || break

                case "$choice" in
                    [Qq]) continue ;;
                    [Aa]) uninstall_all_models || { [[ $? -eq 2 ]] && continue; } ;;
                    *) uninstall_selected_models "$choice" ;;
                esac
                ;;
            [Ss])
                settings_menu
                continue
                ;;
            [Qq])
                if [[ -t 1 ]] && command -v clear >/dev/null 2>&1; then
                    clear 2>/dev/null || true
                fi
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
