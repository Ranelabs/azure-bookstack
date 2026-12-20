variable "location" { type = string }
variable "resource_group_name" { type = string }
variable "tags" { type = map(string) }
variable "vm_principal_id" { type = string }

variable "db_password" {
  type      = string
  sensitive = true
}

variable "deployer_object_id" { type = string }
variable "ci_object_id" { type = string }
