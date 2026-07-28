data "aws_region" "current" {}
data "aws_caller_identity" "current" {}

# Phase 6: ECS host AMI is pinned via var.ecs_ami_id (default: AL2023 ECS x86_64
# ami-0515ca82e3ee525b2 in ap-southeast-2). Do not bind image_id to SSM "recommended"
# at plan time — that causes surprise VPN host recycles when AWS publishes a new AMI.
# To bump: change the variable default (or pass ecs_ami_id) in an explicit PR + window.
