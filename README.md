# Quick Setup: Ollama Cleanup Utility

Run the following single command in your terminal to clone the repository and set up the entire utility suite:

```bash
curl -fsSL https://github.com/shdeva/ollama-cleanup/raw/main/setup.sh | bash
```

This command will:
1.  Download the entire project structure.
2.  Run the `setup.sh` script found in the repository.
3.  Configure your environment by setting up the necessary aliases and executables in `~/.local/bin/ollama-cleanup`.

After running this, Ollama Cleanup can be invoked with terminal command `ollama-clean`. It is a self contained utility with options to uninstall or re-run the interactive setup script. Re-running the setup will re-clone the github files, applying any updates.
