# Quick Setup: Ollama Cleanup Utility

Run the following single command in your terminal to clone the repository and set up the entire utility suite:

```bash
curl -fsSL https://github.com/shdeva/ollama-cleanup/raw/main/setup.sh | bash
```

This command will:
1.  Download the entire project structure.
2.  Run the `setup.sh` script found in the repository.
3.  Configure your environment by setting up the necessary aliases and executables in `~/.local/bin/ollama-cleanup`.

After running this, remember to run `source ~/.profile` (or `source ~/.bashrc`) to activate the alias in your current terminal session.