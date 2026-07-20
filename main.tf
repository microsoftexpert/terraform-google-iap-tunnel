# main.tf — terraform-google-iap-tunnel
#
# Standalone module (per this suite's design conventions): single keystone resource `this`, no natural
# for_each-managed child collection. This module manages ONLY the IAP TCP forwarding destination
# group — it never creates the companion firewall rule allowing ingress from IAP's fixed source
# range (35.235.240.0/20), which remains a separate, required terraform-google-firewall-policy resource.
# See variables.tf header comment / SCOPE.md / README for the full callout.

resource "google_iap_tunnel_dest_group" "this" {
 group_name = var.group_name

 cidrs = var.cidrs
 fqdns = var.fqdns

 region = try(var.region, null)
 deletion_policy = var.deletion_policy

 dynamic "timeouts" {
 for_each = var.timeouts != null ? [var.timeouts]: []
 content {
 create = try(timeouts.value.create, null)
 update = try(timeouts.value.update, null)
 delete = try(timeouts.value.delete, null)
 }
 }
}
