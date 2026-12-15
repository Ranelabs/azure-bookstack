variable "resource_group_name" {
  type = string
}

variable "location" {
  type = string
}

variable "tags" {
  type = map(string)
}

variable "subnet_id" {
  type        = string
  description = "Delegated database subnet"
}

variable "vnet_id" {
  type        = string
  description = "Network to link private DNS to"
}