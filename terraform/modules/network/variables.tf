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