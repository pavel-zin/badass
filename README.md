# BADASS

*BGP At Doors of Autonomous Systems is Simple*: three network labs in GNS3,
made of two Docker images, inside a VM that builds itself.

| part | |
|---|---|
| [P1](P1/README.md) | the two images, a host and a router, in GNS3 |
| [P2](P2/README.md) | a VXLAN between two routers, static then multicast |
| [P3](P3/README.md) | the same VXLAN driven by BGP EVPN, in a small data centre |

## Start here

On your machine, in this folder:

| | |
|---|---|
| `make up` | start the VM and open GNS3 on P3 — its nodes start and configure themselves |
| `make test` | check the part open in GNS3 — see [Checking a part](#checking-a-part) |
| `make rebuild` | set up the projects again, then open GNS3 — after you edit a node file or export a project |
| `make halt` | shut the VM down cleanly — closing its window does too |
| `make destroy`, `make clean` | shut the VM down, then delete it |
| `make fclean` | `make clean`, then delete whatever else would stop the next `make up` |
| `make re` | `make fclean`, then `make up`: a new VM from scratch |

The first `make up` builds the VM: about 20 minutes. Deleting the VM keeps
everything in this folder; only what was inside the VM is gone.

Inside the VM this folder is `/badass`, and edits on either side show up on
the other at once: save captures and screenshots there. Copy-paste between
your machine and the VM works; if it misbehaves, copy from inside the VM.

## The projects in GNS3

GNS3 opens on P3. The other parts: *File → Open project* → `P1`, `P2` or
`P2-multicast`. In the VM, the *Applications* menu's GNS3 does the same as
`make up`.

These projects are the exports — `P1/P1.gns3project` and so on — unpacked;
`P2-multicast` is P2 with the `_g` files. Each node carries a copy of its own
file from `P1/`, `P2/` or `P3/` and runs it when it starts: the very file you
would paste by hand. `make up` sets up only a project that is missing. After
you edit a node file or export a project, quit GNS3 (*File → Quit*) and run
`make rebuild`: it sets up all four again, and what you changed inside them
is lost.

## How the three parts fit together

```
P1  build two images: a host and a router ──► every node of P2 and P3 is one of them
P2  a VXLAN between two routers          ─┐
P3  the same VXLAN, driven by BGP EVPN   ◄┘   same VNI 10, vxlan10, br0
```

- **P1 is the foundation.** It makes the images — *"your images will be used
  throughout this project"*. Its router file, `routeur_pzinurov`, gives bgpd,
  ospfd and isisd a minimal configuration, with no address.
- **P2 and P3 are separate GNS3 projects**, each with its own topology — P2:
  two routers and a switch, P3: a spine and three leaves.
- **P3 builds on P2's idea.** Same tunnel — VNI 10, `vxlan10`, `br0` — but a
  different way for a router to find the others. In P2 you write the peer by
  hand (static) or flood through a multicast group. In P3, BGP EVPN tells each
  router which MAC address is behind which router. The routing daemons P1
  asks for (bgpd, ospfd) sit idle in P2 and only go to work in P3.

## Building a part yourself

Each part's README has its topology, links and node files; `P1/README.md`
also covers the GNS3 basics. The steps are always the same:

1. *File → New blank project*, named e.g. `my-P2` — not `P1`, `P2` or `P3`,
   which `make rebuild` replaces.
2. Add the nodes from the *badass host* and *badass router* templates, rename
   them, and link them.
3. ▶ *Start/Resume all nodes*.
4. Double-click each node for its console and paste its file.
5. Check: the commands under *What to show*, or `make test`.
6. ■ *Stop all nodes*, then *File → Export portable project* →
   `/badass/P2/P2.gns3project` (and so on). That file is the subject's
   deliverable, and what `make rebuild` sets P2 up from: a hand-built
   project's nodes wait for you to paste their files, the made one's
   configure themselves.

A node's file is meant for a freshly started node: to start over, stop and
start the nodes — that wipes their network setup.

## Checking a part

Open the part in GNS3, then on your machine:

```
make test            # the part is guessed from the running nodes
make test P=p2       # or named: p1, p2, p3
```

`scripts/check.sh` runs commands inside the nodes and compares the answers
with what the part must show: daemons and no address (P1); VNI 10, the peer
or group, ping both ways and remote MACs learned (P2, static or multicast);
OSPF and BGP up, type 3 and type 2 routes, all six host pairs (P3). It only
looks and never configures anything, so what passes is what the evaluator
sees. It waits up to a minute for OSPF and BGP, and exits non-zero on any
failure. Packet captures and the step-by-step EVPN demo stay manual.

## What's where

| | |
|---|---|
| `Makefile` | the commands above |
| `Vagrantfile`, `provision.sh` | the VM: Ubuntu, XFCE, Docker, GNS3 |
| `P1/` | the two Dockerfiles, the router's file, the export, a README |
| `P2/`, `P3/` | one file per node, named after it, the export, a README |
| `scripts/gns3-open.sh` | in the VM: sets up the missing projects, then opens GNS3 — `make up`, `make rebuild` |
| `scripts/check.sh` | in the VM: the checks — `make test` |
| `scripts/vbox.sh` | on your machine: keeps VirtualBox and `.vagrant` in step before every `make` target, and deletes the leftovers for `make fclean` |

## When something goes wrong

- **Another computer** — this folder is on sgoinfre, the same everywhere,
  but each computer has its own VirtualBox. Every `make` target first runs
  `scripts/vbox.sh repair`: it points `.vagrant` at this computer's VM made
  from this folder, and drops VMs whose files are gone (a wiped `/goinfre`),
  which make Vagrant fail with `E_ACCESSDENIED`. It deletes no VM.
- **"A VirtualBox machine with the name 'badass' already exists"** — a VM
  named badass is left from another copy of this folder. `make up` stops and
  says so; `make re` deletes it, whichever folder made it, and builds a new
  VM. It also clears a VM Vagrant calls *inaccessible*, and a `badass` folder
  in VirtualBox's machine folder that the new VM's folder can not be renamed
  to (`VERR_ALREADY_EXISTS`).
- **The build stops on a download error** (`503 Service Unavailable`,
  `Unable to locate package`) — a package server stayed down. Once it is
  back, run `vagrant provision`, then `make up`: the build runs again and
  skips what is already installed.
- **"GNS3 did not start"** — `make` waits until GNS3 is really up, and
  retries once if it dies while starting. If it still fails, the reason is in
  `~/.cache/gns3-open.log` in the VM: run the command again, and keep that
  file if it happens twice.
- **The export is a 0-byte file** — stop the nodes first. GNS3 creates the
  file, *then* refuses to export a running project.
- **A console does not open** — *Edit → Preferences → General → Console
  applications* must use xfce4-terminal. The VM is built with it set; GNS3
  never picks it by itself.
- **P3 does not work right after configuring** — wait a few seconds: BGP can
  only start once OSPF has found the loopbacks.
