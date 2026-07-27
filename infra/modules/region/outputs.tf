output "app_id" {
  value       = azurerm_linux_web_app.app.id
  description = "Resource ID of the Linux Web App."
}

output "app_name" {
  value       = azurerm_linux_web_app.app.name
  description = "Name of the Linux Web App."
}

output "app_hostname" {
  value       = azurerm_linux_web_app.app.default_hostname
  description = "Default hostname of the Linux Web App."
}

output "app_url" {
  value       = "https://${azurerm_linux_web_app.app.default_hostname}"
  description = "HTTPS URL of the Linux Web App."
}
