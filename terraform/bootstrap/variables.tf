variable "aws_region" {
  description = "Region for the state bucket. Keep it the same as your app."
  type        = string
  default     = "eu-west-1"
}

variable "alert_email" {
  description = "Where budget alerts are emailed."
  type        = string
}

variable "monthly_budget_usd" {
  description = "Monthly spending limit in USD that triggers the alert emails."
  type        = string
  default     = "50"
}
