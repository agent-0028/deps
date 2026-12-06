locals {
  fqdn = var.name == "" ? var.zone.name : "${var.name}.${var.zone.name}"
}

resource "aws_route53_record" "record" {
  zone_id = var.zone.id
  name    = local.fqdn
  type    = "A"

  alias {
    name                   = var.alias.name
    zone_id                = var.alias.zone_id
    evaluate_target_health = var.alias.evaluate_target_health
  }

  lifecycle {
    precondition {
      condition     = !endswith(var.name, ".") && !endswith(var.name, var.zone.name)
      error_message = "dns_alias names are relative to the zone: use \"www\", not \"www.example.com\", and \"\" for the apex."
    }
  }
}

output "fqdn" {
  description = "The record's fully qualified name, usable as another alias's target."
  value       = local.fqdn
}
