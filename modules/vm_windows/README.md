# Windows VM data disks

When `vm_data_disk_configuration` contains disks, the module deploys the
`auto_initialize_data_disks` Windows Custom Script Extension after all configured
data disks have been attached. No extension is deployed for `null` or an empty list.

The extension runs [Initialize-DataDisks.ps1](scripts/Initialize-DataDisks.ps1)
inside the VM as LocalSystem. It refreshes the storage cache, brings offline
data disks online (including already-initialized GPT and MBR disks), and initializes
only RAW disks as GPT. Boot and system disks are skipped. Existing volumes and
partitions are preserved. Read-only data disks cause an explicit failure instead of having
their protection removed.

For disks without partitions (other than GPT reserved partitions), the script
creates one partition using all available capacity and formats it as NTFS.
It processes disks in disk-number order and assigns the first available drive
letter from E through Z, skipping letters used by existing volumes or filesystem
drives. Volumes are labeled `Data<disk number>`. If no letters remain, it fails
explicitly. Disks with existing partitions are not formatted, resized, or assigned
new letters, including on subsequent runs.

It scans all non-OS disks attached to the VM, not only Terraform-managed disks.
RAW is not proof that a disk contains no valuable data; only attach new, empty
disks when using this initialization workflow.

Adding or changing the configured disk attachments changes the extension's
`timestamp` setting and reruns the script on `terraform apply`. Script changes
also update the extension command. This is not a continuous disk watcher:
disks attached outside Terraform do not automatically trigger execution.

The Azure VM Guest Agent must be running, and the VM must not already have another
Windows Custom Script Extension handler installed.