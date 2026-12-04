# Edit these inputs before running Terraform manually.
# Replace required null placeholders; supply secrets through TF_VAR_* environment variables.

# The name of the source resource group
source_rg_name = "Lab-backup-saphana-aea4f210-Source"

# The region of the source resource group
source_location = "eastus2"

# The name of the source virtual network
source_vnet_name = "backup-saphana-aea4f210-source-vnet"
# create_nat_gateway = true

# The address space of the source virtual network
source_vnet_address_space = ["10.0.0.0/16"]

# The name of the source subnet
source_subnet_name = "default"

# The address prefixes of the source subnet
source_subnet_address_prefixes = ["10.0.0.0/24"]

# List of security rules for the target NSG
security_rules_list = [
    {
      name                       = "AllowSSH"
      priority                   = 100
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "22"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    },
    {
      name                       = "AllowRDP"
      priority                   = 110
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "3389"
      source_address_prefix      = "*"
      destination_address_prefix = "*"
    },
    {
      name                       = "AllowStorage"
      priority                   = 120
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "*"
      destination_address_prefix = "Storage"
    },
    {
      name                       = "AllowEntra"
      priority                   = 130
      direction                  = "Outbound"
      access                     = "Allow"
      protocol                   = "Tcp"
      source_port_range          = "*"
      destination_port_range     = "443"
      source_address_prefix      = "*"
      destination_address_prefix = "AzureActiveDirectory"
    }
  ]

# The name of the Recovery Services Vault
rsv_name = "vault-f5a9e167"

# The SKU of the Recovery Services Vault
rsv_sku = "Standard"

# The storage mode type of the Recovery Services Vault
rsv_storage_mode_type = "LocallyRedundant"

# The admin username for the virtual machine
vm_admin_username = "azureuser"

# The admin password for the virtual machine
# Sensitive input: supply through TF_VAR_vm_admin_password; do not save secrets here.

# Whether to create and attach a public IP address to the VM
create_public_ip = true

# The number of Linux VMs to create
linux_vm_count = 1

# The prefix for the Linux VM name
linux_vm_name_prefix = "linf5a9e167"

# The size of the virtual machine.  You will need a SKU with more than 8 GBs of Memory for HANA instances
vm_size = "Standard_D4s_v5"

# The image reference for the Linux VM
linux_vm_image = {
    publisher = "SUSE"
    offer     = "sles-15-sp5"
    sku       = "gen2"
    version   = "latest"
  }

# The storage account type for the Linux VM OS disk
linux_vm_os_disk_storage_account_type = "Standard_LRS"

# The prefix for the Windows VM name
windows_vm_name_prefix = "winf5a9e167"

# The number of Windows VMs to create
windows_vm_count = 0

# The image reference for the Windows VM
windows_vm_image = {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2019-Datacenter"
    version   = "latest"
  }

# The storage account type for the Windows VM OS disk
windows_vm_os_disk_storage_account_type = "Standard_LRS"

# The master password for the SAP HANA instance
# Sensitive input: supply through TF_VAR_hana_master_password; do not save secrets here.

