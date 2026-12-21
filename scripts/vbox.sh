#!/bin/sh
# Keep VirtualBox and Vagrant in step - what make runs, on your machine.
#
#   vbox.sh repair        before every vagrant command; deletes no VM
#   vbox.sh repair --up   the same, then stop before a build if the name
#                         badass is taken by a VM from another folder
#   vbox.sh fclean        once Vagrant has deleted the VM it knows: delete
#                         whatever else would stop the next make up
#
# repair:
#   - unregisters the VMs VirtualBox lists as inaccessible because their
#     files are gone (a wiped /goinfre). Vagrant runs showvminfo on every VM,
#     and on those it fails: E_ACCESSDENIED, "The object functionality is
#     limited".
#   - links .vagrant to this folder's VM. This folder is on sgoinfre, the same
#     on every computer, but each computer has its own VirtualBox: after a
#     make up on another one, .vagrant names a VM this one does not have, and
#     Vagrant would build a new one - "A VirtualBox machine with the name
#     'badass' already exists".
#
# fclean deletes:
#   - every VM named badass, whichever folder made it. Vagrant names the VM
#     badass and gives up when the name is taken.
#   - this folder's VM, if Vagrant could not delete it: inaccessible, or left
#     half made by a make up that failed.
#   - a badass folder left in VirtualBox's machine folder by a VM it no longer
#     lists: the new VM's folder can not be renamed to it (VERR_ALREADY_EXISTS).

cd "$(dirname "$0")/.." || exit 1
idfile=.vagrant/machines/default/virtualbox/id

listed() {      # listed UUID: its line in "VBoxManage list vms", if any
    VBoxManage list vms | grep -F "{$1}"
}

repair() {
    command -v VBoxManage >/dev/null || return 0    # vagrant says what is missing

    # inaccessible VMs: UUID and settings file of each
    VBoxManage list vms --long 2>/dev/null | awk '
        /^Name:/                { dead = /<inaccessible!>/ }
        /^UUID:/                { uuid = $2 }
        /^Config file:/ && dead { sub(/^Config file: */, ""); print uuid, $0 }' |
    while read -r uuid cfg; do
        # its files are there: not for us to drop - unless a new VM made
        # since, in the same folder, owns them
        [ -e "$cfg" ] && { [ ! -r "$cfg" ] || grep -q "<Machine uuid=\"{$uuid}\"" "$cfg"; } && continue
        echo "==> unregistering VirtualBox VM {$uuid}: its files are gone ($cfg)"
        VBoxManage unregistervm "$uuid"
    done

    id=$(cat "$idfile" 2>/dev/null)
    if [ -z "$id" ] || ! listed "$id" >/dev/null; then
        # this folder's VM: the one sharing this folder as /badass
        here=$(pwd -P)
        for vm in $(VBoxManage list vms | sed -n 's/^".*" {\(.*\)}$/\1/p'); do
            dir=$(VBoxManage showvminfo "$vm" --machinereadable 2>/dev/null | awk -F'"' '
                /^SharedFolderNameMachineMapping/ { split($1, k, /Mapping|=/); name[k[2]] = $2 }
                /^SharedFolderPathMachineMapping/ { split($1, k, /Mapping|=/); path[k[2]] = $2 }
                END { for (i in name) if (name[i] == "badass") print path[i] }')
            if [ -n "$dir" ] && [ "$(readlink -f "$dir")" = "$here" ]; then
                echo "==> .vagrant now points to this folder's VM {$vm}"
                mkdir -p "$(dirname "$idfile")"
                printf %s "$vm" > "$idfile"
                id=$vm
                break
            fi
        done
    fi

    if [ "$1" = --up ] && { [ -z "$id" ] || ! listed "$id" >/dev/null; } &&
            VBoxManage list vms | grep -q '^"badass" '; then
        echo "A VirtualBox VM named badass, made from another folder, is in the way."
        echo "make fclean deletes it; make re deletes it and builds a new VM."
        return 1
    fi
}

fclean() {
    command -v VBoxManage >/dev/null || { echo "VBoxManage not found"; return 1; }

    # this folder's VM (Vagrant keeps its UUID in .vagrant), then the badass ones
    vms="$(cat "$idfile" 2>/dev/null)
$(VBoxManage list vms | sed -n 's/^"badass" {\(.*\)}$/\1/p')"
    for vm in $vms; do
        line=$(listed "$vm") || continue    # gone already, or met twice
        echo "==> deleting VirtualBox VM $line"
        case $line in
        '"<inaccessible>"'*)
            # its files are gone: only the registration is left
            VBoxManage unregistervm "$vm" || return 1
            continue ;;
        esac
        VBoxManage controlvm "$vm" poweroff >/dev/null 2>&1   # it is deleted anyway
        # a VM just switched off stays locked for a moment
        i=0
        until err=$(VBoxManage unregistervm "$vm" --delete 2>&1); do
            i=$((i + 1))
            [ $i = 10 ] && { echo "$err"; return 1; }
            sleep 1
        done
    done

    folder=$(VBoxManage list systemproperties | sed -n 's/^Default machine folder: *//p')
    case $folder in /?*) ;; *) return 0 ;; esac     # never rm -rf /badass
    if [ -d "$folder/badass" ] && ! VBoxManage list vms --long 2>/dev/null |
            sed -n 's/^Config file: *//p' | grep -qF "$folder/badass/"; then
        echo "==> deleting $folder/badass, left by a VM VirtualBox no longer lists"
        rm -rf -- "$folder/badass"
    fi
}

case $1 in
    repair) repair "$2" ;;
    fclean) fclean ;;
    *)      echo "usage: $0 repair [--up] | fclean"; exit 2 ;;
esac
