# Quick Setup: Ollama Cleanup Utility

Run the following command to download and install the utility:

```bash
(set -o pipefail; curl -fsSL https://github.com/shdeva/ollama-cleanup/raw/main/setup.sh | bash) && source ~/.profile
```

The installer places the scripts and the interactive `config` helper in `~/.local/bin/ollama-cleanup` and adds an `ollama-clean` alias to `~/.profile`. The command above reloads the profile in your current shell after installation.

Run `ollama-clean` and select **R** to download the latest files and then choose system Ollama or enter a Docker container name. The updated utility takes effect on the next launch. The selection is saved in `~/.config/ollama-cleanup/settings` and restored on later runs. The default is system Ollama until a selection is saved. If the download fails, the installed files and saved selection are left unchanged.

Select **U** in the main menu to uninstall. After confirmation, this removes the installed utility, its saved settings, and the alias added to `~/.profile`. Run `unalias ollama-clean` in an open shell to clear the alias there.
