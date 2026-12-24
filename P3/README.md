# P3 — BGP EVPN in a small data centre

```
                        routeur_pzinurov-1      spine / route reflector (RR), lo 1.1.1.1
                 eth0 /      | eth1      \ eth2
   10.1.1.0/30       /  10.1.1.4/30       \     10.1.1.8/30
               eth0 /        | eth1        \ eth2
   routeur_pzinurov-2   routeur_pzinurov-3   routeur_pzinurov-4      leaves (VTEPs)
       lo 1.1.1.2           lo 1.1.1.3           lo 1.1.1.4
           | eth1               | eth0               | eth0
   host_pzinurov-1      host_pzinurov-2      host_pzinurov-3
       20.1.1.1             20.1.1.2             20.1.1.3
```

![P3 running in GNS3](../img/p3-gns3.png)

One spine and three leaves. Each leaf is a VXLAN endpoint (VTEP) for VNI 10:
the bridge `br0` joins the host's port and the tunnel `vxlan10`. The leaves
find each other automatically:

- **OSPF (underlay)**: makes every router's loopback (1.1.1.1 to 1.1.1.4)
  reachable. The tunnels run from loopback to loopback.
- **BGP EVPN (overlay)**: each leaf has one BGP session, to the spine. The
  spine is a **route reflector**: it passes what one leaf announces to the
  other leaves.
- A leaf announces two kinds of routes:
  - **type 3**: "I am a VTEP for VNI 10", which tells the others where to
    send broadcast traffic.
  - **type 2**: "this MAC address is behind me", sent when a host talks.
- The tunnel uses `nolearning`: MAC addresses come from BGP EVPN, not from
  the traffic.

With no host running, a leaf shows only the three type 3 routes. Each host
that talks adds one type 2 route.

## Files

| file | role |
|---|---|
| `routeur_pzinurov-1` | the spine: OSPF and the BGP route reflector |
| `routeur_pzinurov-2`, `-3`, `-4` | a leaf: `vxlan10`, `br0`, OSPF, BGP session to the spine |
| `host_pzinurov-1`, `-2`, `-3` | the host's address, 20.1.1.x |
| `P3.gns3project` | the GNS3 export |

## Useful commands

```
routeur_pzinurov-4 / # vtysh -c "show ip route"              every loopback, learned by OSPF
routeur_pzinurov-1 / # vtysh -c "show bgp l2vpn evpn summary"   the three leaves
routeur_pzinurov-2 / # vtysh -c "show bgp l2vpn evpn"        type 3 and type 2 routes
routeur_pzinurov-4 / # vtysh -c "show evpn mac vni 10"       each MAC and where it is
host_pzinurov-1    / # ping 20.1.1.2
```

A Wireshark capture on the link `routeur_pzinurov-1` ↔ `routeur_pzinurov-2`
shows the ping packets inside VXLAN (VNI 10, UDP 4789), between the
loopbacks:

![Wireshark: a ping between two hosts inside VXLAN, VNI 10](../img/p3-wireshark.png)

When the BGP session of `routeur_pzinurov-2` starts, the same link shows the
type 2 route that announces the MAC address of `host_pzinurov-1` to the spine:

![Wireshark: a BGP update with an EVPN type 2 route, VNI 10](../img/p3-evpn.png)
