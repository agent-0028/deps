terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "zone" {
  type = object({
    id   = string
    name = string
  })
  description = "The zone to create the record in, usually hosted_zone's zone output."
}

variable "name" {
  type        = string
  description = "The record name relative to the zone, such as www. Use an empty string for the zone apex."
}

variable "alias" {
  type = object({
    name                   = string
    zone_id                = string
    evaluate_target_health = optional(bool, false)
  })
  description = "The alias target: its DNS name and hosted zone ID, such as an S3 website endpoint or another record's fqdn."
}
