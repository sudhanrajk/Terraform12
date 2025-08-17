provider "aws" {
  region = "ap-south-1"
}

# terraform import aws_key_pair.my_key RSA_DevOps

data "aws_ami" "ubuntu" {
  most_recent = true
  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
  owners = ["099720109477"] # Canonical (official Ubuntu)
}

# Create a DevOps VPC
resource "aws_vpc" "main_vpc" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "${var.project1_prefix}-VPC"
  }
}

# Create a Production VPC
resource "aws_vpc" "prod_vpc" {
  cidr_block = "10.1.0.0/16"
  tags = {
    Name = "${var.project2_prefix}-VPC"
  }
}

# Subnets for Main VPC
resource "aws_subnet" "main_public_subnet_1" {
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = "10.0.0.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "ap-south-1a"
  tags                    = { Name = "${var.project1_prefix}-Public-sn1" }
}

resource "aws_subnet" "main_public_subnet_2" {
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "ap-south-1b"
  tags                    = { Name = "${var.project1_prefix}-Public-sn2" }
}

resource "aws_subnet" "main_private_subnet" {
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = "10.0.2.0/24"
  map_public_ip_on_launch = false
  availability_zone       = "ap-south-1a"
  tags                    = { Name = "${var.project1_prefix}-Private-sn" }
}

# IGW, NAT, Route Tables for Main VPC
resource "aws_internet_gateway" "main_igw" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.project1_prefix}-Igw" }
}

resource "aws_route_table" "main_public_rt" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.project1_prefix}-Public-rt" }
}

resource "aws_route_table_association" "main_public_assoc1" {
  subnet_id      = aws_subnet.main_public_subnet_1.id
  route_table_id = aws_route_table.main_public_rt.id
}

resource "aws_route_table_association" "main_public_assoc2" {
  subnet_id      = aws_subnet.main_public_subnet_2.id
  route_table_id = aws_route_table.main_public_rt.id
}

resource "aws_route" "main_public_internet_access" {
  route_table_id         = aws_route_table.main_public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.main_igw.id
}

resource "aws_eip" "main_nat_eip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "main_nat" {
  allocation_id = aws_eip.main_nat_eip.id
  subnet_id     = aws_subnet.main_public_subnet_1.id
  tags          = { Name = "${var.project1_prefix}-Nat" }
}

resource "aws_route_table" "main_private_rt" {
  vpc_id = aws_vpc.main_vpc.id
  tags   = { Name = "${var.project1_prefix}-Private-rt" }
}

resource "aws_route_table_association" "main_private_assoc" {
  subnet_id      = aws_subnet.main_private_subnet.id
  route_table_id = aws_route_table.main_private_rt.id
}

resource "aws_route" "main_private_nat_access" {
  route_table_id         = aws_route_table.main_private_rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.main_nat.id
}

# Subnets for Prod VPC
resource "aws_subnet" "prod_public_subnet_1" {
  vpc_id                  = aws_vpc.prod_vpc.id
  cidr_block              = "10.1.0.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = true
  tags = {
    Name = "${var.project2_prefix}-public-sn1"
  }
}

resource "aws_subnet" "prod_public_subnet_2" {
  vpc_id                  = aws_vpc.prod_vpc.id
  cidr_block              = "10.1.1.0/24"
  availability_zone       = "ap-south-1b"
  map_public_ip_on_launch = true
  tags = {
    Name = "${var.project2_prefix}-public-sn2"
  }
}

resource "aws_subnet" "prod_private_subnet" {
  vpc_id                  = aws_vpc.prod_vpc.id
  cidr_block              = "10.1.2.0/24"
  availability_zone       = "ap-south-1a"
  map_public_ip_on_launch = false
  tags = {
    Name = "${var.project2_prefix}-private-sn"
  }
}

# IGW, NAT, Route Tables for Production VPC
resource "aws_internet_gateway" "prod_igw" {
  vpc_id = aws_vpc.prod_vpc.id
  tags = {
    Name = "${var.project2_prefix}-igw"
  }
}

resource "aws_route_table" "prod_public_rt" {
  vpc_id = aws_vpc.prod_vpc.id
  tags = {
    Name = "${var.project2_prefix}-public-rt"
  }
}

resource "aws_route" "prod_public_route" {
  route_table_id         = aws_route_table.prod_public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.prod_igw.id
}

resource "aws_route_table_association" "prod_pub_assoc1" {
  subnet_id      = aws_subnet.prod_public_subnet_1.id
  route_table_id = aws_route_table.prod_public_rt.id
}

resource "aws_route_table_association" "prod_pub_assoc2" {
  subnet_id      = aws_subnet.prod_public_subnet_2.id
  route_table_id = aws_route_table.prod_public_rt.id
}

resource "aws_eip" "prod_nat_eip" {
  domain = "vpc"
}

