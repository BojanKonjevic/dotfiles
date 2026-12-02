# Windows 11 VM

This macOS module declares the UTM cask and provides the `windows11` command.
The Windows disk, account, activation and later personal changes live in the VM.

## Install or reinstall

1. Get the official Windows 11 English (US) ARM64 ISO from
   [Microsoft](https://www.microsoft.com/en-us/software-download/windows11arm64).
   The expected SHA-256 for 26H2 is in `windows.sha256`. Check Microsoft's
   published hash before changing the baseline. Cache the verified ISO locally
   for future installs since the download link expires.
2. From the Mac's logged-in desktop, run
   `windows11 install /absolute/path/to/windows.iso`. Before rebuilding
   nix-darwin with the new module you can run the same installer directly:

   ```sh
   recipe="$HOME/dotfiles/modules/system/macos/windows11"
   bash "$recipe/windows11.sh" "$recipe" install /absolute/path/to/windows.iso
   ```

   If macOS prompts, allow the terminal or agent to control UTM. An Apple Events
   denial can also mean the command is running outside the logged-in GUI session.
   The optional last argument is a VM name. Use a fresh name for a reinstall.
   Once you have checked the replacement, retire the old VM if you want to.
3. Press a key at the Windows installer boot prompt. Choose Windows 11 Pro
   and install to the blank 180 GiB drive. On restarts let the Windows disk
   boot. During first-run setup, choose Serbia and the US keyboard, skip the
   second layout, and create the local account `bojan`. Leave the password
   blank and click **Next** to skip security questions. An agent can complete
   this account screen using these defaults. Keep the setup and UTM tools
   discs mounted through provisioning. If guest tools did not install during
   Setup, run their installer from the UTM disc and reboot.
4. Open **Windows PowerShell** as administrator under your own account. Run:

   ```powershell
   $cd = (Get-Volume -FileSystemLabel WIN11SETUP).DriveLetter
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "${cd}:\bootstrap.ps1"
   ```

5. Run Windows Update and restart. Start should pin only File Explorer,
   Settings, Terminal, Notepad, and Snipping Tool. The pins apply once and
   can be edited afterward. The All apps section is hidden. Keep the taskbar
   at the bottom. Under
   **Settings > Personalization > Taskbar > Taskbar behaviors**, enable
   **Automatically hide the taskbar**.
6. Verify the bottom edge reveals the taskbar, test clipboard, audio, and
   resizing, and confirm the desktop survives a shutdown and cold boot.
   Eject the setup media and take a powered-off checkpoint once happy with it.

`windows11 prepare` builds only the setup disc. If scripting cannot create the
VM, use the UTM Windows wizard with QEMU virtualization, 4 cores, 10 GiB of RAM,
a 180 GiB disk, TPM, shared networking, and regular graphics. Add the generated
setup disc as extra removable media. Setup must be able to see that disc to
apply the answer file. If it does not pick up the time zone, set it in Windows.

The guest-tools ISO is verified against the captured release digest. If the
upstream latest URL changes content, recover the cached ISO or verify and test
a newer guest-tools release and update the digest. Never change either media
hash just to get past a failed comparison.

The bootstrap pins and verifies Win11Debloat. Its explicit app list removes
consumer extras including Xbox apps, Teams, Phone Link and OneDrive, and
its switches reduce diagnostics, suggestions, AI background activity,
game recording, and update sharing. Windows 11 Pro can still send required
diagnostic data. The bootstrap adds no window manager or login apps.
Scoop installs the current 7-Zip, ripgrep and fd from its main bucket.

## Share files with macOS

Use the WindowsShare folder in your Mac home directory and open Z: in
Windows File Explorer. Both sides can read and write the same files through
the UTM Guest Tools. If the drive letter is missing, open
\\localhost@9843\DavWWWRoot directly in Explorer or run map-drive.bat
from C:\Program Files\SPICE webdavd to map the share.
Keep active Windows checkouts and builds on the guest disk.

An agent can write to WindowsShare on the Mac and use the UNC path from
Windows commands. For one-off transfers directly to or from the guest disk,
agents on the Mac can also use the guest agent:

    ctl=/Applications/UTM.app/Contents/MacOS/utmctl
    "$ctl" file push "Windows 11" 'C:\Users\bojan\incoming.txt' < incoming.txt
    "$ctl" file pull "Windows 11" 'C:\Users\bojan\outgoing.txt' > outgoing.txt

When creating the VM manually, set its sharing mode to SPICE WebDAV and
select the WindowsShare folder. The share lives on the Mac and survives
a VM reinstall.
