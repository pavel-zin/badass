# P1 — GNS3 with two Docker images

```
 host_pzinurov-1          routeur_pzinurov          two nodes, no link
 image badass/host        image badass/router
```

The two images every node of every part is made of:

| image | what's in it |
|---|---|
| `badass/host` | Alpine, which *is* busybox (`sh`, `ip`, `ping`…) |
| `badass/router` | the official FRRouting image: zebra, **bgpd, ospfd, isisd** started at boot, and busybox |

Neither image configures an IP address — *"No IP address should be
configured by default."* Each node of P2 and P3 gets its addresses from its
own file there.

## Files

| file | what it does |
|---|---|
| `host/Dockerfile` | the host image |
| `router/Dockerfile` | the router image |
| `routeur_pzinurov` | the router's file: one instance each of bgpd, ospfd and IS-IS, with a router-id and nothing else — the subject wants them *"active and configured"* |
| `P1.gns3project` | the export |

The host has no file: there is nothing to configure on it.

Building the VM builds both images. After editing a Dockerfile, rebuild its
image in the VM's terminal — `docker build -t badass/router /badass/P1/router`
or `docker build -t badass/host /badass/P1/host` — then close and reopen the
GNS3 project: GNS3 creates a node's container from the image when the project
opens.

## Build it in GNS3

These are the GNS3 basics; P2 and P3 reuse them.

**The templates** are already registered: *Edit → Preferences → Docker
containers* lists *badass host* and *badass router*. To make one yourself:
*New* → *Run this Docker container on my local computer* → *Existing image*
`badass/router:latest` → a name → adapters `4` (`2` for the host) → leave the
start command empty → console type `telnet` → *Finish*.

1. *File → New blank project*, named e.g. `my-P1` — not `P1`, `P2` or `P3`,
   which `make rebuild` replaces.
2. Add the nodes: *Browse End Devices* (left toolbar) and drag **badass host**
   onto the canvas; *Browse Routers* and drag **badass router**.
3. Rename them — names must carry the login: right-click → *Change hostname*
   → `host_pzinurov-1` and `routeur_pzinurov`. Do it before starting: the
   name becomes the container's hostname.
4. P1 has no links.
5. ▶ *Start/Resume all nodes*. Both turn green.

## Configure

Double-click `routeur_pzinurov` (or right-click → *Console*) and paste
`routeur_pzinurov`. The host needs nothing.

Already done in the made project: *File → Open project* → `P1`.

## What to show

```
host_pzinurov-1  / # ps         /bin/sh, plus GNS3's own console shell - nothing else
host_pzinurov-1  / # ip addr    no IPv4 address but 127.0.0.1

routeur_pzinurov / # ps         watchfrr, zebra, bgpd, ospfd, isisd (and mgmtd, staticd)
routeur_pzinurov / # ip addr    no IPv4 address but 127.0.0.1
routeur_pzinurov / # vtysh -c "show daemons"
routeur_pzinurov / # vtysh -c "show running-config"   router bgp 65001, ospf, isis
```

## Save it

■ *Stop all nodes*, then *File → Export portable project* →
`/badass/P1/P1.gns3project`.
