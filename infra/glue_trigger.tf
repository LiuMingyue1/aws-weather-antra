########################################
# Trigger: Job1 success -> start Job2
########################################

resource "aws_glue_trigger" "job1_success_trigger_job2" {
  name          = "weather-hw-trigger-job1-success-to-job2"
  type          = "CONDITIONAL"
  workflow_name = aws_glue_workflow.weather_hw.name

  predicate {
    conditions {
      job_name = aws_glue_job.job1_clean.name
      state    = "SUCCEEDED"
    }
  }

  actions {
    job_name = aws_glue_job.job2_agg_5min.name
  }
}

