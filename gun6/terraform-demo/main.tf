# Ubuntu 24.04 imaji, bolgeye gore. ID elle yazilmaz: her bolgede farkli,
# her guncellemede degisir. Canonical'in hesap numarasi sabit.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"]
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

# Ag: var olan VPC kullaniliyor (vpc_id degiskeni); egitim icin ag tasarlamiyoruz.
# Sunucular bu VPC'nin bir alt agina konur; alt ag internete cikan (IGW'li)
# bir alt ag olmali, yoksa genel IP atansa da SSH ulasmaz.
data "aws_vpc" "secili" {
  id = var.vpc_id
}

data "aws_subnets" "secili" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.secili.id]
  }
}

resource "aws_instance" "sunucu" {
  for_each = var.sunucular

  ami           = local.ami_id
  instance_type = var.makine_tipi
  subnet_id     = local.subnet_id
  key_name      = var.anahtar_adi

  vpc_security_group_ids      = [local.guvenlik_grubu_id]
  associate_public_ip_address = true

  tags = {
    Name = each.key
    # KRITIK: Demo 9'da dinamik envanter bu etiketi Ansible grubu yapar.
    # web-01 ve web-02 -> "web" grubu, db-01 -> "db" grubu.
    Role = each.value.rol
    Tier = "dev"
  }
}

locals {
  # Kullanici AMI verdiyse onu, vermediyse bolgedeki guncel Ubuntu'yu kullan.
  ami_id = var.ami_id != "" ? var.ami_id : data.aws_ami.ubuntu.id
  # Verilen guvenlik grubu, yoksa Terraform'un yarattigi (count=1 oldugu icin [0]).
  guvenlik_grubu_id = var.guvenlik_grubu_id
  # Verilen alt ag, yoksa VPC'nin ilk alt agi.
  subnet_id = var.subnet_id != "" ? var.subnet_id : data.aws_subnets.secili.ids[0]
}
