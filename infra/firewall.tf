# ---------------------------------------------------------------------------
# Firewall VM (Ubuntu + nftables + WireGuard) — 2 NIC tasarimi
# NIC1 WAN (public IP, birincil), NIC2 TRUST (transit subnet).
# DMZ ve Internal trafigi UDR ile TRUST bacagina yonlenir; firewall L3
# yonlendirir ve nftables ile filtreler/loglar. (Azure NVA deseni.)
# ---------------------------------------------------------------------------

variable "splunk_wg_ip" {
  description = "Splunk sunucusunun WireGuard IP'si (syslog + forwarder hedefi)."
  type        = string
  default     = "10.99.0.3"
}

variable "kali_wg_ip" {
  description = "Kali saldırgan makinesinin WireGuard IP'si."
  type        = string
  default     = "10.99.0.2"
}

variable "wireguard_listen_port" {
  type    = number
  default = 51820
}

variable "syslog_port" {
  type    = number
  default = 514
}

resource "azurerm_public_ip" "fw" {
  name                = "${var.prefix}-fw-pip"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard"
  tags                = var.tags
}

# WAN NIC (birincil) — public IP
resource "azurerm_network_interface" "fw_wan" {
  name                  = "${var.prefix}-fw-wan-nic"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  ip_forwarding_enabled = true
  tags                  = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.wan.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fw_wan_ip
    public_ip_address_id          = azurerm_public_ip.fw.id
  }
}

# TRUST NIC — iç bacak (DMZ + Internal next-hop)
resource "azurerm_network_interface" "fw_trust" {
  name                  = "${var.prefix}-fw-trust-nic"
  location              = azurerm_resource_group.rg.location
  resource_group_name   = azurerm_resource_group.rg.name
  ip_forwarding_enabled = true
  tags                  = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.fw.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fw_trust_ip
  }
}

resource "azurerm_linux_virtual_machine" "fw" {
  name                = "${var.prefix}-fw"
  computer_name       = "fw01"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = var.size_firewall
  admin_username      = var.fw_admin_username
  tags                = var.tags

  # NIC sırası: ilk NIC birincildir (WAN).
  network_interface_ids = [
    azurerm_network_interface.fw_wan.id,
    azurerm_network_interface.fw_trust.id,
  ]

  admin_ssh_key {
    username   = var.fw_admin_username
    public_key = var.fw_admin_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init/firewall.yaml.tftpl", {
    vnet_cidr       = var.vnet_cidr
    dmz_cidr        = var.subnet_dmz_cidr
    internal_cidr   = var.subnet_internal_cidr
    wg_clients_cidr = var.wireguard_clients_cidr
    fw_trust_ip     = var.fw_trust_ip
    trust_gw        = cidrhost(var.subnet_fw_cidr, 1)
    fs01_ip         = var.fs01_ip
    dc01_ip         = var.dc01_ip
    splunk_wg_ip    = var.splunk_wg_ip
    kali_wg_ip      = var.kali_wg_ip
    wg_port         = var.wireguard_listen_port
    syslog_port     = var.syslog_port
  }))
}
