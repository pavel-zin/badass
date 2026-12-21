# BADASS - run from this folder, on your machine.
#
#   make up        start the VM (the first time: build it, ~20 min) and open
#                  GNS3 on P3; other parts: File > Open project
#   make rebuild   set up P1, P2, P2-multicast and P3 again from the exports
#                  and node files, then open GNS3 (quit GNS3 first)
#   make halt      shut the VM down cleanly - closing its window does too
#   make destroy   make halt, then delete the VM
#   make clean     the same as make destroy
#   make fclean    make clean, then delete whatever else would stop the next
#                  make up - any VirtualBox VM named badass
#   make re        make fclean, then make up: a new VM from scratch
#   make test      check the part open in GNS3 (or: make test P=p2)
#
# Each target first runs "vbox.sh repair": it puts VirtualBox and .vagrant
# back in step, e.g. after a make up on another computer.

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

# for when Vagrant is stuck (VM inaccessible, made by another user, name
# taken...): its errors are ignored, vbox.sh deletes the rest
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