resource "aws_nat_gateway" "prod_nat" {
  allocation_id = aws_eip.prod_nat_eip.id
  subnet_id     = aws_subnet.prod_public_subnet_1.id
  tags = {
    Name = "${var.project2_prefix}-nat"
  }
}

resource "aws_route_table" "prod_private_rt" {
  vpc_id = aws_vpc.prod_vpc.id
  tags = {
    Name = "${var.project2_prefix}-private-rt"
  }
}

resource "aws_route" "prod_private_route" {
  route_table_id         = aws_route_table.prod_private_rt.id
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.prod_nat.id
}

resource "aws_route_table_association" "prod_priv_assoc" {
  subnet_id      = aws_subnet.prod_private_subnet.id
  route_table_id = aws_route_table.prod_private_rt.id
}

# VPC Peering between main_vpc and prod_vpc

resource "aws_vpc_peering_connection" "peer" {
  vpc_id      = aws_vpc.main_vpc.id
  peer_vpc_id = aws_vpc.prod_vpc.id
  #  auto_accept = true
  peer_region = "ap-south-1"

  tags = {
    Name = "${var.project1_prefix}-vpc-peering"
  }
}

resource "aws_route" "main_to_prod" {
  route_table_id            = aws_route_table.main_private_rt.id
  destination_cidr_block    = aws_vpc.prod_vpc.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.peer.id
}

resource "aws_route" "prod_to_main" {
  route_table_id            = aws_route_table.prod_private_rt.id
  destination_cidr_block    = aws_vpc.main_vpc.cidr_block
  vpc_peering_connection_id = aws_vpc_peering_connection.peer.id
}

# Security Groups for Instances

