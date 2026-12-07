# Ollama Cleanup README

![screenshot.png](https://raw.githubusercontent.com/shdeva/ollama-cleanup/refs/heads/main/screenshot.png)

Ollama Cleanup is a bash utility meant make managing your models a bit easier when using CLI Ollama on Linux, since the built in method is rather tedious.

Run the following command to download and install the utility:

```bash
(set -o pipefail; curl -fsSL https://github.com/shdeva/ollama-cleanup/raw/main/setup.sh | bash) && source ~/.profile
```

The installer clones the utility's scripts into `~/.local/bin/ollama-cleanup` and adds an alias to the current user's shell. Ollama Cleanup can then be invoked from the terminal at will with command `ollama-clean`.

Upon completing the install script will prompt for an initial setup so the utility can find your Ollama instance. It'll first ask whether Ollama is running on the bare `system` or in a docker `container`. It'll then ask you to enter the container name (**Remember:** case sensitive) if applicable.

Open `[S] Settings` from the main menu. Choose `[C] Check for Updates` to download and install the latest version from GitHub, `[R] Reconfigure` to change your Ollama deployment settings, or `[U] Uninstall Ollama Cleanup` to remove the utility. Choose `[B] Back to Main Menu` to return.

NOTE: The automatic alias creation only completes if your system uses ~/.profiles. You'll have to manually make the edits if otherwise.
