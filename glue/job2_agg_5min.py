import sys
from pyspark.context import SparkContext
from awsglue.context import GlueContext
from awsglue.utils import getResolvedOptions
from pyspark.sql import functions as F

args = getResolvedOptions(sys.argv, ["JOB_NAME", "INPUT_PATH", "OUTPUT_PATH"])

sc = SparkContext()
glueContext = GlueContext(sc)
spark = glueContext.spark_session

input_path = args["INPUT_PATH"] 
output_path = args["OUTPUT_PATH"] 

df = spark.read.parquet(input_path)
df = df.withColumn("timestamp", F.to_timestamp(F.col("timestamp")))

agg = (
    df.filter(F.col("timestamp").isNotNull())
      .groupBy(F.window(F.col("timestamp"), "5 minutes").alias("w"))
      .agg(
          F.avg(F.col("temperature")).alias("avg_temperature"),
          F.avg(F.col("humidity")).alias("avg_humidity")
      )
      .select(
          F.col("avg_temperature").cast("double"),
          F.col("avg_humidity").cast("double"),
          F.unix_timestamp(F.col("w.start")).cast("double").alias("window_start_ts")
      )
)

agg.coalesce(1).write.mode("overwrite").csv(output_path, header=False)