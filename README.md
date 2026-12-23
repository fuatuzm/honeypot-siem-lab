# 🛡️ Honeypot Lab — RansomHub Saldırı Simülasyonu & SIEM Tespiti

> İnternete açık RDP ile başlayan gerçek bir fidye yazılımı vakasını (**DFIR Report — "Hide Your RDP: Password Spray Leads to RansomHub Deployment"**) izole bir laboratuvarda yeniden canlandıran, her saldırı adımını **Splunk (SIEM)** ile yakalayıp **MITRE ATT&CK**'e eşleyen uçtan uca bir adversary-emulation & deception projesi.

<p>
  <img alt="IaC" src="https://img.shields.io/badge/IaC-Terraform-7B42BC">
  <img alt="Cloud" src="https://img.shields.io/badge/Cloud-Azure-0078D4">
  <img alt="SIEM" src="https://img.shields.io/badge/SIEM-Splunk-65A637">
  <img alt="Framework" src="https://img.shields.io/badge/MITRE-ATT%26CK-E02020">
  <img alt="License" src="https://img.shields.io/badge/License-MIT-green">
</p>

> **🇬🇧 TL;DR (English):** An end-to-end detection-engineering lab. A real ransomware intrusion (exposed RDP → password spray → SMB discovery → honeytoken) is safely re-enacted in an isolated hybrid Azure + home-PC environment built entirely with Terraform. Every stage is detected in Splunk, mapped to MITRE ATT&CK, and visualised on a custom dashboard. No real malware is used.

---

## 🎯 Amaç

Bu projenin değeri saldırıyı *yapmakta* değil, saldırının bıraktığı **izleri okuyabilmekte**. Hedef:

- Gerçek bir tehdit istihbaratı raporunu (DFIR Report) referans alıp saldırı zincirini **kontrollü** biçimde tekrarlamak,
- Her adımı Sysmon + Windows Event Log + firewall loglarıyla **görünür** kılmak,
- Splunk'ta **tespit kuralları (alarm)**, **dashboard** ve **MITRE ATT&CK eşlemesi** üretmek,
- **Ağ segmentasyonunun** saldırganın seçeneklerini nasıl daralttığını kanıtlamak.

> ⚠️ **Gerçek fidye yazılımı, gerçek zararlı hiçbir bileşen yoktur.** Etki (impact) aşaması zararsız bir taklitle temsil edilir. Her şey internete kapalı, izole bir lab içindedir.

---

## 🗺️ Topoloji

Hibrit bir kurgu: **saldırgan ve analiz tarafı ev PC'sinde**, **kurumsal ağ Azure'da**. İkisi WireGuard tüneliyle birleşir.

| Makine | Yer | Rol | IP |
|---|---|---|---|
| **Kali** | Ev PC | Saldırgan (dış saldırgan rolü) | WG `10.99.0.2` |
| **Splunk** | Ev PC | SIEM — tüm log & alarmlar | WG `10.99.0.3` |
| **fw01** | Azure | Linux firewall (nftables + WireGuard) | `10.10.0.4` / `10.10.1.4` |
| **FS01** | Azure · DMZ | SMB honeypot (yem) | `10.10.10.10` |
| **DC01** | Azure · Internal | Domain Controller (`lab.local`) — korunan hedef | `10.10.20.10` |

- **İnternete açık tek port:** WireGuard UDP `51820` — ve o da yalnızca tek bir kaynak IP'ye kısıtlı. RDP/SMB internete asla açılmaz.
- **Segmentasyon:** Kali → Internal/DC = **DENY + LOG** (dış dayanaktan iç kaleye direkt atlama yok). FS01 → DC = yalnızca AD portları (meşru domain trafiği).
- Azure for Students kotası (6 vCPU) nedeniyle 3 VM; hepsi 2 vCPU boyutlarda.

![Topoloji](topoloji.svg)

---

## ⚔️ Saldırı zinciri & tespit eşlemesi

**İlk erişim = RDP** (password spray), **sömürü sonrası = SMB**. DFIR raporunun omurgası.

| # | Aşama | MITRE ATT&CK | Log kaynağı | Splunk alarmı | Severity |
|---|---|---|---|---|---|
| 1 | Keşif (nmap 445/3389) | T1046 | Firewall | — | — |
| 2 | Password spray | T1110.003 | 4625 | **Password Spray** | High |
| 3 | Geçerli hesap ele geçirme | T1078 | 4624 | **Başarılı Giriş** | High |
| 4 | Paylaşım keşfi | T1135 | 5145 | — | — |
| 5 | Tuzak dosya okuma (`passwords.txt`) | T1552.001 | 4663 / 5145 | **Tuzak Dosya** | 🔴 Critical |
| 6 | Honeytoken kullanımı (`svc_backup`) | T1078 | 4624 | **Honeytoken** | 🔴 Critical |
| 7 | Yanal hareket (**engellendi**) | T1021 | Firewall `NFT-DENY-WG-INTERNAL` | **Lateral Movement** | High |

