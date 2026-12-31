# Databricks notebook source
# /// script
# [tool.databricks.environment]
# environment_version = "6"
# ///
# DBTITLE 1,Drop Demo Table 5
# MAGIC %sql
# MAGIC drop table training.auto_loader_demo.demo_table5

# COMMAND ----------

# DBTITLE 1,Clean Up Auto Loader Directories
dbutils.fs.rm("/Volumes/training/my_schema/my_volume/auto_loader/json/",recurse=True)

# COMMAND ----------

# MAGIC %md
# MAGIC ## Read Stream

# COMMAND ----------

# DBTITLE 1,Read Stream with Auto Loader
df_stream=spark.readStream.format("cloudFiles") \
  .option("cloudFiles.format", "json") \
    .option("cloudFiles.schemaLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/schema/") \
  .load("/Volumes/training/my_schema/my_volume/auto_loader/json/input/")

# COMMAND ----------

# MAGIC %md
# MAGIC ## Write Stream - Location

# COMMAND ----------

# DBTITLE 1,Write Stream to File Location
df_stream.writeStream \
  .option("checkpointLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint") \
  .trigger(availableNow=True) \
  .start("/Volumes/training/my_schema/my_volume/auto_loader/json/output")\
    .awaitTermination()

# COMMAND ----------

# MAGIC %md
# MAGIC ## Write Stream - Delta

# COMMAND ----------

# DBTITLE 1,Write Stream to Delta Table
df_stream.writeStream \
  .option("checkpointLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint2") \
  .trigger(availableNow=True) \
  .table("training.auto_loader_demo.demo_table")\
    .awaitTermination()

# COMMAND ----------

# DBTITLE 1,Query Demo Table
# MAGIC %sql
# MAGIC select * from training.auto_loader_demo.demo_table

# COMMAND ----------

# DBTITLE 1,Inspect Cloud Files State
# MAGIC %sql
# MAGIC SELECT * FROM cloud_files_state('/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint4');

# COMMAND ----------

# MAGIC %md
# MAGIC ## Schema Option 1 - Provide Schema

# COMMAND ----------

# DBTITLE 1,Schema Option 1: Provide Explicit Schema
from pyspark.sql.types import StructType, StructField, IntegerType, StringType

schema = StructType([
    StructField("id", IntegerType(), nullable=False),
    StructField("customer_name", StringType(), nullable=True),
    StructField("product", StringType(), nullable=True),
    StructField("quantity", IntegerType(), nullable=True),
    StructField("price", IntegerType(), nullable=True),
    StructField("remarks", StringType(), nullable=True)
])

spark.readStream.format("cloudFiles") \
  .option("cloudFiles.format", "json") \
  .schema(schema)\
  .option("cloudFiles.schemaLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/schema3/") \
  .load("/Volumes/training/my_schema/my_volume/auto_loader/json/input/")\
    .writeStream \
  .option("checkpointLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint3") \
  .trigger(availableNow=True) \
  .table("training.auto_loader_demo.demo_table3")\
  .awaitTermination()

# COMMAND ----------

# DBTITLE 1,Query Demo Table 3
# MAGIC %sql
# MAGIC select * from training.auto_loader_demo.demo_table3 order by id desc

# COMMAND ----------

# MAGIC %md
# MAGIC ## Schema Option 2 - Infer Column Data Types

# COMMAND ----------

# DBTITLE 1,Schema Option 2: Infer Column Data Types
spark.readStream.format("cloudFiles") \
  .option("cloudFiles.format", "json") \
  .option("cloudFiles.inferColumnTypes", "true") \
  .option("cloudFiles.schemaLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/schema4/") \
  .load("/Volumes/training/my_schema/my_volume/auto_loader/json/input/")\
    .writeStream \
  .option("checkpointLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint4") \
  .trigger(availableNow=True) \
  .table("training.auto_loader_demo.demo_table4")\
  .awaitTermination()

# COMMAND ----------

# DBTITLE 1,Query Demo Table 4
# MAGIC %sql
# MAGIC select * from training.auto_loader_demo.demo_table4 order by id desc

