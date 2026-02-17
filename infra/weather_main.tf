terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    time = {
      source  = "hashicorp/time"
      version = "~> 0.12"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# 1) S3 bucket
resource "aws_s3_bucket" "data" {
  bucket = "mollyliu-weather-data-hw"
}

# 2) Block all public access
resource "aws_s3_bucket_public_access_block" "data" {
  bucket                  = aws_s3_bucket.data.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# 3) Default encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "data" {
  bucket = aws_s3_bucket.data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

output "bucket_name" {
  value = aws_s3_bucket.data.bucket
}

# 开启 S3 桶的 EventBridge 通知功能
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket      = aws_s3_bucket.data.id
  eventbridge = true
}

