variable "resource_group_name" {
  type = string
}

variable "tags" {
  type = map(string)
}

variable "alert_email" {
  type        = string
  description = "Where alerts are sent"
}

variable "vm_id" {
  type = string
}

variable "db_server_id" {
  type = string
}