resource "aws_security_group" "main_private_sg1" {
  name        = "${var.project1_prefix}-Master-sg"
  description = "Allow SSH inbound traffic from my Ip only"
  vpc_id      = aws_vpc.main_vpc.id
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "main_private_sg2" {
  name        = "${var.project1_prefix}-Slave-sg"
  description = "Allow SSH inbound traffic from my Ip only"
  vpc_id      = aws_vpc.main_vpc.id
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "prod_private_sg" {
  name        = "${var.project2_prefix}-Node-sg"
  description = "Allow SSH inbound traffic from my Ip only"
  vpc_id      = aws_vpc.prod_vpc.id
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


# Security Group for ALB

resource "aws_security_group" "main_alb_sg" {
  name        = "${var.project1_prefix}-alb-sg"
  description = "Allow HTTP inbound"
  vpc_id      = aws_vpc.main_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "prod_alb_sg" {
  name        = "${var.project2_prefix}-alb-sg"
  description = "Allow HTTP inbound"
  vpc_id      = aws_vpc.prod_vpc.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Key Pair details

#resource "aws_key_pair" "my_key" {
#  key_name   = "RSA_DevOps"
#  public_key = file("~/.ssh/RSA_DevOps.pub")
#}

# Attaching EC2 Instances to SSM Role

resource "aws_iam_instance_profile" "ssm_profile" {
  name = "SSMInstanceProfile"
  role = "SSMRole"
}

# EC2 Instances in Private Subnet

resource "aws_instance" "Master" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.main_private_subnet.id
  key_name                    = "RSA_DevOps"
  vpc_security_group_ids      = [aws_security_group.main_private_sg1.id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data                   = <<-EOF
              #!/bin/bash
              sudo apt update -y
              sudo apt install default-jdk -y
              sudo wget -O /etc/apt/keyrings/jenkins-keyring.asc \
              https://pkg.jenkins.io/debian-stable/jenkins.io-2023.key
              echo "deb [signed-by=/etc/apt/keyrings/jenkins-keyring.asc]" \
              https://pkg.jenkins.io/debian-stable binary/ | sudo tee \
              /etc/apt/sources.list.d/jenkins.list > /dev/null
              sudo apt-get update -y
              sudo apt-get install jenkins -y
              EOF
  tags = {
    Name = "${var.project1_prefix}-Master"
  }
}

resource "aws_instance" "Slave" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.main_private_subnet.id
  key_name                    = "RSA_DevOps"
  vpc_security_group_ids      = [aws_security_group.main_private_sg2.id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data                   = <<-EOF
              #!/bin/bash
              sudo apt update -y
              sudo apt install default-jdk -y
              EOF
  tags = {
    Name = "${var.project1_prefix}-Slave"
  }
}

resource "aws_instance" "Node" {
  ami                         = data.aws_ami.ubuntu.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.prod_private_subnet.id
  key_name                    = "RSA_DevOps"
  vpc_security_group_ids      = [aws_security_group.prod_private_sg.id]
  associate_public_ip_address = false
  iam_instance_profile        = aws_iam_instance_profile.ssm_profile.name
  user_data                   = <<-EOF
              #!/bin/bash
              sudo apt update -y
	      sudo apt install -y nodejs
              sudo apt install -y npm
              EOF
  tags = {
    Name = "${var.project2_prefix}-Node"
  }
}

# Target Group

resource "aws_lb_target_group" "main_tg" {
  name     = "${var.project1_prefix}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main_vpc.id

  tags = {
    Name = "${var.project1_prefix}-tg"

  }
  health_check {
    path                = "/"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

resource "aws_lb_target_group" "prod_tg" {
  name     = "${var.project2_prefix}-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.prod_vpc.id

  tags = {
    Name = "${var.project2_prefix}-tg"

  }

  health_check {
    path                = "/"
    protocol            = "HTTP"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

#  Attach EC2 Instances to Target Group

resource "aws_lb_target_group_attachment" "main_tg_attachment" {
  target_group_arn = aws_lb_target_group.main_tg.arn
  target_id        = aws_instance.Master.id
  port             = 8080
}

resource "aws_lb_target_group_attachment" "prod_tg_attachment" {
  target_group_arn = aws_lb_target_group.prod_tg.arn
  target_id        = aws_instance.Node.id
  port             = 3000
}

# Application Load Balancer

resource "aws_lb" "main_alb" {
  name               = "${var.project1_prefix}-ALB"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.main_alb_sg.id]
  subnets            = [aws_subnet.main_public_subnet_1.id, aws_subnet.main_public_subnet_2.id]
  tags = {
    Name = "${var.project1_prefix}-ALB"

  }
}

resource "aws_lb" "prod_alb" {
  name               = "${var.project2_prefix}-ALB"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.prod_alb_sg.id]
  subnets            = [aws_subnet.prod_public_subnet_1.id, aws_subnet.prod_public_subnet_2.id]
  tags = {
    Name = "${var.project2_prefix}-ALB"

  }
}

# ALB Listener (HTTP)

resource "aws_lb_listener" "main_http_listener" {
  load_balancer_arn = aws_lb.main_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main_tg.arn
  }
}

resource "aws_lb_listener" "prod_http_listener" {
  load_balancer_arn = aws_lb.prod_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.prod_tg.arn
  }
}

# Create a new Hosted Zone for getsudhan.info

resource "aws_route53_zone" "getsudhan_zone" {
  name = "getsudhan.info"
}

# Route 53 A Records

resource "aws_route53_record" "main_alb_dns" {
  zone_id = aws_route53_zone.getsudhan_zone.zone_id
  name    = "devops.getsudhan.info"
  type    = "A"

  alias {
    name                   = aws_lb.main_alb.dns_name
    zone_id                = aws_lb.main_alb.zone_id
    evaluate_target_health = true
  }
}

resource "aws_route53_record" "prod_alb_dns" {
  zone_id = aws_route53_zone.getsudhan_zone.zone_id
  name    = "node.getsudhan.info"
  type    = "A"

  alias {
    name                   = aws_lb.prod_alb.dns_name
    zone_id                = aws_lb.prod_alb.zone_id
    evaluate_target_health = true
  }
}

# Request Certificate (ACM)

resource "aws_acm_certificate" "getsudhan_cert" {
  domain_name       = "*.getsudhan.info"
  validation_method = "DNS"
  # subject_alternative_names = ["*.getsudhan.info"]

  lifecycle {
    create_before_destroy = true
  }
}

# Create DNS validation record

resource "aws_route53_record" "cert_validation" {
  for_each = {
    for dvo in aws_acm_certificate.getsudhan_cert.domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      type   = dvo.resource_record_type
      record = dvo.resource_record_value
    }
  }

  name    = each.value.name
  type    = each.value.type
  zone_id = aws_route53_zone.getsudhan_zone.zone_id
  records = [each.value.record]
  ttl     = 300
}

# Wait for Validation

#resource "aws_acm_certificate_validation" "getsudhan_validation" {
#  certificate_arn         = aws_acm_certificate.getsudhan_cert.arn
#  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
#}

# Create ALB HTTPS Listener

#resource "aws_lb_listener" "main_https_listener" {
#  load_balancer_arn = aws_lb.main_alb.arn
#  port              = 443
#  protocol          = "HTTPS"
#  ssl_policy        = "ELBSecurityPolicy-2016-08"
#  certificate_arn   = aws_acm_certificate_validation.getsudhan_validation.certificate_arn

#  default_action {
#    type             = "forward"
#    target_group_arn = aws_lb_target_group.main_tg.arn
#  }
#}

#resource "aws_lb_listener" "prod_https_listener" {
#  load_balancer_arn = aws_lb.prod_alb.arn
#  port              = 443
#  protocol          = "HTTPS"
#  ssl_policy        = "ELBSecurityPolicy-2016-08"
#  certificate_arn   = aws_acm_certificate_validation.getsudhan_validation.certificate_arn

#  default_action {
#    type             = "forward"
#    target_group_arn = aws_lb_target_group.prod_tg.arn
#  }
#}

