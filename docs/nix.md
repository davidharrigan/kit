# Nix setup

Installing Nix, bootstrapping a Mac, and rolling back.

## Install Nix

Install Nix with the official community installer (uninstall with
`/nix/nix-installer uninstall`). If the Mac has an older Nix install, remove
it first.

```sh
curl -sSfL https://artifacts.nixos.org/nix-installer | sh -s -- install --enable-flakes
```

## Bootstrap: existing Mac (stow and Homebrew already set up)

1. Build. Nothing is applied yet; fix errors before continuing.

   ```sh
   just build
   ```

2. Remove the stow links; home-manager won't replace symlinks it didn't create.
   Run without `-delete` first to see the list.

   ```sh
   find ~ -maxdepth 4 \( -path ~/Library -o -path ~/src -o -path ~/.Trash \) -prune \
     -o -type l -lname '*src/kit/dots*' -print -delete
   # git-ignored, so not linked by Nix; keep it as a plain local file
   cp modules/claude/settings.local.json ~/.claude/
   ```

3. Apps installed by hand that are also in a cask list make `brew bundle`
   fail; adopt them first: `brew install --cask --adopt <cask>...`.

4. First apply:

   ```sh
   just apply
   ```

   - "Unexpected files in /etc": rename each listed file to
     `<file>.before-nix-darwin` and rerun.
   - "An existing /opt/homebrew/Library/Taps is in the way": move the old taps
     aside (`mv /opt/homebrew/Library/Taps /opt/homebrew/Library/Taps.before-nix`)
     and rerun. Only the taps pinned in the flake remain.
   - nix-homebrew takes over `/opt/homebrew`, keeping installed formulae and
     casks. home-manager renames regular files in its way to `<file>.before-hm`.

5. In a new shell, uninstall Homebrew formulae that now come from Nix
   (compare `brew leaves` with `homebrew.brews` in `modules/`), then `brew autoremove`.
   While both exist, the Homebrew copy wins on PATH.

## Bootstrap: fresh Mac

Name the Mac after its `hosts/<name>.nix` file (System Settings → General →
Sharing), then:

```sh
xcode-select --install
# install Nix (above)
git clone https://github.com/davidharrigan/kit.git ~/src/kit && cd ~/src/kit
nix shell nixpkgs#just          # just isn't installed yet
just build
just apply
# open a new terminal, so the installed tools are on PATH
cd ~/src/kit && just bootstrap -i
```

`just bootstrap` installs Oh My Zsh, then runs `just credentials`. Safe to re-run; it only asks for input it needs. With `-i`
it also offers to redo the gh sign-in.

Then follow [post-install.md](post-install.md).

## Rollback

```sh
just generations                              # list system generations
just rollback                                 # previous generation
sudo darwin-rebuild --switch-generation N     # a specific one
```

A rollback leaves two things as they are: the files in `dots/`, which are links
into this checkout (revert them with git), and Homebrew packages, which stay at
their upgraded versions. Generations older than 30 days are deleted weekly.

If `darwin-rebuild` itself is broken, activate an older generation directly:
`sudo /nix/var/nix/profiles/system-<N>-link/activate`.

Full removal: `sudo nix run github:nix-darwin/nix-darwin/nix-darwin-26.11#darwin-uninstaller` (restores the
`*.before-nix-darwin` files). To stop managing Homebrew, remove nix-homebrew
from `modules/darwin/homebrew.nix`; the Homebrew installation then needs a
reinstall.
