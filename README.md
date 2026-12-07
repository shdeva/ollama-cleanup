# Ollama Cleanup README

![screenshot.png](https://raw.githubusercontent.com/shdeva/ollama-cleanup/refs/heads/main/screenshot.png)

Ollama Cleanup is a bash utility meant to make managing your models a bit easier when using CLI Ollama on Linux, since the built in method is rather tedious.

Run the following command in your terminal to automaticallly download and install the utility:

```bash
(set -o pipefail; curl -fsSL https://github.com/shdeva/ollama-cleanup/raw/main/setup.sh | bash) && source ~/.profile
```

The installer clones the utility's scripts into `~/.local/bin/ollama-cleanup` and adds an alias to the current user's shell. Ollama Cleanup can then be invoked from the terminal at will with command `ollama-clean`.

Upon completing the install script will prompt for some info so the utility can find your Ollama instance. You need to tell it whether Ollama is running on the bare `system` or in a docker `container`, then it'll ask you to enter the container name (**Remember:** case sensitive) if applicable. This can be reconfigured at any time from the settings menu.

The Settings menu also contains options to check and apply any updates from GitHub or completely uninstall Ollama Cleanup.

NOTE: The automatic alias creation only completes if your Linux install uses ~/.profiles. You'll have to manually make the alias if otherwise.
