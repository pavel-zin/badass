#!/bin/bash
# ===========================================================================
#  BADASS VM:
#
#   1. kernel modules     VXLAN and bridges, used inside the containers
#   2. docker             GNS3 builds its nodes out of docker containers
#   3. desktop            XFCE with autologin - GNS3 is a GUI
#   4. GNS3 + wireshark   wireshark opens when you capture a link
#   5. the two images     built from P1/host and P1/router
#   6. GNS3 settings      GNS3 profile "ready", with the two images registered
#                         as templates
#   7. session            window resize; GNS3 in the Applications menu
#   8. boot cleanup       clean GNS3 leftovers
#
# The GNS3 projects themselves are unpacked from the exports by
# scripts/gns3-open.sh
# ===========================================================================
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
APT="apt-get -y -qq -o Dpkg::Options::=--force-confold"
HOME_DIR=/home/vagrant
GNS3_CFG=$HOME_DIR/.config/GNS3/2.2

echo 'Acquire::Retries "10";' > /etc/apt/apt.conf.d/80-badass-retries
echo 'kernel.printk = 3 4 1 3' > /etc/sysctl.d/90-badass-console.conf
sysctl -q -p /etc/sysctl.d/90-badass-console.conf
show() {    # show LINE...: on the VM's screen
    { printf '\033[H\033[2J\n  BADASS\n\n'; printf '  %s\n' "$@"; } 2>/dev/null >/dev/tty1 || true
}
step() {    # step "N. what": make's output and VM's screen
    echo "==> $1"
    show "Building the VM, step ${1%%.*} of 8:" "${1#*. }" "" \
         "The desktop opens by itself when it is done."
}
trap '[ $? = 0 ] || show "The build failed: the terminal you started it from says why."' EXIT
show "Starting the build..."

# the tools' output goes to a log in the VM: the terminal shows only the
# steps, and the end of the log if one fails
LOG=/var/log/badass-build.log
: > "$LOG"
quiet() {   # quiet CMD...: CMD, its output in $LOG
    "$@" >>"$LOG" 2>&1 || { echo "==> failed - the end of $LOG:"; tail -n 20 "$LOG"; return 1; }
}

quiet apt-get update -qq
quiet $APT install --no-install-recommends ca-certificates curl gnupg lsb-release \
    software-properties-common

step "1. kernel modules"
printf 'vxlan\nbridge\n' > /etc/modules-load.d/badass.conf
modprobe vxlan
modprobe bridge

step "2. docker"
if ! command -v docker >/dev/null; then
    install -m0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
        | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.gpg]" \
         "https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
        > /etc/apt/sources.list.d/docker.list
    quiet apt-get update -qq
    quiet $APT install docker-ce docker-ce-cli containerd.io
fi
usermod -aG docker vagrant

step "3. desktop"
if ! dpkg -s xfce4-session >/dev/null 2>&1; then
    quiet $APT install --no-install-recommends xserver-xorg xinit dbus-x11 \
        xfce4 xfce4-session xfce4-panel xfce4-terminal xfdesktop4 thunar mousepad \
        lightdm lightdm-gtk-greeter
fi
mkdir -p /etc/lightdm/lightdm.conf.d
printf '[Seat:*]\nautologin-user=vagrant\nautologin-user-timeout=0\nuser-session=xfce\n' \
    > /etc/lightdm/lightdm.conf.d/50-autologin.conf
groupadd -f autologin
groupadd -f nopasswdlogin
usermod -aG autologin,nopasswdlogin vagrant
quiet systemctl set-default graphical.target

step "4. GNS3 and wireshark"
if ! command -v gns3 >/dev/null; then
    quiet add-apt-repository -y ppa:gns3/ppa
    quiet apt-get update -qq
    echo "ubridge ubridge/install-setuid boolean true" | debconf-set-selections
    echo "wireshark-common wireshark-common/install-setuid boolean true" | debconf-set-selections
    quiet $APT install gns3-server gns3-gui ubridge
    quiet $APT install --no-install-recommends wireshark
fi
usermod -aG ubridge,wireshark vagrant

step "5. the two docker images (P1)"
quiet docker build -t badass/host   /badass/P1/host
quiet docker build -t badass/router /badass/P1/router

