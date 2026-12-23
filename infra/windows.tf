# ---------------------------------------------------------------------------
# Windows sunucular: DC01, FS01
# Public IP YOK. Sadece WireGuard üzerinden erişilir.
# DNS member'da DC01'e bakar (AD DS kurulduktan SONRA anlamlı olur).
# ---------------------------------------------------------------------------

locals {
  win_image = {
    publisher = "MicrosoftWindowsServer"
    offer     = "WindowsServer"
    sku       = "2022-datacenter-azure-edition"
    version   = "latest"
  }
}

# ---------- DC01 ----------
resource "azurerm_network_interface" "dc01" {
  name                = "${var.prefix}-dc01-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_servers         = [var.dc01_ip]
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.internal.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.dc01_ip
  }
}

resource "azurerm_windows_virtual_machine" "dc01" {
  name                      = "${var.prefix}-dc01"
  computer_name             = "DC01"
  resource_group_name       = azurerm_resource_group.rg.name
  location                  = azurerm_resource_group.rg.location
  size                      = var.size_dc01
  admin_username            = var.windows_admin_username
  admin_password            = var.windows_admin_password
  network_interface_ids     = [azurerm_network_interface.dc01.id]
  automatic_updates_enabled = true
  tags                      = var.tags

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = local.win_image.publisher
    offer     = local.win_image.offer
    sku       = local.win_image.sku
    version   = local.win_image.version
  }
}

# ---------- FS01 (DMZ honeypot) ----------
resource "azurerm_network_interface" "fs01" {
  name                = "${var.prefix}-fs01-nic"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  dns_servers         = [var.dc01_ip]
  tags                = var.tags

  ip_configuration {
    name                          = "ipconfig1"
    subnet_id                     = azurerm_subnet.dmz.id
    private_ip_address_allocation = "Static"
    private_ip_address            = var.fs01_ip
  }
}

resource "azurerm_windows_virtual_machine" "fs01" {
  name                      = "${var.prefix}-fs01"
  computer_name             = "FS01"
  resource_group_name       = azurerm_resource_group.rg.name
  location                  = azurerm_resource_group.rg.location
  size                      = var.size_fs01
  admin_username            = var.windows_admin_username
  admin_password            = var.windows_admin_password
  network_interface_ids     = [azurerm_network_interface.fs01.id]
  automatic_updates_enabled = true
  tags                      = var.tags

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = local.win_image.publisher
    offer     = local.win_image.offer
    sku       = local.win_image.sku
    version   = local.win_image.version
  }
}
