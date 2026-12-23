# ---------------------------------------------------------------------------
# Maliyet kontrolü: otomatik kapanma + bütçe alarmı
# ---------------------------------------------------------------------------

locals {
  shutdown_targets = {
    dc01 = azurerm_windows_virtual_machine.dc01.id
    fs01 = azurerm_windows_virtual_machine.fs01.id
  }
}

resource "azurerm_dev_test_global_vm_shutdown_schedule" "win" {
  for_each = local.shutdown_targets

  virtual_machine_id = each.value
  location           = azurerm_resource_group.rg.location
  enabled            = true

  daily_recurrence_time = var.auto_shutdown_time
  timezone              = var.auto_shutdown_timezone

  notification_settings {
    enabled = false
  }

  tags = var.tags
}

# Firewall VM için de otomatik kapanma
resource "azurerm_dev_test_global_vm_shutdown_schedule" "fw" {
  virtual_machine_id = azurerm_linux_virtual_machine.fw.id
  location           = azurerm_resource_group.rg.location
  enabled            = true

  daily_recurrence_time = var.auto_shutdown_time
  timezone              = var.auto_shutdown_timezone

  notification_settings {
    enabled = false
  }

  tags = var.tags
}

# Abonelik bütçe alarmı (e-posta girildiyse)
data "azurerm_subscription" "current" {}

resource "azurerm_consumption_budget_subscription" "lab" {
  count = length(var.budget_contact_emails) > 0 ? 1 : 0

  name            = "${var.prefix}-budget"
  subscription_id = data.azurerm_subscription.current.id

  amount     = var.budget_amount
  time_grain = "Monthly"

  time_period {
    start_date = formatdate("YYYY-MM-01'T'00:00:00'Z'", timestamp())
  }

  notification {
    enabled        = true
    threshold      = 50
    operator       = "GreaterThanOrEqualTo"
    contact_emails = var.budget_contact_emails
  }

  notification {
    enabled        = true
    threshold      = 80
    operator       = "GreaterThanOrEqualTo"
    contact_emails = var.budget_contact_emails
  }

  lifecycle {
    ignore_changes = [time_period]
  }
}
