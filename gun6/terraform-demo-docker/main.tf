resource "docker_image" "nginx" {
  name = "terraform-demo-docker:${var.surum}"
  build {
    context = "."
    tag     = ["terraform-demo-docker:${var.surum}"]
  }
  triggers = {
    dockerfile = filesha256("${path.module}/Dockerfile")
    index      = filesha256("${path.module}/index.html")
  }
}

resource "docker_container" "web" {
  name  = var.container_name
  image = docker_image.nginx.image_id
  ports {
    internal = 80
    external = var.container_port
  }
}
