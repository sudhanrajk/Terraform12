output "instance1_id" {
  value = aws_instance.Master.id
}

output "instance2_id" {
  value = aws_instance.Slave.id
}

output "instance3_id" {
  value = aws_instance.Node.id
}

output "zone_name_servers" {
  value = aws_route53_zone.getsudhan_zone.name_servers
}

