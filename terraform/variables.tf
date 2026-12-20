variable "admin_ips" {
  type        = list(string)
  description = "Admin public IP in CIDR form"
}
variable "alert_email" {
  type        = string
  description = "Email address for Azure Monitor alerts"
}

variable "ssh_public_key" {
  type        = string
  description = "SSH public key for the VM admin user"
}
