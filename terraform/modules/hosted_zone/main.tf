terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "repo" {
  type = string
}

variable "env" {
  type = string
}

variable "env-suffix" {
  type = string
}

variable "name" {
  type    = string
  default = "example.com"
}