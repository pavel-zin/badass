# P2 — a VXLAN, static then multicast

```
 host_pzinurov-1                                                  host_pzinurov-2
 30.1.1.1  eth1                                                      eth1  30.1.1.2
             |                                                         |
           eth1                                                      eth1
 routeur_pzinurov-1  eth0 ── e0  Switch_pzinurov  e1 ── eth0  routeur_pzinurov-2
 10.1.1.1                                                              10.1.1.2
           └──────────── vxlan10 · VNI 10 · UDP 4789 ─────────────────┘
```

![P2 in multicast mode, running in GNS3](../img/p2-gns3.png)

The two hosts behave as if they were on one network (30.1.1.0/24), although
the routers' network (10.1.1.0/24) lies between them.

- **VXLAN tunnel (`vxlan10`, VNI 10)**: each router wraps the host's frames
  in UDP packets and sends them to the other router.
- **Bridge (`br0`)**: inside each router, joins the host's port and the
  tunnel, so the two hosts are neighbours.
- The routers learn MAC addresses from the traffic in the tunnel.

Two modes:

- **Static**: each router has the other router's address (`remote 10.1.1.x`).
- **Multicast**: every router in group `239.1.1.1` receives the tunnel's
  broadcast traffic, without any address list.

## Files

| file | role |
|---|---|
| `host_pzinurov-1`, `-2` | the host's address, on eth1 |
| `routeur_pzinurov-N_s` | router, **static** mode |
| `routeur_pzinurov-N_g` | router, **multicast** mode |
| `P2.gns3project` | the GNS3 export, static mode |
| `P2-multicast.gns3project` | the GNS3 export, multicast mode |

## Useful commands

```
host_pzinurov-1    / # ping 30.1.1.2            replies
routeur_pzinurov-1 / # ip -d link show vxlan10  static: remote 10.1.1.2, multicast: group 239.1.1.1
routeur_pzinurov-1 / # brctl showmacs br0       the other host's MAC, learned through the tunnel
```

A Wireshark capture on the link `routeur_pzinurov-1` ↔ `Switch_pzinurov`
shows the ping packets inside VXLAN (VNI 10, UDP 4789).

In multicast mode, the ARP request before the first ping goes to the group
`239.1.1.1`. The ping packets then go directly to the other router:

![Wireshark: the ARP request sent to the multicast group 239.1.1.1, then the ping](../img/p2-wireshark.png)
