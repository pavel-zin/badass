# BADASS - Bgp At Doors of Autonomous Systems is Simple
#
#   make up        builds the VM, starts it and opens GNS3
#   make rebuild   set up P1, P2, P2-multicast and P3 again from the exports
#                  and node files, then open GNS3
#   make halt      shut the VM down cleanly
#   make destroy   make halt, then delete the VM
#   make clean     make halt, then delete the VM
#   make fclean    make clean, then clean obstacles preventing make up
#   make re        make fclean + make up
#   make test      check the part open in GNS3 (or: make test P=p2)
#

VBOX = sh scripts/vbox.sh

up:
	$(VBOX) repair --up
	vagrant up
	vagrant ssh -c /badass/scripts/gns3-open.sh

rebuild:
	$(VBOX) repair --up
	vagrant up
	vagrant ssh -c '/badass/scripts/gns3-open.sh --rebuild'

halt:
	$(VBOX) repair
	vagrant halt

destroy: halt
	vagrant destroy -f

clean: destroy

fclean:
	-$(VBOX) repair
	-vagrant halt
	-vagrant destroy -f
	$(VBOX) fclean
	rm -rf .vagrant

re: fclean up

test:
	$(VBOX) repair
	vagrant ssh -c '/badass/scripts/check.sh $(P)'

.PHONY: up rebuild halt destroy clean fclean re test
