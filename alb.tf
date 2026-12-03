# -------------------------
# Application Load Balancer
# -------------------------
resource "aws_lb" "devops" {
  name               = "${var.project_name}-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  tags = {
    Name = "${var.project_name}-alb"
  }
}

# -------------------------
# Target Group: SonarQube
# -------------------------
resource "aws_lb_target_group" "sonarqube" {
  name        = "${var.project_name}-sonar-tg"
  port        = 9000
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.devops.id

  health_check {
    enabled             = true
    protocol            = "HTTP"
    path                = "/"
    port                = "traffic-port"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.project_name}-sonarqube-tg"
  }
}

resource "aws_lb_target_group_attachment" "sonarqube" {
  target_group_arn = aws_lb_target_group.sonarqube.arn
  target_id        = aws_instance.machine2.id
  port             = 9000
}

# -------------------------
# Target Group: Nexus Repository
# -------------------------
resource "aws_lb_target_group" "nexus" {
  name        = "${var.project_name}-nexus-tg"
  port        = 8081
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.devops.id

  health_check {
    enabled             = true
    protocol            = "HTTP"
    path                = "/"
    port                = "traffic-port"
    matcher             = "200-399"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name = "${var.project_name}-nexus-tg"
  }
}

resource "aws_lb_target_group_attachment" "nexus" {
  target_group_arn = aws_lb_target_group.nexus.arn
  target_id        = aws_instance.machine3.id
  port             = 8081
}

# -------------------------
# HTTP listener
# -------------------------
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.devops.arn
  port              = 80
  protocol          = "HTTP"

  # Requests that do not match either host rule receive a simple response.
  default_action {
    type = "fixed-response"

    fixed_response {
      content_type = "text/plain"
      message_body = "Unknown service host. Use the SonarQube or Nexus hostname."
      status_code  = "404"
    }
  }
}

resource "aws_lb_listener_rule" "sonarqube" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 10

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.sonarqube.arn
  }

  condition {
    host_header {
      values = [var.sonarqube_host]
    }
  }
}

resource "aws_lb_listener_rule" "nexus" {
  listener_arn = aws_lb_listener.http.arn
  priority     = 20

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nexus.arn
  }

  condition {
    host_header {
      values = [var.nexus_host]
    }
  }
}
