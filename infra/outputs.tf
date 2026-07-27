output "resource_group_name" {
  value       = azurerm_resource_group.rg.name
  description = "Name of the resource group."
}

output "traffic_manager_fqdn" {
  value       = azurerm_traffic_manager_profile.tm.fqdn
  description = "Traffic Manager FQDN."
}

output "traffic_manager_url" {
  value       = "http://${azurerm_traffic_manager_profile.tm.fqdn}"
  description = "Traffic Manager URL for routing test."
}

output "primary_app_name" {
  value       = module.region_a.app_name
  description = "Primary App Service name."
}

output "primary_app_url" {
  value       = module.region_a.app_url
  description = "Primary App Service direct URL."
}

output "secondary_app_name" {
  value       = module.region_b.app_name
  description = "Secondary App Service name."
}

output "secondary_app_url" {
  value       = module.region_b.app_url
  description = "Secondary App Service direct URL."
}

output "sql_failover_group_endpoint" {
  value       = "${azurerm_mssql_failover_group.fg.name}.database.windows.net"
  description = "Read-write listener endpoint for the SQL failover group."
}

output "grafana_endpoint" {
  value       = azurerm_dashboard_grafana.grafana.endpoint
  description = "Endpoint URL for Azure Managed Grafana workspace."
}
