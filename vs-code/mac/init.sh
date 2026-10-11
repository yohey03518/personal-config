VSCODE_USER="$HOME/Library/Application Support/Code/User"
REPO_MAC="$HOME/git/personal-config/vs-code/mac"

# unlike cursor/mac/init.sh, the repo copy here is already the source of truth
# (ported from cursor/mac), so stash whatever VS Code has instead of moving it in
for f in keybindings.json settings.json; do
    if [ -e "$VSCODE_USER/$f" ] && [ ! -L "$VSCODE_USER/$f" ]; then
        mv "$VSCODE_USER/$f" "$VSCODE_USER/$f.bak"
    fi
    rm -f "$VSCODE_USER/$f"
done

ln -s "$REPO_MAC/keybindings.json" "$VSCODE_USER/keybindings.json"
ln -s "$REPO_MAC/settings.json" "$VSCODE_USER/settings.json"