# COMMAND ----------

# MAGIC %md
# MAGIC ## Handle Schema Changes - Rescue Data

# COMMAND ----------

# DBTITLE 1,Handle Schema Changes: Rescue Data
spark.readStream.format("cloudFiles") \
  .option("cloudFiles.format", "json") \
  .option("cloudFiles.inferColumnTypes", "true") \
  .option("cloudFiles.schemaEvolutionMode", "rescue") \
  .option("cloudFiles.schemaLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/schema5/") \
  .load("/Volumes/training/my_schema/my_volume/auto_loader/json/input/")\
    .writeStream \
  .option("checkpointLocation", "/Volumes/training/my_schema/my_volume/auto_loader/json/checkpoint5") \
  .trigger(availableNow=True) \
  .table("training.auto_loader_demo.demo_table5")\
  .awaitTermination()

# COMMAND ----------

# DBTITLE 1,Query Demo Table 5
# MAGIC %sql
# MAGIC select * from training.auto_loader_demo.demo_table5 order by id desc

# COMMAND ----------

# DBTITLE 1,Schema Hints Example (Commented)
# df = (
#     spark.readStream
#         .format("cloudFiles")
#         .option("cloudFiles.format", "json")
#         .option("cloudFiles.schemaLocation", "/Volumes/lakehouse/test/lake/dev/schema")
#         .option("cloudFiles.inferColumnTypes", "true")
#         .option("cloudFiles.schemaHints", "id int, customer_name string, product string, quantity int, price double, remarks string")
#         .option("cloudFiles.schemaEvolutionMode", "addNewColumns")
#         .option("cloudFiles.includeExistingFiles", "true")
#         .option("pathGlobFilter", "*.csv")
#         .option("cloudFiles.maxFilesPerTrigger", 1000)
#         .option("cloudFiles.allowOverwrites", "false")
#         .option("cloudFiles.useNotifications", "true")
#         .option("header", "true")
#         .option("delimiter", ",")
#         .option("quote", "\"")
#         .option("escape", "\\")
#         .option("multiLine", "true")
#         .option("encoding", "UTF-8")
#         .load("/Volumes/lakehouse/test/lake/dev/Sales.csv")
# )
# df.display()
# # (
# #     df.writeStream
# #       .outputMode("append")
# #       .option("checkpointLocation", "s3://my-bucket/checkpoints/")
# #       .option("mergeSchema", "true")
# #       .table("bronze_events")
# # )

# COMMAND ----------

# DBTITLE 1,Create Sales Fact Table
# MAGIC %sql
# MAGIC CREATE TABLE tutorial.practice.sales_fact (
# MAGIC   Branch_ID    STRING,
# MAGIC   Dealer_ID    STRING,
# MAGIC   Model_ID     STRING,
# MAGIC   Revenue      STRING,
# MAGIC   Units_Sold   STRING,
# MAGIC   Date_ID      STRING,
# MAGIC   Month        STRING,
# MAGIC   Year         STRING,
# MAGIC   BranchName   STRING,
# MAGIC   DealerName   STRING,
# MAGIC   Product_Name STRING,
# MAGIC   Date         STRING
# MAGIC )
# MAGIC USING DELTA
# MAGIC

# COMMAND ----------

# DBTITLE 1,COPY INTO Sales Fact
# MAGIC %sql
# MAGIC COPY INTO tutorial.practice.sales_fact
# MAGIC FROM '/Volumes/tutorial/practice/raw_data/raw_data_first.csv'
# MAGIC FILEFORMAT = CSV
# MAGIC FORMAT_OPTIONS ('header' = 'true')
# MAGIC COPY_OPTIONS ('mergeSchema' = 'true');

# COMMAND ----------

# DBTITLE 1,Describe Sales Fact Table
# MAGIC %sql
# MAGIC describe extended tutorial.practice.sales_fact

# COMMAND ----------

# DBTITLE 1,Write Sales Fact to Volume
df = spark.read.table("tutorial.practice.sales_fact")

df.write.format("delta") \
  .mode("overwrite") \
  .save("/Volumes/tutorial/practice/output/kk/") 
