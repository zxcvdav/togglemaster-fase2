variable "queue_name" { type = string }

resource "aws_sqs_queue" "this" {
  name                      = var.queue_name
  message_retention_seconds = 345600
}

output "queue_url" { value = aws_sqs_queue.this.url }
