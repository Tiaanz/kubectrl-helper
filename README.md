# kube-history — fuzzy dropdown for your kubectl command history

Stop arrow-up-spamming. Hit one key, get a searchable dropdown of every past
`kubectl` command, pick one, and it lands on your prompt ready to run (and edit).

Self-contained shell script. Works in **zsh** and **bash**. No services, no
Claude Code, nothing to keep running. Copy one file to any machine.

## Install

```sh
# 1. Copy the script wherever you like
cp kube-history.sh ~/.kube-history.sh

# 2. Source it from your shell rc
echo 'source ~/.kube-history.sh' >> ~/.zshrc     # zsh
# echo 'source ~/.kube-history.sh' >> ~/.bashrc   # bash

# 3. Reload
source ~/.zshrc
```

**Recommended:** install [`fzf`](https://github.com/junegunn/fzf) for the real
fuzzy dropdown. Without it you still get a numbered fallback menu.

```sh
brew install fzf          # macOS
# sudo apt install fzf     # Debian/Ubuntu
```

## Use

| Action | What happens |
|--------|--------------|
| Press **Ctrl-G** | Dropdown of past kubectl commands. Type to filter, Enter to pick. It drops onto your prompt, editable. |
| `kh` | Same dropdown, command placed on next prompt. |
| `kh get pods` | Opens the dropdown pre-filtered with `get pods`. |

Inside the fzf dropdown: just type to fuzzy-search, ↑/↓ to move, Enter to select,
Esc to cancel.

## Save your own commands (favorites)

Don't want to depend on shell history? Keep a curated list of go-to commands in
`~/.kube-favorites`. They're **always shown in the dropdown, pinned on top with a
★**, regardless of what's in (or missing from) your history.

```sh
# Add the command you just ran:
kh-add

# Or add a specific one:
kh-add 'kubectl get pods -A -o wide'
```

Or edit the file directly — one command per line; blank lines and `#comments` are ignored:

```sh
# ~/.kube-favorites
kubectl get pods -A -o wide
kubectl logs -f deployment/api -n production
kubectl rollout restart deployment/worker -n staging
# scale things down for the night
kubectl scale deployment/worker --replicas=0 -n staging
```

Favorites and history are merged and de-duplicated, so a command saved as a
favorite won't also appear as a history entry. Change the file location with
`export KH_FAVORITES=~/my-k8s-cmds` before sourcing.

## Customize

Set these **before** the `source` line in your rc:

```sh
# Which commands to collect (regex). Default covers kubectl/k/helm/kubectx/kubens.
export KH_PATTERN='^[[:space:]]*(kubectl|k)[[:space:]]'

# Change the hotkey (default Ctrl-G).
export KH_KEY='^K'

# How many history lines to scan (default 5000).
export KH_LIMIT=10000

# Where your saved favorites live (default ~/.kube-favorites).
export KH_FAVORITES=~/my-k8s-cmds
```


