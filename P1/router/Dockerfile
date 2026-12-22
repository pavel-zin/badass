# Router image - zebra (default here) and the
#                three routing engines: BGP, OSPF and IS-IS

FROM quay.io/frrouting/frr:10.5.5

RUN sed -i -e 's/^bgpd=no/bgpd=yes/' \
           -e 's/^ospfd=no/ospfd=yes/' \
           -e 's/^isisd=no/isisd=yes/' /etc/frr/daemons \
 && echo 'service integrated-vtysh-config' > /etc/frr/vtysh.conf

# tcpdump is to watch the VXLAN traffic
RUN apk add --no-cache tcpdump

# Starts routing daemons in the background and a shell as the main process
CMD ["sh", "-c", "/usr/lib/frr/frrinit.sh start >/dev/null && exec sh"]
