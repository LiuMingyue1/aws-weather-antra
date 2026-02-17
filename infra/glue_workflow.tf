resource "aws_glue_workflow" "weather_hw" {
  name = "weather-hw-workflow"
}

# workflow 入口：手动 start 这个 trigger，就会跑 job1
resource "aws_glue_trigger" "start_job1" {
  name          = "weather-hw-start-job1"
  type          = "ON_DEMAND"
  workflow_name = aws_glue_workflow.weather_hw.name

  actions {
    job_name = aws_glue_job.job1_clean.name
  }
}

