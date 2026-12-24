# P1 — GNS3 with two Docker images

```
 host_pzinurov-1          routeur_pzinurov          two nodes, no link
 image badass/host        image badass/router
```

![P1 in GNS3, with the console of the router: zebra, bgpd, ospfd and isisd are running](../img/p1-gns3.png)

P1 provides the two images used by every node in P2 and P3.

| image | content |
|---|---|
| `badass/host` | Alpine, which contains busybox (`sh`, `ip`, `ping`…) |
| `badass/router` | FRRouting: zebra, the routing engines **bgpd, ospfd, isisd**, and busybox |

Neither image sets an IP address: each node gets its addresses from its own
file in P2 or P3. The VM builds both images when it is created.

## Files

| file | role |
|---|---|
| `host/Dockerfile` | the host image |
| `router/Dockerfile` | the router image |
| `routeur_pzinurov` | configures bgpd, ospfd and IS-IS with only a router ID |
| `P1.gns3project` | the GNS3 export |

The host has no configuration file.

## Useful commands

```
host_pzinurov-1  / # ps         only /bin/sh and GNS3's console shell
host_pzinurov-1  / # ip addr    no IP address except 127.0.0.1
routeur_pzinurov / # ps         zebra, bgpd, ospfd, isisd running
routeur_pzinurov / # ip addr    no IP address except 127.0.0.1
routeur_pzinurov / # vtysh -c "show running-config"    BGP, OSPF and IS-IS configured
```
