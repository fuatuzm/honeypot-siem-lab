output "resource_group" {
  value = azurerm_resource_group.rg.name
}

output "firewall_public_ip" {
  description = "WireGuard bağlantısı ve yönetim için firewall public IP."
  value       = azurerm_public_ip.fw.ip_address
}

output "private_ips" {
  description = "VM özel IP'leri (WireGuard içinden erişim)."
  value = {
    firewall_wan   = var.fw_wan_ip
    firewall_trust = var.fw_trust_ip
    dc01           = var.dc01_ip
    fs01           = var.fs01_ip
  }
}

output "next_steps" {
  value = <<-EOT
    1. Firewall public IP'sine SSH ile baglan, WireGuard peer'larini ekle.
    2. WireGuard tuneli uzerinden DC01'e RDP yap, AD DS'i kur.
    3. FS01'i domain'e kat, honeypot ayarlarini uygula.
    4. Sysmon + Splunk UF dagit, Splunk'ta log akisini dogrula.
  EOT
}
