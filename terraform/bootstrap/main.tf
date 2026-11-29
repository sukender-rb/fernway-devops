# ---------------------------------------------------------------------------
# BOOTSTRAP — run this ONCE per AWS account, before anything else.
#
# It creates the two things every other Terraform folder depends on:
#   1. An S3 bucket that stores Terraform's "state" (its memory of what it
#      has built), so the state isn't only on your laptop.
#   2. A monthly budget that emails you when spending gets close to a limit.
#
# This folder keeps its OWN state locally (terraform.tfstate here, which is
# gitignored). That's normal: something has to create the bucket before the
# bucket can store state. It's tiny and rarely changes.
# ---------------------------------------------------------------------------

terraform {
  required_version = ">= 1.10.0" # 1.10+ can lock state using S3 alone

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.50"
    }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project   = "fernway"
      ManagedBy = "terraform"
      Component = "bootstrap"
    }
  }
}

# Who am I logged in as? Used to make the bucket name unique, because S3
# bucket names must be unique across ALL AWS accounts in the world.
data "aws_caller_identity" "current" {}

locals {
  state_bucket_name = "fernway-terraform-state-${data.aws_caller_identity.current.account_id}"
}

# --- 1. The state bucket ---------------------------------------------------

resource "aws_s3_bucket" "tf_state" {
  bucket = local.state_bucket_name

  # Stops `terraform destroy` here from deleting the bucket (and with it the
  # record of everything you've built). Remove this line only on purpose.
  lifecycle {
    prevent_destroy = true
  }
}

# Versioning keeps every old copy of the state file. If a state file ever
# gets corrupted or overwritten, you can restore the previous version.
resource "aws_s3_bucket_versioning" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  versioning_configuration {
    status = "Enabled"
  }
}

# State files contain sensitive values (like the DB password), so encrypt
# them at rest.
resource "aws_s3_bucket_server_side_encryption_configuration" "tf_state" {
  bucket = aws_s3_bucket.tf_state.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Make it impossible to accidentally make this bucket public.
resource "aws_s3_bucket_public_access_block" "tf_state" {
  bucket                  = aws_s3_bucket.tf_state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# --- 2. Budget alert ---------------------------------------------------------

# Emails you at 80% of the limit (actual spend) and when AWS FORECASTS you'll
# go over 100% this month — so you hear about it before the bill, not after.
resource "aws_budgets_budget" "monthly" {
  name         = "fernway-monthly-budget"
  budget_type  = "COST"
  limit_amount = var.monthly_budget_usd
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 80
    threshold_type             = "PERCENTAGE"
    notification_type          = "ACTUAL"
    subscriber_email_addresses = [var.alert_email]
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = [var.alert_email]
  }
}
