variable "region" {
  type    = string
  default = "ap-southeast-2"
}

variable "profile" {
  type    = string
  default = "gitops-paved-road-deployer"
}

variable "name" {
  type    = string
  default = "gpr"
}

variable "kubernetes_version" {
  type    = string
  default = "1.35"
}
