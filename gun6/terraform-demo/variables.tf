variable "profile" {
  description = "AWS CLI profili (SSO). Bos birakilirsa varsayilan profil."
  type        = string
  default     = null
}

variable "egitmen_ip" {
  description = "Egitmenin cikis IP'si (/32). YALNIZCA guvenlik_grubu_id bos birakilip Terraform kendi grubunu yaratirken kullanilir: SSH o gruba sadece bu IP'den acilir. Var olan grup kullaniliyorsa gerekmez."
  type        = string
  default     = ""
  validation {
    condition     = var.egitmen_ip == "" || can(regex("/32$", var.egitmen_ip))
    error_message = "egitmen_ip bos olmali ya da /32 ile bitmeli, ornegin 203.0.113.10/32."
  }
}

variable "vpc_id" {
  description = "Sunucularin konacagi VPC. Egitim icin ag tasarlamiyoruz; var olan kullaniliyor."
  type        = string
}

variable "subnet_id" {
  description = "Alt ag. Bos birakilirsa VPC'nin ilk alt agi; genel IP icin IGW'li olmali."
  type        = string
  default     = ""
}

variable "guvenlik_grubu_id" {
  description = "Var olan guvenlik grubu. Bos birakilirsa Terraform egitmen IP'sine kisitli bir grup yaratir."
  type        = string
  default     = ""
}

variable "ami_id" {
  description = "Image kimligi. Bos birakilirsa bolgedeki guncel Ubuntu 24.04 secilir."
  type        = string
  default     = ""
}

variable "anahtar_adi" {
  description = "AWS'deki key pair adi. Ozel anahtar dosyasi Ansible'da kullanilir."
  type        = string
  default     = "lab-anahtar"
}

variable "makine_tipi" {
  description = "Egitim icin en kucuk makine."
  type        = string
  default     = "t3.micro"
}

variable "environment" {
  description = "Environment etiketi; dinamik envanter bununla filtreler."
  type        = string
  default     = "egitim"
}

variable "sunucular" {
  description = "Sunucu haritasi: ad -> rol. for_each bunun uzerinde doner."
  type = map(object({
    rol = string
  }))
  default = {
    "web-01" = { rol = "web" }
    "web-02" = { rol = "web" }
    "db-01"  = { rol = "db" }
  }
}
