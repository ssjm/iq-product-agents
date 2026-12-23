mock_provider "aws" {
  mock_data "aws_ssm_parameter" {
    defaults = { value = "ami-0123456789abcdef0" }
  }
}

variables {
  subnet_id = "subnet-0123456789abcdef0"
}

run "ssm_only" {
  command = plan
  assert {
    condition     = length(aws_vpc_security_group_ingress_rule.ssh) == 0
    error_message = "SSH must default to off"
  }
}

run "single_ip" {
  command = plan
  variables {
    ssh = { key_name = "example", client_ip = "203.0.113.10" }
  }
  assert {
    condition     = aws_vpc_security_group_ingress_rule.ssh[0].cidr_ipv4 == "203.0.113.10/32" && aws_instance.host.key_name == "example"
    error_message = "SSH must be restricted to one IPv4 address"
  }
}

run "reject_open_access" {
  command = plan
  variables {
    ssh = { key_name = "example", client_ip = "0.0.0.0/0" }
  }
  expect_failures = [var.ssh]
}
