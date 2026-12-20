variable "resource_group_name" {
  type        = string
  description = "Resource group for the network"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "tags" {
  type        = map(string)
  description = "Tags required by Azure Policy"
}

variable "admin_ip_cidrs" {
  type        = list(string)
  description = "Your public IP in CIDR form, allowed to SSH"
}