# Basic example — matches the README Quick Start.
#
# The caller's root module is responsible for configuring the `google` provider (ADC, WIF, or a
# service-account key per our authentication model); this example intentionally omits a
# `provider "google" {}` block for the same reason the module itself omits one.

terraform {
 required_version = ">= 1.12.0"

 required_providers {
 google = {
 source = "hashicorp/google"
 version = "~> 7.0"
 }
 }
}

module "bastion_tunnel_group" {
 source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

 group_name = "bastion-fleet"
 cidrs = ["10.10.1.0/24"]

 # REMINDER: this call alone does not grant network-layer tunnel access. A companion
 # terraform-google-firewall-policy rule allowing ingress from 35.235.240.0/20 on the target port is a
 # separate, required resource this module does not create — see the mandatory end-to-end
 # composition in the README's Example Library.
}

output "bastion_tunnel_group_id" {
 value = module.bastion_tunnel_group.id
}

output "bastion_tunnel_group_name" {
 value = module.bastion_tunnel_group.name
}
