# ---------------------------------------------------------------------------
# UDR: DMZ <-> Internal ve lab <-> WireGuard trafigini firewall trust
# bacagina (fw_trust_ip) yonlendirir, boylece loglanabilir.
# Internete cikis (0.0.0.0/0) zorlanmaz; VM'ler dogrudan cikar.
# ---------------------------------------------------------------------------

resource "azurerm_route_table" "dmz" {
  name                = "${var.prefix}-rt-dmz"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  route {
    name                   = "to-internal"
    address_prefix         = var.subnet_internal_cidr
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.fw_trust_ip
  }

  route {
    name                   = "to-wireguard"
    address_prefix         = var.wireguard_clients_cidr
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.fw_trust_ip
  }
}

resource "azurerm_route_table" "internal" {
  name                = "${var.prefix}-rt-internal"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  tags                = var.tags

  route {
    name                   = "to-dmz"
    address_prefix         = var.subnet_dmz_cidr
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.fw_trust_ip
  }

  route {
    name                   = "to-wireguard"
    address_prefix         = var.wireguard_clients_cidr
    next_hop_type          = "VirtualAppliance"
    next_hop_in_ip_address = var.fw_trust_ip
  }
}

resource "azurerm_subnet_route_table_association" "dmz" {
  subnet_id      = azurerm_subnet.dmz.id
  route_table_id = azurerm_route_table.dmz.id
}

resource "azurerm_subnet_route_table_association" "internal" {
  subnet_id      = azurerm_subnet.internal.id
  route_table_id = azurerm_route_table.internal.id
}
