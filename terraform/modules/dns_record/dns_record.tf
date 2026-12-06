locals {
  fqdn = var.name == "" ? var.zone.name : "${var.name}.${var.zone.name}"
}

resource "aws_route53_record" "record" {
  zone_id = var.zone.id
  name    = local.fqdn
  type    = var.type
  ttl     = var.ttl
  records = var.records

  lifecycle {
    precondition {
      condition     = !endswith(var.name, ".") && !endswith(var.name, var.zone.name)
      error_message = "dns_record names are relative to the zone: use \"www\", not \"www.example.com\", and \"\" for the apex."
    }
  }
}

output "fqdn" {
  description = "The record's fully qualified name."
  value       = local.fqdn
}
