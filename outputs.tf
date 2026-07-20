# outputs.tf — terraform-google-iap-tunnel
#
# id leads, then name. This resource exposes no distinct self_link (confirmed live schema — see
# variables.tf header comment), so id/name are the only identity outputs.

output "id" {
 description = "google_iap_tunnel_dest_group.this id — projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}."
 value = google_iap_tunnel_dest_group.this.id
}

output "name" {
 description = "google_iap_tunnel_dest_group.this full resource name (no distinct self_link is exposed by this resource's schema)."
 value = google_iap_tunnel_dest_group.this.name
}
