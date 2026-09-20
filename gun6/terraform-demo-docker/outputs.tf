output "container_address" {
  value = "localhost:${var.container_port}"
}

output "image_id" {
  value = docker_image.nginx.image_id
}
