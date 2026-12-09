> This is no longer the main place for my dotfiles. I moved them to codeberg https://codeberg.org/conducto/dotfiles

Here you find all my dotfiles.  I use [dotter](https://github.com/SuperCuber/dotter/tree/master) to handle the dotfiles.

## Setup

You need to install `dotter`.

```bash
cargo install dotter
```

Then clone the dotfiles

```bash
git clone https://github.com/conduct0/dotfiles $HOME/.dotfiles
cd $HOME/.dotfiles

# Check what would happen
dotter deploy --dry-run
# Apply and overwrite
dotter deploy --force
```

### Notes and requirements

- FiraCode Nerd Font Icons will look weird without those symbols.
- fzf
- nvim 0.12+
- tree-sitter
- ripgrep

