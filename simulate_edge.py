import os
import time
import boto3
from botocore.exceptions import ClientError

# Configuration Settings
BUCKET_NAME = "autovision-simulation-bucket-29062026"  
IMAGE_FILE = "traffic_sample.jpg"
REMOTE_S3_KEY = "streams/cam_frame_001.jpg"

def run_edge_device_simulation():
    print("====================================================")
    print(" STARTING AUTOVISION VEHICULAR EDGE SIMULATION STREAM")
    print("====================================================")
    
    # Verify local file exists
    if not os.path.exists(IMAGE_FILE):
        print(f" Error: Local source file '{IMAGE_FILE}' not found.")
        return

    # Initialize the AWS Boto3 client session
    print("...Connecting to localized AWS Free-Tier Infrastructure...")
    s3_client = boto3.client('s3', region_name='us-east-1')

    try:
        print(f" Simulating camera frame capture from onboard camera sensor...")
        print(f" Uploading packet frame data to Cloud Ingestion Node...")
        
        start_time = time.time()
        
        # Stream data packet directly into the S3 land bucket
        s3_client.upload_file(IMAGE_FILE, BUCKET_NAME, REMOTE_S3_KEY)
        
        latency = (time.time() - start_time) * 1000
        print(f" Ingestion Successful!")
        print(f" Edge-to-Cloud Network Transmission Latency: {latency:.2f} ms")
        print(f" Storage Location: s3://{BUCKET_NAME}/{REMOTE_S3_KEY}")
        print("====================================================")
        print(" Serverless workflow triggered on AWS. Inspect CloudWatch for ML labels.")
        print("====================================================")

    except ClientError as e:
        print(f" AWS Authentication/Connection Error: {e}")
    except Exception as e:
        print(f" Unexpected Error occurred: {e}")

if __name__ == "__main__":
    run_edge_device_simulation()
