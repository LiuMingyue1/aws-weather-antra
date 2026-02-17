resource "aws_iam_role" "lambda_role" {
  name = "weather-hw-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "lambda.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

# 赋予 Lambda 启动 SageMaker 的权限，并允许将 Role Pass 给 SageMaker
resource "aws_iam_policy" "lambda_sagemaker_policy" {
  name = "weather-hw-lambda-sagemaker-policy"
  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["sagemaker:CreateTrainingJob", "iam:PassRole"],
        Resource = "*"
      },
      {
        Effect   = "Allow",
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"],
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "lambda_sagemaker_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_sagemaker_policy.arn
}

# 压缩 Lambda Python 代码
data "archive_file" "lambda_zip" {
  type        = "zip"
  output_path = "${path.module}/trigger_sagemaker.zip"
  source {
    filename = "lambda_function.py"
    content  = <<-EOT
import boto3
import os
import time

sm_client = boto3.client('sagemaker')

def lambda_handler(event, context):
    detail = event.get('detail', {})
    bucket = detail.get('bucket', {}).get('name')
    object_key = detail.get('object', {}).get('key')
    
    # 确保只处理 parquet 文件
    if not object_key.endswith('.parquet'):
        return "Skipped: Not a parquet file."

    s3_input_uri = f"s3://{bucket}/{object_key}"
    s3_output_uri = f"s3://{bucket}/model_output/"
    role_arn = os.environ['SAGEMAKER_ROLE_ARN']
    
    job_name = f"weather-xgb-{int(time.time())}"
    
    # 使用 us-east-1 的内置 XGBoost 镜像
    image_uri = "683313688378.dkr.ecr.us-east-1.amazonaws.com/sagemaker-xgboost:1.7-1"

    response = sm_client.create_training_job(
        TrainingJobName=job_name,
        AlgorithmSpecification={
            'TrainingImage': image_uri,
            'TrainingInputMode': 'File'
        },
        RoleArn=role_arn,
        InputDataConfig=[{
            'ChannelName': 'train',
            'DataSource': {
                'S3DataSource': {
                    'S3DataType': 'S3Prefix',
                    'S3Uri': s3_input_uri,
                    'S3DataDistributionType': 'FullyReplicated'
                }
            },
            'ContentType': 'application/x-parquet'
        }],
        OutputDataConfig={'S3OutputPath': s3_output_uri},
        ResourceConfig={
            'InstanceType': 'ml.m5.large',  
            'InstanceCount': 1,
            'VolumeSizeInGB': 5
        },
        StoppingCondition={'MaxRuntimeInSeconds': 3600},
        HyperParameters={
            "max_depth": "5",
            "eta": "0.2",
            "gamma": "4",
            "min_child_weight": "6",
            "subsample": "0.8",
            "objective": "reg:squarederror",
            "num_round": "10"
        }
    )
    return f"Started training job: {job_name}"
EOT
  }
}

resource "aws_lambda_function" "sagemaker_trigger" {
  filename         = data.archive_file.lambda_zip.output_path
  function_name    = "weather-hw-trigger-sagemaker"
  role             = aws_iam_role.lambda_role.arn
  handler          = "lambda_function.lambda_handler"
  runtime          = "python3.9"
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256

  environment {
    variables = {
      SAGEMAKER_ROLE_ARN = aws_iam_role.sagemaker_execution_role.arn
    }
  }
}

# EventBridge 
resource "aws_cloudwatch_event_rule" "s3_agg_created" {
  name        = "weather-hw-s3-agg-created"
  description = "Trigger on new parquet files in agg/"
  
  event_pattern = jsonencode({
    source      = ["aws.s3"]
    detail-type = ["Object Created"]
    detail = {
      bucket = { name = ["mollyliu-weather-data-hw"] }
      object = { key  = [{ prefix = "agg/" }] }
    }
  })
}

resource "aws_cloudwatch_event_target" "lambda_target" {
  rule      = aws_cloudwatch_event_rule.s3_agg_created.name
  target_id = "TriggerSageMaker"
  arn       = aws_lambda_function.sagemaker_trigger.arn
}

resource "aws_lambda_permission" "allow_eventbridge" {
  statement_id  = "AllowExecutionFromEventBridge"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.sagemaker_trigger.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.s3_agg_created.arn
}
