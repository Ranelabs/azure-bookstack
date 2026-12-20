variable "admin_ips" {
  type        = list(string)
  description = "Admin public IP in CIDR form"
}
variable "alert_email" {
  type        = string
  description = "Email address for Azure Monitor alerts"
}
