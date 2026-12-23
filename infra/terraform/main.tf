terraform {
  required_version = ">= 1.7"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "ap-northeast-1"
}

variable "subnet_id" {
  description = "Existing Tokyo public subnet with an internet gateway route"
  type        = string
}

variable "instance_type" {
  type    = string
  default = "t3.medium"
}

variable "volume_size" {
  type    = number
  default = 50
}

data "aws_subnet" "selected" {
  id = var.subnet_id
}

data "aws_ssm_parameter" "ubuntu" {
  name = "/aws/service/canonical/ubuntu/server/24.04/stable/current/amd64/hvm/ebs-gp3/ami-id"
}

resource "aws_security_group" "host" {
  name_prefix = "iq-product-agents-"
  vpc_id      = data.aws_subnet.selected.vpc_id
  description = "SSM and optional SSH from a single IPv4 address"
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_role" "host" {
  name_prefix = "iq-product-agents-"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.host.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "host" {
  name_prefix = "iq-product-agents-"
  role        = aws_iam_role.host.name
}

resource "aws_instance" "host" {
  key_name                    = var.ssh == null ? null : var.ssh.key_name
  ami                         = data.aws_ssm_parameter.ubuntu.value
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.host.id]
  iam_instance_profile        = aws_iam_instance_profile.host.name
  user_data                   = file("${path.module}/setup.sh")
  depends_on                  = [aws_iam_role_policy_attachment.ssm]

  metadata_options {
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = var.volume_size
    encrypted   = true
  }

  lifecycle {
    prevent_destroy = true
    ignore_changes  = [ami]
  }

  tags = { Name = "iq-product-agents" }
}

output "instance_id" {
  value = aws_instance.host.id
}

variable "ssh" {
  description = "Optional existing EC2 key pair and a single client IPv4 address without CIDR suffix"
  type = object({
    key_name  = string
    client_ip = string
  })
  default = null
  validation {
    condition = var.ssh == null ? true : try(
      length(trimspace(var.ssh.key_name)) > 0 &&
      cidrnetmask("${var.ssh.client_ip}/32") == "255.255.255.255",
      false
    )
    error_message = "Provide an EC2 key pair name and one IPv4 address without /32."
  }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  count             = var.ssh == null ? 0 : 1
  security_group_id = aws_security_group.host.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = "${var.ssh.client_ip}/32"
}

output "public_ip" {
  value = aws_instance.host.public_ip
}

# Only metadata in state. Populate the first version outside Terraform.
resource "aws_secretsmanager_secret" "paperclip" {
  name_prefix = "iq-product-agents/paperclip-"
  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_iam_role_policy" "paperclip" {
  role = aws_iam_role.host.id
  name = "read-paperclip"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = "secretsmanager:GetSecretValue"
      Resource = aws_secretsmanager_secret.paperclip.arn
    }]
  })
}

output "secret_arn" {
  value = aws_secretsmanager_secret.paperclip.arn
}
