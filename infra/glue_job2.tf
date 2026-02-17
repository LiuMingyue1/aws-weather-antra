########################################
# Glue Job2: clean -> agg (5-min window)
########################################

resource "aws_glue_job" "job2_agg_5min" {
  name     = "weather-hw-job2-agg-5min"
  role_arn = aws_iam_role.glue_role.arn

  glue_version      = "4.0"
  worker_type       = "G.1X"
  number_of_workers = 2

  command {
    name            = "glueetl"
    python_version  = "3"
    script_location = "s3://mollyliu-weather-data-hw/scripts/job2_agg_5min.py"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--enable-continuous-cloudwatch-log" = "true"
    "--enable-metrics"                   = "true"

    "--INPUT_PATH"  = "s3://mollyliu-weather-data-hw/clean/weather/date=2026-01-21/run_id=${local.run_id}/"
    "--OUTPUT_PATH" = "s3://mollyliu-weather-data-hw/agg/weather_5min/date=2026-01-21/run_id=${local.run_id}/"
  }

  execution_property {
    max_concurrent_runs = 1
  }
}

