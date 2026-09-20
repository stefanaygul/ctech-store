# Ciktilar: Demo 3'te elle envantere yazilacak adresler ve hazir SSH komutlari.
output "sunucular" {
  description = "Sunucu adi -> genel IP"
  value = {
    for ad, s in aws_instance.sunucu : ad => s.public_ip
  }
}

output "roller" {
  description = "Sunucu adi -> rol etiketi (Demo 9'da grup olacak)"
  value = {
    for ad, s in aws_instance.sunucu : ad => s.tags["Role"]
  }
}

output "ssh_komutlari" {
  description = "Kopyala-yapistir SSH"
  value = [
    for ad, s in aws_instance.sunucu :
    "ssh -i ~/.ssh/${var.anahtar_adi}.pem ubuntu@${s.public_ip}   # ${ad}"
  ]
}
