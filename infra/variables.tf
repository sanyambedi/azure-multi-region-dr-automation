variable "resource_group_name" {
  type        = string
  default     = "dr-project-rg"
  description = "The name of the main Resource Group."
}

variable "location_primary" {
  type        = string
  default     = "uaenorth"
  description = "Primary Azure region."
}

variable "location_secondary" {
  type        = string
  default     = "koreacentral"
  description = "Secondary Azure region for disaster recovery."
}

variable "sql_password" {
  type        = string
  sensitive   = true
  description = "Administrator password for Azure SQL Servers. Must meet Azure complexity requirements."
}