step "6. GNS3 settings and templates"
# GNS3 profile "ready": its own settings, templates, server port (3081) and
# projects folder (~/GNS3/ready, filled by scripts/gns3-open.sh).
# Changes console to xfce4-terminal.
PROFILE=$GNS3_CFG/profiles/ready PROJECTS=$HOME_DIR/GNS3/ready PORT=3081
mkdir -p "$PROFILE" "$PROJECTS" "$HOME_DIR/GNS3/images"
[ -f "$PROFILE/gns3_gui.conf" ] || cat > "$PROFILE/gns3_gui.conf" <<JSON
{
    "MainWindow": {
        "hide_setup_wizard": true,
        "hide_getting_started_dialog": true,
        "check_for_update": false,
        "send_stats": false,
        "telnet_console_command": "xfce4-terminal --tab -T \"{name}\" -e \"telnet {host} {port}\""
    },
    "Servers": {
        "local_server": {
            "auto_start": true,
            "host": "127.0.0.1",
            "port": $PORT,
            "path": "/usr/bin/gns3server",
            "ubridge_path": "/usr/bin/ubridge",
            "images_path": "$HOME_DIR/GNS3/images",
            "projects_path": "$PROJECTS",
            "report_errors": false
        }
    },
    "version": "2.2.55"
}
JSON
# Write the full server profile on first boot.
if [ ! -f "$PROFILE/gns3_server.conf" ]; then
    (
        umask 077
        cat > "$PROFILE/gns3_server.conf" <<CONF
[Server]
host = 127.0.0.1
port = $PORT
images_path = $HOME_DIR/GNS3/images
projects_path = $PROJECTS
ubridge_path = /usr/bin/ubridge
report_errors = False
path = /usr/bin/gns3server
appliances_path = $HOME_DIR/GNS3/appliances
additional_images_paths =
symbols_path = $HOME_DIR/GNS3/symbols
configs_path = $HOME_DIR/GNS3/configs
auto_start = True
allow_console_from_anywhere = False
auth = True
user = admin
password = $(head -c 48 /dev/urandom | base64 | tr -dc A-Za-z0-9)
protocol = http
console_start_port_range = 5000
console_end_port_range = 10000
udp_start_port_range = 10000
udp_end_port_range = 20000
CONF
    )
fi
[ -f "$PROFILE/gns3_controller.conf" ] || cat > "$PROFILE/gns3_controller.conf" <<'JSON'
{
    "templates": [
        {
            "template_id": "dbaed0c6-d89d-5b86-bdd2-8e2a42887bbd",
            "template_type": "docker",
            "name": "badass host",
            "image": "badass/host:latest",
            "category": "guest",
            "symbol": ":/symbols/docker_guest.svg",
            "default_name_format": "host_pzinurov-{0}",
            "adapters": 2,
            "console_type": "telnet",
            "console_auto_start": false,
            "console_http_path": "/",
            "console_http_port": 80,
            "console_resolution": "1024x768",
            "start_command": "",
            "environment": "",
            "extra_hosts": "",
            "extra_volumes": [],
            "custom_adapters": [],
            "usage": "",
            "compute_id": "local",
            "builtin": false
        },
        {
            "template_id": "9c0edc46-ff18-57bb-93bf-6400ceb85c67",
            "template_type": "docker",
            "name": "badass router",
            "image": "badass/router:latest",
            "category": "router",
            "symbol": ":/symbols/classic/route_switch_processor.svg",
            "default_name_format": "routeur_pzinurov-{0}",
            "adapters": 4,
            "console_type": "telnet",
            "console_auto_start": false,
            "console_http_path": "/",
            "console_http_port": 80,
            "console_resolution": "1024x768",
            "start_command": "",
            "environment": "",
            "extra_hosts": "",
            "extra_volumes": [],
            "custom_adapters": [],
            "usage": "",
            "compute_id": "local",
            "builtin": false
        }
    ],
    "version": "2.2.55"
}
JSON

step "7. session: screen size, no screen blanking, GNS3 in the menu"
# Window resizing
cat > /usr/local/bin/badass-autoresize <<'SH'
#!/bin/sh
while sleep 1; do
    xrandr | sed -n "/^Virtual-1 /,/^[^ ]/p" | grep -m1 "+" | grep -q "\*" ||
        xrandr --output Virtual-1 --preferred
done
SH
chmod +x /usr/local/bin/badass-autoresize
mkdir -p "$HOME_DIR/.config/autostart"
cat > "$HOME_DIR/.config/autostart/badass.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=BADASS session
Exec=sh -c "xset s off; xset -dpms; exec badass-autoresize"
DESKTOP
mkdir -p "$HOME_DIR/.local/share/applications"
printf '%s\n' "[Desktop Entry]" "Type=Application" "Name=GNS3" "Comment=BADASS: P1, P2 and P3" \
    "Exec=/badass/scripts/gns3-open.sh" "Icon=gns3" "Categories=Network;" \
    > "$HOME_DIR/.local/share/applications/gns3.desktop"
chown -R vagrant:vagrant "$HOME_DIR/.config" "$HOME_DIR/.local" "$HOME_DIR/GNS3"

step "8. boot cleanup"
# Clean GNS3 leftovers from the previous run
cat > /etc/systemd/system/gns3-cleanup.service <<'UNIT'
[Unit]
Description=Remove GNS3 containers and pid files left by an unclean shutdown
After=docker.service
Requires=docker.service
Before=display-manager.service

[Service]
Type=oneshot
ExecStart=/bin/sh -c 'docker ps -aq --filter name=GNS3. | xargs -r docker rm -f; rm -f /home/vagrant/.config/GNS3/2.2/gns3_*.pid /home/vagrant/.config/GNS3/2.2/profiles/*/gns3_*.pid'

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
quiet systemctl enable gns3-cleanup.service

show "Starting the desktop..."
systemctl is-active -q lightdm || systemctl start lightdm

echo "==> done"
