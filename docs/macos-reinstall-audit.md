# macOS reinstall audit

The first run measures what it takes to get from a clean macOS desktop to the current setup, ready for sign-in. Record each interruption and each missing setting before changing the bootstrap script or writing the setup prompt.

## Starting point

- Target macOS 27 Golden Gate for the audit guest. The physical Mac stays on Tahoe until the reinstall. Create an Apple Virtualization VM in UTM with shared networking, 6 vCPUs, 12 GiB RAM, and a 150 GiB virtual disk.
- Complete Setup Assistant with a local `bojan` account, matching the paths in the existing `macbook` config. Skip account sign-ins that can wait until after the install. Shut down the guest and keep a clean copy to clone for future runs.
- In the first clone, use the existing bootstrap script and record the dotfiles revision. Keep any changes needed to get past a failure inside that clone. Test secret handling with a guest-only identity and dummy values. Real account sign-ins are outside this first pass.
- After the setup completes, reboot once and repeat the daily workflow checks. The finish line is a usable desktop, working local tools, and the apps and sites ready for sign-in.

## Things to compare with the current Mac

- **Bootstrap.** Record Command Line Tools, each admin prompt, Nix and Homebrew installation, and the first nix-darwin build and switch. The existing `macbook` config uses `bootstrapMode = false`. The script also creates alternate host files without adding them to Git, so the flake can miss them. Those are two known places to check before treating a failure as a VM issue.
- **T3 Code and providers.** Check that T3 Code opens and the `t3` command works. Compare provider setup, projects, threads, and keybindings. After Home Manager runs and the CLI is installed, select Slate Torii with `t3 theme set slate-torii`. Run `t3 theme show` and check that the wallpaper appears in the app. Verify the agent instructions and skills links after restoring the Obsidian vault.
- **Zen and sign-in.** Check CSS, extensions, the default browser, and which workspaces, pinned tabs, and bookmarks need restoring. Test whether a fresh Zen window can queue three labeled Gmail logins and the other sites you use. Record which apps should open for sign-in separately.
- **Raycast.** Check `⌘Space`, quicklinks, aliases, extensions, and hotkeys. Nix sets the launcher shortcut and window mode. Try an encrypted Raycast export when one is available, and check whether import restores the extension toggles listed in [Raycast manual steps](../modules/system/macos/raycast/MANUAL.md).
- **Keyboard and desktop.** Exercise Karabiner, Ghostty and Zellij, Finder's Neovim association, Shottr, LinearMouse, MiddleClick, and the menu bar apps. Record the actual permission prompt and which app requested it. Check that the expected login items start after reboot. Record physical-device checks such as Touch ID and mouse or keyboard hardware separately.
- **Local data and automation.** Check the Obsidian vault, notes file, project checkouts, and the existing Windows VM if they matter for recovery. The host has two job-hunt LaunchAgents with templates in that project. Check how the project installs them and what state it needs back before enabling them on a real reinstall.
- **Mac App Store.** Record where Apple Account sign-in is needed for `mas` to install Keynote, Numbers, and Pages.

## Manual installs after setup

League of Legends, Riot Client, Teamfight Tactics, and Yaagl OS. Keep the Riot apps together.

## Run log

Record one line per action or gap, in order. Include the prompt or symptom, what you did, and what proved it worked. When a permission is involved, record the precise macOS setting and app name. Note any required restart or sign-in. Leave credentials out of the log.

Start the log with the guest macOS version, dotfiles revision, and the host name passed to the bootstrap script.
