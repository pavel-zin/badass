#!/bin/sh
# Open GNS3 in the VM's window - what "make up" runs, in the VM.
#
#   gns3-open.sh            set up the missing projects, then open GNS3 on P3
#   gns3-open.sh --rebuild  set up all four again first ("make rebuild" -
#                           after editing a node file or exporting a project)
#
# The projects are the exports, P1/P1.gns3project..., unpacked into
# ~/GNS3/ready, plus P2-multicast: P2 with the _g files. Each node runs the
# file it carries in /config when it starts; that file is copied fresh from
# P1/, P2/ or P3/ whenever a project is set up.

profile="--profile ready" dir=$HOME/GNS3/ready port=3081   # made by provision.sh
project=$dir/P3/P3.gns3
rebuild=
[ "$1" = --rebuild ] && rebuild=1

if ps -eo args= | grep -q '[g]ns3-gui/bin/python /usr/bin/gns3'; then
    if [ -n "$rebuild" ]; then
        echo "GNS3 is open in the VM's window: quit it (File > Quit), then run this again."
        exit 1
    fi
    echo "GNS3 is already open in the VM's window."
    exit 0
fi

# With no GNS3 open there should be no node containers. One that is left was
# made by a GNS3 killed with a project open (VM switched off, window closed),
# and would make that project fail to open: "409 Conflict ... already in use".
docker ps -aq --filter name=GNS3. | xargs -r docker rm -f >/dev/null

# ----------------------------------------------------------------- projects --
unpack() {      # unpack NAME PART [SUFFIX]: $dir/NAME from PART's export
    name=$1 part=$2 suffix=$3 tmp=$dir/.unpacking
    sudo rm -rf "$tmp" "$dir/$name"     # files written by a node are root's
    # not unzip: it chokes on the empty folders in GNS3's exports
    python3 -m zipfile -e "/badass/$part/$part.gns3project" "$tmp" || return 1

    # each node's file, fresh from the repository (_s becomes _g if asked)
    for f in "$tmp"/project-files/docker/*/config/*; do
        [ -f "$f" ] || continue
        old=${f##*/} new=${f##*/}
        case $old in *_s) [ -n "$suffix" ] && new=${old%_s}$suffix ;; esac
        cp "/badass/$part/$new" "${f%/*}/" || return 1
        [ "$new" = "$old" ] && continue
        rm "$f"
        sed -i "s|/config/$old\$|/config/$new|" "${f%/*}/.gns3_perms"
    done

    # its own name, and new ids for it and everything in it - nodes (their
    # files move along), links, drawings - as GNS3 does when it imports a
    # project. Two projects from one export, P2 and P2-multicast, can then be
    # open at once: with the same node ids, the second one fails to open
    # ("POST .../nio not found").
    python3 - "$tmp" "$name" "$suffix" <<'PY' || return 1
import json, os, sys, uuid
tmp, name, suffix = sys.argv[1:]
path, files = os.path.join(tmp, "project.gns3"), os.path.join(tmp, "project-files")
p = json.load(open(path))
p.update(name=name, project_id=str(uuid.uuid4()))
topology, new = p["topology"], {}
for n in topology["nodes"]:
    new[n["node_id"]] = str(uuid.uuid4())
    for module in os.listdir(files):
        old_dir = os.path.join(files, module, n["node_id"])
        if os.path.isdir(old_dir):
            os.rename(old_dir, os.path.join(files, module, new[n["node_id"]]))
    n["node_id"] = new[n["node_id"]]
    props = n["properties"]
    props.pop("container_id", None)
    if suffix and props.get("start_command"):
        props["start_command"] = props["start_command"].replace("_s;", suffix + ";")
for link in topology["links"]:
    link["link_id"] = str(uuid.uuid4())
    for end in link["nodes"]:
        end["node_id"] = new[end["node_id"]]
for drawing in topology["drawings"]:
    drawing["drawing_id"] = str(uuid.uuid4())
json.dump(p, open(path, "w"), indent=4)
PY
    mv "$tmp/project.gns3" "$tmp/$name.gns3"
    mv "$tmp" "$dir/$name"
    echo "  $name: unpacked from $part/$part.gns3project"
}

need() {        # need NAME PART [SUFFIX]: unpack it if missing, or on --rebuild
    [ -z "$rebuild" ] && [ -f "$dir/$1/$1.gns3" ] && return
    unpack "$@" || { echo "could not unpack $1"; exit 1; }
}

mkdir -p "$dir"
need P1 P1
need P2 P2
need P2-multicast P2 _g
need P3 P3

# --------------------------------------------------------------------- GNS3 --
# right after boot the desktop takes a few seconds to log in
i=0
until session=$(pgrep -u "$(id -u)" -x xfce4-session); do
    i=$((i + 1))
    [ $i -gt 120 ] && { echo "the VM's desktop did not come up"; exit 1; }
    sleep 1
done
# Both times GNS3 hung or died while starting, the desktop had logged in only
# seconds before. Give it 20 s to settle.
age=$(ps -o etimes= -p "$session" | tr -d ' ')
[ "$age" -lt 20 ] && sleep $((20 - age))

# start GNS3 inside the desktop session, detached from this terminal; its own
# output goes to a log, so if it ever fails to start we can see why
export DISPLAY=:0 XAUTHORITY="$HOME/.Xauthority" XDG_RUNTIME_DIR="/run/user/$(id -u)"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$XDG_RUNTIME_DIR/bus"
log=$HOME/.cache/gns3-open.log
mkdir -p "$(dirname "$log")"
: > "$log"

start_gns3() {  # start GNS3, wait until it is up: window alive, server answering
                # returns 1 if it died on the way, 2 if it hung
    echo "--- $(date +%T): gns3 $profile $project" >> "$log"
    setsid gns3 $profile "$project" </dev/null >>"$log" 2>&1 &
    for i in $(seq 60); do
        sleep 1
        alive=$(ps -eo args= | grep -c '[g]ns3-gui/bin/python /usr/bin/gns3')
        [ "$alive" = 0 ] && return 1
        ss -ltn | grep -q ":$port " && return 0
    done
    return 2
}

# Once, right after a boot, GNS3 died while starting and the cause was lost.
# So a start that dies gets one more try; a hang is never retried, so that
# two GNS3 windows can not end up open.
start_gns3; rc=$?
if [ $rc = 1 ]; then
    echo "GNS3 exited while starting - trying once more."
    start_gns3; rc=$?
fi
if [ $rc != 0 ]; then
    echo "GNS3 did not start. Its output ($log in the VM):"
    tail -8 "$log" | sed 's/^/    /'
    exit 1
fi

echo "GNS3 is open in the VM's window, on P3 (give OSPF and BGP a few seconds)."
echo "Other parts: File > Open project > P1, P2 or P2-multicast."
