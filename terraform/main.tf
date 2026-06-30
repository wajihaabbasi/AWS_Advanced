terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "us-east-1"
}

# 1. Automatically package your index.py application file into a ZIP archive
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../lambda/index.py"
  output_path = "${path.module}/lambda_function.zip"
}

# 2. Secure Storage Landing Bucket for Edge Device Simulations
resource "aws_s3_bucket" "simulation_bucket" {
  bucket        = "autovision-simulation-bucket-29062026"
  force_destroy = true 
}

# 3. Security IAM Role for the Serverless Compute Node
resource "aws_iam_role" "lambda_execution_role" {
  name = "autovision-lambda-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

# 4. Principle of Least Privilege: IAM Security Policy Custom Definition
resource "aws_iam_policy" "lambda_permissions" {
  name        = "autovision-lambda-permissions-policy"
  description = "Explicit minimal permissions required for AutoVision core image processing pipeline"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      },
      {
        Effect = "Allow"
        Action = [
          "rekognition:DetectLabels"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject"
        ]
        Resource = "${aws_s3_bucket.simulation_bucket.arn}/*"
      }
    ]
  })
}

# 5. Link the Security Policy directly to the Lambda IAM Role
resource "aws_iam_role_policy_attachment" "lambda_policy_attach" {
  role       = aws_iam_role.lambda_execution_role.name
  policy_arn = aws_iam_policy.lambda_permissions.arn
}

# 6. Serverless Compute Resource Definition
resource "aws_lambda_function" "autovision_processor" {
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  function_name    = "autovision-object-processor"
  role             = aws_iam_role.lambda_execution_role.arn
  handler          = "index.lambda_handler"
  runtime          = "python3.12"
  timeout          = 15
  memory_size      = 128 # Fits safely within absolute lowest Free Tier allocation limits
}

# 7. Network/Access Authorization: Explicitly allow S3 to call your Lambda Function
resource "aws_lambda_permission" "allow_s3_trigger" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.autovision_processor.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.simulation_bucket.arn
}

# 8. Event Ingestion Link: Automatically trigger Lambda when a .jpg hits S3
resource "aws_s3_bucket_notification" "bucket_notification" {
  bucket = aws_s3_bucket.simulation_bucket.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.autovision_processor.arn
    events              = ["s3:ObjectCreated:*"]
    filter_suffix       = ".jpg"
  }

  depends_on = [aws_lambda_permission.allow_s3_trigger]
}

# 9. AWS IoT Core Thing representing the physical vehicle asset
resource "aws_iot_thing" "vehicular_edge" {
  name = "autovision-edge-node-01"
}

# 10. AWS IoT Core Routing Rule for processing message telemetry arrays
resource "aws_iot_topic_rule" "telemetry_rule" {
  name        = "autovision_telemetry_rule"
  description = "Intercepts vehicular MQTT streams and routes directly to Lambda compute"
  enabled     = true
  sql         = "SELECT * FROM 'autovision/fleet/telemetry'"
  sql_version = "2016-03-23"

  lambda {
    function_arn = aws_lambda_function.autovision_processor.arn
  }
}

# 11. Security Permissions: Allow the AWS IoT Fabric engine to run your Lambda Function
resource "aws_lambda_permission" "allow_iot_trigger" {
  statement_id  = "AllowExecutionFromIoTCore"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.autovision_processor.function_name
  principal     = "iot.amazonaws.com"
  source_arn    = aws_iot_topic_rule.telemetry_rule.arn
}
