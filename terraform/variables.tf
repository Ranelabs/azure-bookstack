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

variable "deployer_object_id" {
  type        = string
  description = "Object ID of the human admin who can manage Key Vault secrets"
}

variable "ci_object_id" {
  type        = string
  description = "Object ID of the GitHub Actions service principal"
}