**Deception katmanı:**
- `svc_backup` → **honeytoken** (AD hesabı): meşru hiçbir sistem kullanmaz → kullanıldığı an = kesin saldırgan.
- FS01'deki `Finance` paylaşımında **canary/decoy** dosyalar (sahte maaş bordrosu, kurul notları) ve içine honeytoken parolası yazılı **tuzak** `IT\passwords.txt`.

> Tespitlerin 5'i de 11 Aralık'taki taze bir saldırı turunda aynı anda tetiklendi (Triggered Alerts ile doğrulandı).

---

## 📁 Repo yapısı

```
honeypot-lab/
├── infra/                       Terraform (Azure altyapısı — kod olarak)
│   ├── network.tf · security.tf · routing.tf · firewall.tf · windows.tf …
│   ├── cloud-init/
│   │   └── firewall.yaml.tftpl  Firewall bootstrap: WireGuard + nftables + rsyslog
│   │                            (tespit senaryosunun KALBİ — tüm güvenlik politikası burada)
│   └── terraform.tfvars.example Örnek değişkenler (gerçek tfvars commit EDİLMEZ)
│
├── ad-kurulum.ps1               DC01: AD DS, OU'lar, 15 kullanıcı, helpdesk, honeytoken
├── fs01-honeypot.ps1            FS01: SMB paylaşımı, canary + tuzak dosya, SACL denetimi
├── fs01-join.ps1                FS01 domain join
├── sysmon-audit.ps1             Sysmon + denetim politikaları
├── log-agent-kurulum.ps1        Splunk Universal Forwarder dağıtımı
├── guncelle-ip.ps1              WireGuard izin kuralını güncel public IP'ye kilitler
├── baslat.ps1 / dur.ps1         VM'leri başlat/durdur (maliyet kontrolü)
│
├── saldiri-dashboard.xml        Splunk dashboard (5 KPI + timeline + grafikler + MITRE)
├── saldiri-akis-semasi.svg      Saldırı akış şeması
└── topoloji.svg                 Ağ topolojisi
```

---

## 🚀 Kurulum

**Gereksinimler:** Terraform ≥ 1.6, Azure CLI (`az login`), bir SSH anahtar çifti.

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars   # kendi değerlerinle doldur:
#   - admin_source_ip         (ev public IP'n — SADECE bu IP WireGuard'a bağlanabilir)
#   - windows_admin_password  (güçlü)
#   - fw_admin_ssh_public_key (SSH açık anahtarın)

terraform init
terraform plan
terraform apply        # ~15-20 dk
```

Ardından sırasıyla: WireGuard peer'ları ekle → DC01'de `ad-kurulum.ps1` → FS01'de `fs01-join.ps1` + `fs01-honeypot.ps1` → tüm Windows VM'lerde `sysmon-audit.ps1` + `log-agent-kurulum.ps1` → Splunk'ta log akışını doğrula.

**Bitince:** `cd infra && terraform destroy` (maliyet için her şeyi sil).

---

## 🔑 Splunk tespit kuralları (özet SPL)

```spl
# Password Spray (T1110.003)
index=wineventlog EventCode=4625 Source_Network_Address!="-"
| stats dc(Account_Name) AS hedef_hesap count AS basarisiz BY Source_Network_Address
| where hedef_hesap>=3 OR basarisiz>=10

# Honeytoken (T1078) — svc_backup'ın HER kullanımı alarm
index=wineventlog Account_Name=svc_backup EventCode=4624

# Tuzak dosya (T1552.001)
index=wineventlog "passwords.txt" (EventCode=4663 OR EventCode=5145)
```

Tüm alarmlar: Scheduled, cron `*/15`, time range **Last 15 minutes** (cron penceresiyle hizalı).

---

## 📚 Referans

- The DFIR Report — *Hide Your RDP: Password Spray Leads to RansomHub Deployment* (30 Haziran 2025)
- MITRE ATT&CK — Enterprise Matrix

---

## ⚖️ Etik & yasal uyarı

Bu depo yalnızca **eğitim ve savunma (defansif) güvenlik araştırması** amaçlıdır. Tüm saldırı teknikleri, bana ait **izole ve internete kapalı** bir laboratuvarda, kendi sistemlerim üzerinde çalıştırılmıştır. Buradaki hiçbir bilgiyi izniniz olmayan sistemlere karşı kullanmayın. Yetkisiz erişim suçtur.

Depodaki parola ve IP değerleri, kurulumdan sonra tamamen **yıkılan (`terraform destroy`)** bir lab ortamına aittir; hiçbir canlı sistemde kullanılmaz.

---

*Hazırlayan: Fuat Üzülmez · Siber güvenlik staj projesi, 2026*
