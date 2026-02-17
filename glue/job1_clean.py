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

df = (
    spark.read
    .option("header", "true")
    .option("inferSchema", "true")
    .csv(input_path)
)

df2 = (
    df
    .withColumn("timestamp", F.to_timestamp("timestamp"))
    .withColumn("temperature", F.col("temperature").cast("double"))
    .withColumn("humidity", F.col("humidity").cast("double"))
    .filter(F.col("timestamp").isNotNull())
    .filter(F.col("temperature").isNotNull() & F.col("humidity").isNotNull())
    .filter((F.col("humidity") >= 0) & (F.col("humidity") <= 100))
    .dropDuplicates(["timestamp"])
)

df2.write.mode("append").parquet(output_path)

