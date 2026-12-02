on run argv
    set vmName to item 1 of argv
    set windowsISO to POSIX file (item 2 of argv)
    set toolsISO to POSIX file (item 3 of argv)
    set setupISO to POSIX file (item 4 of argv)
    set sharedFolder to POSIX file (item 5 of argv)
    tell application "UTM"
        if exists virtual machine named vmName then error "That VM already exists. Use a different name for a clean install."
        set mediaDrives to {{removable:true, interface:usb, source:windowsISO}, {removable:true, interface:usb, source:toolsISO}, {removable:true, interface:usb, source:setupISO}}
        set vm to make new virtual machine with properties {backend:qemu, configuration:{name:vmName, architecture:"aarch64", machine:"virt", hypervisor:true, uefi:true, tpm:true, rtc local time:true, cpu cores:4, memory:10240, directory share mode:WebDAV, displays:{{hardware:"virtio-ramfb", dynamic resolution:true}}, sound devices:{{hardware:"intel-hda"}}, drives:mediaDrives & {{interface:nvme, guest size:184320}}}}
        update registry vm with {sharedFolder}
        start vm
        return vmName
    end tell
end run
