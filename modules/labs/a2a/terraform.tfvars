// Edit these inputs before running Terraform manually.
// Check the variables.tf, variables_linux_vm.tf, and variables_windows_vm.tf for all available variables and default vaulues
// Feel free to uncomment and modify the variables as needed

################################
### Resource Group Variables ###
################################
source_rg_name = "Lab-ASR-Source"
source_location = "westus2" 
target_rg_name = "Lab-ASR-Target"
target_location = "centralus"

############################
### Networking Variables ###
############################

// Shared between source and target networks
# create_nat_gateway = true
# security_rules_list = [  ]

// Source vnet settings
# source_vnet_name = "Lab-ASR-Source-VNet"
# source_vnet_address_space = ["10.0.0.0/16"]
# source_subnet_name = "default"
# source_subnet_address_prefixes = ["10.0.0.0/24"]

// Target vnet settings
# target_vnet_name = "Lab-ASR-Target-VNet"
# target_vnet_address_space = ["10.1.0.0/16"]
# target_subnet_name = "default"
# target_subnet_address_prefixes = ["10.1.0.0/24"]


####################################
### Azure Site Recovery Settings ###
####################################
rsv_name = "tf-asr-vault"
# rsv_storage_mode_type = "GeoRedundant" # Defaults to LocallyRedundant
cache_storage_name = "tfasrcachestorage"
cache_storage_account_tier = "Standard"
cache_storage_replication_type = "LRS"
enable_replication = false

################################
### Virtual Machine Settings ###
################################

// These settings are used for both Windows and Linux VMs

vm_admin_username = "azureuser"
# vm_admin_password = "" // Secrets should not be stored here!  use the variable input at apply, or environmental variables.  You will also be prompted for the password if not supplied.
create_public_ip = false
vm_size = "Standard_D2s_v5"
// Uncomment below to add data disks. Default is null
# vm_data_disk_configuration = [{
#   disk_size_gb = 127
#   storage_account_type = "Standard_LRS"
# }]

#########################
### Linux VM Settings ###
#########################

// Uncomment to enable creation of Linux VMs
linux_vm_count = 0
linux_vm_name_prefix = "linvm"
linux_vm_image = {
    publisher = "RedHat"
    offer     = "RHEL"
    sku       = "9_9"
    version   = "latest"
  }
linux_vm_os_disk_storage_account_type = "Standard_LRS"
secure_boot_enabled_linux = true

###########################
### Windows VM Settings ###
###########################

// Uncomment to create Windows VMs
windows_vm_count = 0
windows_vm_name_prefix = "winvm"
windows_vm_image = {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2025-datacenter-g2"
    version   = "latest"
  }

windows_vm_os_disk_storage_account_type = "Standard_LRS"
secure_boot_enabled_windows = true

