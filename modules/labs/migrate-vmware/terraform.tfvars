# Edit these inputs before running Terraform manually.
# Default values are shown in the commented lines below.  Check variables.tf, and variables_appliance.tf for details.
# Replace required null placeholders; supply secrets through TF_VAR_* environment variables.

### Resource Group Config ###
# resource_group_name = "Lab-Migrate"
# resource_group_location = "centralus"


### Virtual Network Config ###
# source_vnet_name = "Lab-Migrate-VNet"
# source_vnet_address_space = ["10.20.0.0/16"]
# source_subnet_name = "default"
# source_subnet_address_prefixes = ["10.20.0.0/24"]
# security_rules_list = [
#     {
#       name                       = "AllowSSH"
#       priority                   = 100
#       direction                  = "Outbound"
#       access                     = "Allow"
#       protocol                   = "Tcp"
#       source_port_range          = "*"
#       destination_port_range     = "22"
#       source_address_prefix      = "*"
#       destination_address_prefix = "*"
#     },
#     {
#       name                       = "AllowRDP"
#       priority                   = 110
#       direction                  = "Outbound"
#       access                     = "Allow"
#       protocol                   = "Tcp"
#       source_port_range          = "*"
#       destination_port_range     = "3389"
#       source_address_prefix      = "*"
#       destination_address_prefix = "*"
#     }
#   ]

### Migrate project Config ###
migrate_project_name = "myMigrateProject"
# project_appliance_name = "myAppliance" # the name of the appliance in the project.  not necessarily your appliance's hostname
tags = { # Tags to apply to resources
  SecurityControl = "Ignore"
}

### vSphere Config ###
# The username used to authenticate to vSphere
vsphere_user = ""
# Sensitive input: supply through TF_VAR_vsphere_password; do not save secrets here.
# vsphere_password = ""
vsphere_server = ""
# The name of the vSphere datacenter
# Required: replace null with a value before planning.
vsphere_datacenter      = ""
vsphere_folder          = null # The folder in which to place the cloned VM
vsphere_datastore       = "Datastore 2"
vsphere_compute_cluster = "ESXi"
vsphere_network         = "VM_Switch_Network"
vsphere_template        = "Windows-2025-Template"
# vsphere_resource_pool = "Resources"

### VMware VM Config ###
vm_name = ""
# The admin password for the cloned VM (used for Windows customization)
# Sensitive input: supply through TF_VAR_vm_admin_password; do not save secrets here.
# vm_admin_password = ""
# vm_hostname = null # will default to a random hostname if not specified
# vm_firmware = "efi"
# vm_num_cpus = 4
# vm_memory = 8192
# vm_network_adapter_type = "vmxnet3"
# vm_disk_size = null # defaults to template os disk size
# vm_thin_provisioned = true
# vm_data_disks = []
vm_customize_run_once_command_list = [
  "powershell.exe -Command \"Set-NetConnectionProfile -NetworkCategory 'Private'\"",
  "powershell $ProgressPreference = 'SilentlyContinue'; wget 'https://download.microsoft.com/download/f2fae98a-9ff0-45e2-a0cb-e009e1ad4df6/AzureMigrateInstaller.zip' -OutFile C:\\users\\administrator\\downloads\\migrate.zip",
  "powershell Expand-Archive -Path 'C:\\users\\administrator\\downloads\\migrate.zip' -DestinationPath 'C:\\users\\administrator\\downloads\\migrate'",
  format(
    "cmd.exe /d /s /c \"%s | powershell.exe -NoProfile -File C:\\users\\administrator\\downloads\\migrate\\AzureMigrateInstaller.ps1 -Scenario %s -Cloud Public\"",
    var.winappvm_scenario == "VMware" ? "(echo 1& echo 1& echo Y)" : "(echo 1& echo Y)",
    var.winappvm_scenario
  )
]

