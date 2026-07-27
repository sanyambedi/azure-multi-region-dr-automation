resource "azurerm_service_plan" "plan" {
  name                = "${var.name_prefix}-plan-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "B1"
}

resource "azurerm_linux_web_app" "app" {
  name                = "${var.name_prefix}-dr-app-${var.suffix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.plan.id

  site_config {
    application_stack {
      node_version = "20-lts"
    }
    app_command_line = "node server.js"
  }

  app_settings = {
    "WEBSITES_PORT" = "8080"
  }
}
