locals {
  zone_name = var.is-prod ? var.name : "${var.env}.${var.name}"
}

# Creates only the zone. Route 53 creates the apex NS and SOA records itself,
# and this module leaves them alone.
resource "aws_route53_zone" "zone" {
  name              = local.zone_name
  comment           = var.comment
  delegation_set_id = var.delegation_set_id
  force_destroy     = false

  tags = {
    Repo        = var.repo
    Environment = var.env
  }
}

output "zone" {
  description = "The zone's id and name, to pass straight into dns_record and dns_alias."
  value = {
    id   = aws_route53_zone.zone.zone_id
    name = aws_route53_zone.zone.name
  }
}

output "name_servers" {
  description = "The zone's nameservers, without trailing dots."
  value       = tolist([for ns in aws_route53_zone.zone.name_servers : trimsuffix(ns, ".")])
}
