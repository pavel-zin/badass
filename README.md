*This project has been created as part of the 42 curriculum by pzinurov, donghank.*

# BADASS

*BGP At Doors of Autonomous Systems is Simple*

## Description

BADASS is a network administration project. It simulates networks in GNS3,
using two Docker images, inside a virtual machine made by Vagrant. Its goal
is to explore VXLAN and BGP EVPN, in three parts:

- **[P1](P1/README.md)**: two Docker images, a host and a router. Every node
  in P2 and P3 is one of them.
- **[P2](P2/README.md)**: two hosts connected through a VXLAN tunnel (VNI 10)
  between two routers. In static mode each router has the other router's
  address; in multicast mode the routers find each other through a multicast
  group.
- **[P3](P3/README.md)**: a small data centre with one spine and three
  leaves. OSPF connects the routers, and BGP EVPN tells each leaf which MAC
  address is behind which leaf.

![P3 running in GNS3: a spine, three leaves and three hosts](img/p3-gns3.png)

## Output

A ping from `host_pzinurov-1` to `host_pzinurov-2` in P3, captured with
Wireshark on the link between the spine and the first leaf. The packets of the
hosts (20.1.1.x) travel inside VXLAN (VNI 10, UDP 4789), between the loopbacks
of the leaves (1.1.1.x):

![Wireshark: a ping between two hosts inside VXLAN, VNI 10](img/p3-wireshark.png)

`scripts/check.sh`, the checks behind `make test`, with P3 open in GNS3:

```console
p3:
  ok    routeur_pzinurov-1: 3 OSPF neighbours Full
  ok    routeur_pzinurov-1: 3 BGP sessions Established
  ok    routeur_pzinurov-2: type 3 routes from the three VTEPs
  ok    routeur_pzinurov-3: type 3 routes from the three VTEPs
  ok    routeur_pzinurov-4: type 3 routes from the three VTEPs
  ok    host_pzinurov-1 -> 20.1.1.2
  ok    host_pzinurov-1 -> 20.1.1.3
  ok    host_pzinurov-2 -> 20.1.1.1
  ok    host_pzinurov-2 -> 20.1.1.3
  ok    host_pzinurov-3 -> 20.1.1.1
  ok    host_pzinurov-3 -> 20.1.1.2
  ok    routeur_pzinurov-1: type 2 route for host_pzinurov-1's MAC
  ok    routeur_pzinurov-1: type 2 route for host_pzinurov-2's MAC
  ok    routeur_pzinurov-1: type 2 route for host_pzinurov-3's MAC
14/14 passed
```

## Instructions

Requirements: VirtualBox, Vagrant and make. All commands run from the
repository root:

| command | effect |
|---|---|
| `make up` | builds the VM (about 20 minutes the first time), starts it and opens GNS3 |
| `make test` | checks the project open in GNS3; `P=p1`, `P=p2` or `P=p3` names the part |
| `make rebuild` | sets up all GNS3 projects again from the exports, then opens GNS3 |
| `make halt` | shuts the VM down |
| `make destroy`, `make clean` | shuts the VM down and deletes it |
| `make fclean` | `make clean`, then removes leftovers that would block the next `make up` |
| `make re` | `make fclean`, then `make up` |

GNS3 has one project per part: `P1`, `P2`, `P2-multicast` and `P3`. Their
nodes configure themselves when they start. Inside the VM, the repository is
mounted at `/badass`.

### Repository layout

| path | role |
|---|---|
| `Makefile` | the commands above |
| `Vagrantfile`, `provision.sh` | the VM: Ubuntu, XFCE desktop, Docker, GNS3 |
| `P1/`, `P2/`, `P3/` | one folder per part: node files, GNS3 export, README |
| `img/` | screenshots for the README files |
| `scripts/gns3-open.sh` | inside the VM: unpacks the projects and opens GNS3 |
| `scripts/check.sh` | inside the VM: the checks behind `make test` |
| `scripts/vbox.sh` | outside the VM: keeps VirtualBox and Vagrant in sync |

## Resources

- [RFC 7348](https://datatracker.ietf.org/doc/html/rfc7348) — VXLAN
- [RFC 7432](https://datatracker.ietf.org/doc/html/rfc7432) — BGP MPLS-based Ethernet VPN (EVPN)
- [RFC 8365](https://datatracker.ietf.org/doc/html/rfc8365) — EVPN with VXLAN
- [RFC 4456](https://datatracker.ietf.org/doc/html/rfc4456) — BGP route reflection
- [FRRouting documentation](https://docs.frrouting.org/) — BGP, OSPF, IS-IS, EVPN
- [GNS3 documentation](https://docs.gns3.com/)
- [Docker documentation](https://docs.docker.com/)
- [Vagrant documentation](https://developer.hashicorp.com/vagrant/docs)
- `man ip-link` — creating `vxlan` and `bridge` interfaces on Linux

### How AI was used

Claude (Anthropic) was used as an assistant for:

- writing and debugging the automation: `provision.sh`, `Vagrantfile`,
  `Makefile` and the scripts in `scripts/`;
- troubleshooting VM errors;
- drafting the README files.
