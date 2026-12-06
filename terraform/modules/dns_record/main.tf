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

variable "type" {
  type        = string
  description = "The record type, such as A, CNAME, TXT, or NS."
}

variable "records" {
  type        = list(string)
  description = "The record values."
}

variable "ttl" {
  type        = number
  default     = 300
  description = "The record's TTL in seconds."
}
