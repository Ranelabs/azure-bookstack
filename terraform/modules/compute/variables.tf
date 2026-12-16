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
  description = "App subnet for the VM"
}

variable "ssh_public_key" {
  type        = string
  description = "Public half of the admin SSH key"
}

variable "vm_size" {
  type    = string
  default = "Standard_B2s"
}
