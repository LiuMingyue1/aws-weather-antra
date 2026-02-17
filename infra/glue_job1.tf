########################################
# Glue Job1: raw -> clean
########################################

resource "aws_iam_role" "glue_role" {
  name = "weather-hw-glue-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17",
    Statement = [{
      Effect    = "Allow",
      Principal = { Service = "glue.amazonaws.com" },
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue_role.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_policy" "glue_s3_policy" {
  name = "weather-hw-glue-s3-policy"

  policy = jsonencode({
    Version = "2012-10-17",
    Statement = [
      {
        Effect   = "Allow",
        Action   = ["s3:ListBucket"],
        Resource = ["arn:aws:s3:::mollyliu-weather-data-hw"],
        Condition = {
          StringLike = {
            "s3:prefix" = ["raw/*", "clean/*", "scripts/*", "agg/*"]
          }
        }
      },
      {
        Effect = "Allow",
        Action = ["s3:GetObject"],
        Resource = [
          "arn:aws:s3:::mollyliu-weather-data-hw/raw/*",
          "arn:aws:s3:::mollyliu-weather-data-hw/scripts/*",
          "arn:aws:s3:::mollyliu-weather-data-hw/clean/*"
        ]
      },
      {
        Effect = "Allow",
        Action = ["s3:PutObject", "s3:DeleteObject"],
        Resource = [
          "arn:aws:s3:::mollyliu-weather-data-hw/clean/*",
          "arn:aws:s3:::mollyliu-weather-data-hw/agg/*"
        ]
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "glue_s3_attach" {
  role       = aws_iam_role.glue_role.name
  policy_arn = aws_iam_policy.glue_s3_policy.arn
}

resource "aws_glue_job" "job1_clean" {
  name     = "weather-hw-job1-clean"
  role_arn = aws_iam_role.glue_role.arn

  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://mollyliu-weather-data-hw/scripts/job1_clean.py"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"                   = "true"
    "--INPUT_PATH"                       = "s3://mollyliu-weather-data-hw/raw/weather/date=2026-01-21/"
    "--OUTPUT_PATH"                      = "s3://mollyliu-weather-data-hw/clean/weather/date=2026-01-21/run_id=${local.run_id}/"
  }

  execution_property {
    max_concurrent_runs = 1
  }
}
