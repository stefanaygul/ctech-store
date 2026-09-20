variable "surum" {
  description = "Docker imajinin versiyonu."
  type        = string
  default     = "1.0"
}

variable "container_name" {
  description = "Docker container adi."
  type        = string
  default     = "web"
}

variable "container_port" {
  description = "Docker container portu."
  type        = number
  default     = 8090
}
