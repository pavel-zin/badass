# BADASS: Ubuntu 24.04, XFCE, Docker and GNS3.
#
#   vagrant up          build and boot
#   vagrant provision   re-run provision.sh
#   vagrant destroy     delete the VM
Vagrant.configure("2") do |config|
  config.vm.box      = "bento/ubuntu-24.04"
  config.vm.hostname = "badass"

  # this repository, inside the VM
  config.vm.synced_folder ".", "/vagrant", disabled: true
  config.vm.synced_folder ".", "/badass"

  config.vm.provider "virtualbox" do |vb|
    vb.name   = "badass"
    vb.gui    = true
    vb.memory = 4096
    vb.cpus   = 4
    vb.customize ["modifyvm", :id, "--vram", "128", "--graphicscontroller", "vmsvga",
                  "--clipboard-mode", "bidirectional"]
    # closing the window shuts the VM down cleanly
    vb.customize ["setextradata", :id, "GUI/DefaultCloseAction", "Shutdown"]
  end

  config.vm.provision "shell", path: "provision.sh"
end
