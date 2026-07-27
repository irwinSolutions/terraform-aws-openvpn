data "aws_region" "current" {}

# Phase 6 spike: ECS-optimized Amazon Linux 2023 (was amzn2-ami-ecs-hvm* + name_regex .+-ebs$).
# Prefer SSM recommended image_id — AL2023 standard AMI names do NOT end in -ebs, so the old
# name_regex would match zero images. Architecture: x86_64 default path; arm64 uses /arm64/.
locals {
  ecs_optimized_ami_ssm = var.architecture == "arm64" ? (
    "/aws/service/ecs/optimized-ami/amazon-linux-2023/arm64/recommended/image_id"
    ) : (
    "/aws/service/ecs/optimized-ami/amazon-linux-2023/recommended/image_id"
  )
}

data "aws_ssm_parameter" "ecs_ami_al2023" {
  name = local.ecs_optimized_ami_ssm
}

# Optional name-filter discovery (kept for debugging / compare). Not used by launch template.
# Filter would be: name = "al2023-ami-ecs-hvm*" — do NOT require suffix -ebs.
data "aws_ami" "amzn" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-ecs-hvm-*"]
  }

  filter {
    name   = "architecture"
    values = [var.architecture]
  }
}

data "aws_caller_identity" "current" {}
