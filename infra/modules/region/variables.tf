variable "resource_group_name" {
  type        = string
  description = "The name of the resource group."
}

variable "location" {
  type        = string
  description = "Azure region location."
}

variable "name_prefix" {
  type        = string
  description = "Prefix for resources created by this module."
}

variable "suffix" {
  type        = string
  description = "Random suffix for globally unique resource names."
}
