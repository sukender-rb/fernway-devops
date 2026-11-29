output "state_bucket_name" {
  description = "Pass this to `terraform init` in environments/dev (see terraform/README.md)."
  value       = aws_s3_bucket.tf_state.bucket
}
