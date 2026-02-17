# 固定“这次 apply 的时间”，保证 run_id 在整个 infra 内一致
resource "time_static" "run" {}

locals {
  # 时间戳
  run_id = formatdate("YYYYMMDD_HHmmss", time_static.run.rfc3339)
}

