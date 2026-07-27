terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }

  # Uncomment & configure the remote backend for CI/CD state persistence:
  # backend "azurerm" {
  #   resource_group_name  = "tfstate-rg"
  #   storage_account_name = "<YOUR_STORAGE_ACCOUNT_NAME>"
  #   container_name       = "tfstate"
  #   key                  = "dr-project.tfstate"
  # }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

data "azurerm_subscription" "current" {}

# Random suffix for globally unique Azure resource names
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Main Resource Group
resource "azurerm_resource_group" "rg" {
  name     = var.resource_group_name
  location = var.location_primary
}

# Region A (Primary Region)
module "region_a" {
  source              = "./modules/region"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location_primary
  name_prefix         = "primary"
  suffix              = random_string.suffix.result
}

# Region B (Secondary Region)
module "region_b" {
  source              = "./modules/region"
  resource_group_name = azurerm_resource_group.rg.name
  location            = var.location_secondary
  name_prefix         = "secondary"
  suffix              = random_string.suffix.result
}

# -----------------------------------------------------------------------------
# Database with Geo-Replication (Azure SQL Failover Group)
# -----------------------------------------------------------------------------
resource "azurerm_mssql_server" "primary" {
  name                         = "dr-sql-primary-${random_string.suffix.result}"
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = var.location_primary
  version                      = "12.0"
  administrator_login          = "sqladmin"
  administrator_login_password = var.sql_password
}

resource "azurerm_mssql_database" "db" {
  name      = "drdb"
  server_id = azurerm_mssql_server.primary.id
  sku_name  = "Basic"
}

resource "azurerm_mssql_server" "secondary" {
  name                         = "dr-sql-secondary-${random_string.suffix.result}"
  resource_group_name          = azurerm_resource_group.rg.name
  location                     = var.location_secondary
  version                      = "12.0"
  administrator_login          = "sqladmin"
  administrator_login_password = var.sql_password
}

resource "azurerm_mssql_failover_group" "fg" {
  name      = "dr-failover-group-${random_string.suffix.result}"
  server_id = azurerm_mssql_server.primary.id
  databases = [azurerm_mssql_database.db.id]

  partner_server {
    id = azurerm_mssql_server.secondary.id
  }

  read_write_endpoint_failover_policy {
    mode          = "Automatic"
    grace_minutes = 60
  }
}

# -----------------------------------------------------------------------------
# Azure Traffic Manager (Global Load Balancing / Failover)
# -----------------------------------------------------------------------------
resource "azurerm_traffic_manager_profile" "tm" {
  name                   = "dr-project-tm-${random_string.suffix.result}"
  resource_group_name    = azurerm_resource_group.rg.name
  traffic_routing_method = "Priority"

  dns_config {
    relative_name = "dr-project-demo-${random_string.suffix.result}"
    ttl           = 30
  }

  monitor_config {
    protocol                     = "HTTP"
    port                         = 80
    path                         = "/health"
    interval_in_seconds          = 10
    timeout_in_seconds           = 5
    tolerated_number_of_failures = 2
  }
}

# Traffic Manager External Endpoints (Compatible with B1 SKU Web Apps)
resource "azurerm_traffic_manager_external_endpoint" "primary" {
  name              = "primary-endpoint"
  profile_id        = azurerm_traffic_manager_profile.tm.id
  target            = module.region_a.app_hostname
  priority          = 1
  endpoint_location = var.location_primary
}

resource "azurerm_traffic_manager_external_endpoint" "secondary" {
  name              = "secondary-endpoint"
  profile_id        = azurerm_traffic_manager_profile.tm.id
  target            = module.region_b.app_hostname
  priority          = 2
  endpoint_location = var.location_secondary
}

# -----------------------------------------------------------------------------
# Azure Managed Grafana (Live Health Monitoring)
# -----------------------------------------------------------------------------
resource "azurerm_dashboard_grafana" "grafana" {
  name                  = "dr-grafana-${random_string.suffix.result}"
  resource_group_name   = azurerm_resource_group.rg.name
  location              = azurerm_resource_group.rg.location
  sku                   = "Standard"
  grafana_major_version = "12"

  identity {
    type = "SystemAssigned"
  }
}

resource "azurerm_monitor_data_collection_endpoint" "dce" {
  name                = "dr-project-dce-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
}

# Assign Monitoring Reader permission to Grafana System Identity
resource "azurerm_role_assignment" "grafana_monitor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Monitoring Reader"
  principal_id         = azurerm_dashboard_grafana.grafana.identity[0].principal_id
}
