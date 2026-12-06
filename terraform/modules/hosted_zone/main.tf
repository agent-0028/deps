terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "name" {
  type        = string
  description = "The base zone name, such as example.com. Prod uses it as is; other environments get a subdomain of it, <env>.<name>."
}

variable "env" {
  type        = string
  description = "The environment, from the config module. Tags the zone, and names the subdomain outside prod."
}

variable "is-prod" {
  type        = bool
  description = "Whether this is prod, from the config module's is-prod output."
}

variable "repo" {
  type        = string
  description = "The repo that manages the zone, for its Repo tag."
}

variable "delegation_set_id" {
  type        = string
  default     = null
  description = "A reusable delegation set for the zone's nameservers. It can only be set when the zone is created, so changing it replaces the zone."
}

variable "comment" {
  type        = string
  default     = "Managed by Terraform"
  description = "The zone's comment."
}
