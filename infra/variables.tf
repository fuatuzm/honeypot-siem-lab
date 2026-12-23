# ---------------------------------------------------------------------------
# Genel
# ---------------------------------------------------------------------------
variable "prefix" {
  type    = string
  default = "hpot"
}

variable "location" {
  description = "Azure bölgesi."
  type        = string
  default     = "swedencentral"
}

variable "tags" {
  type = map(string)
  default = {
    project = "honeypot-lab"
    env     = "lab"
  }
}

# ---------------------------------------------------------------------------
# Erişim kısıtlaması
# ---------------------------------------------------------------------------
variable "admin_source_ip" {
  description = "WireGuard portuna (UDP 51820) baglanabilen tek kaynak: ev public IP. Degisirse guncelle-ip.ps1."
  type        = string
}

# ---------------------------------------------------------------------------
# Ağ
# ---------------------------------------------------------------------------
variable "vnet_cidr" {
  type    = string
  default = "10.10.0.0/16"
}

variable "subnet_wan_cidr" {
  description = "Firewall WAN bacağı."
  type        = string
  default     = "10.10.0.0/24"
}

variable "subnet_fw_cidr" {
  description = "Firewall iç (trust) bacağı için transit subnet."
  type        = string
  default     = "10.10.1.0/24"
}

variable "subnet_dmz_cidr" {
  type    = string
  default = "10.10.10.0/24"
}

variable "subnet_internal_cidr" {
  type    = string
  default = "10.10.20.0/24"
}

variable "wireguard_clients_cidr" {
  description = "WireGuard istemci havuzu (Kali + Splunk host)."
  type        = string
  default     = "10.99.0.0/24"
}

# ---------------------------------------------------------------------------
# Sabit özel IP'ler (Azure .1-.3 arasini rezerve eder, bu yuzden .4+)
# ---------------------------------------------------------------------------
variable "fw_wan_ip" {
  description = "Firewall WAN bacağı (özel IP)."
  type        = string
  default     = "10.10.0.4"
}

variable "fw_trust_ip" {
  description = "Firewall iç (trust) bacağı. DMZ ve Internal icin UDR next-hop budur."
  type        = string
  default     = "10.10.1.4"
}

variable "fs01_ip" {
  type    = string
  default = "10.10.10.10"
}

variable "dc01_ip" {
  type    = string
  default = "10.10.20.10"
}

# ---------------------------------------------------------------------------
# VM boyutları (6 vCPU kota: fw 2 + dc01 2 + fs01 2 = 6)
# ---------------------------------------------------------------------------
variable "size_firewall" {
  type    = string
  default = "Standard_B2ls_v2"
}

variable "size_dc01" {
  type    = string
  default = "Standard_B2s_v2"
}

variable "size_fs01" {
  type    = string
  default = "Standard_B2ls_v2"
}

# ---------------------------------------------------------------------------
# Kimlik bilgileri (tfvars'a yaz, repoya COMMIT ETME)
# ---------------------------------------------------------------------------
variable "windows_admin_username" {
  type    = string
  default = "labadmin"
}

variable "windows_admin_password" {
  type      = string
  sensitive = true
}

variable "fw_admin_username" {
  type    = string
  default = "fwadmin"
}

variable "fw_admin_ssh_public_key" {
  description = "Firewall VM'ine SSH için açık anahtar."
  type        = string
}

# ---------------------------------------------------------------------------
# Operasyon / maliyet
# ---------------------------------------------------------------------------
variable "auto_shutdown_time" {
  type    = string
  default = "2000"
}

variable "auto_shutdown_timezone" {
  type    = string
  default = "Turkey Standard Time"
}

variable "budget_amount" {
  type    = number
  default = 50
}

variable "budget_contact_emails" {
  type    = list(string)
  default = []
}
