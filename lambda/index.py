import json
import urllib.parse
import boto3

def lambda_handler(event, context):
    print("----------------------------------------------------")
    print(" AUTOVISION AWS LAMBDA EVENT HANDLER ACTIVATED")
    print("----------------------------------------------------")
    
    rekognition_client = boto3.client('rekognition', region_name='us-east-1')
    
    try:
        # Polymorphic parsing: Detect if trigger came from S3 or IoT Core MQTT
        if 'Records' in event:
            # Route A: Standard S3 Event Notification hook
            bucket_name = event['Records'][0]['s3']['bucket']['name']
            object_key = urllib.parse.unquote_plus(
                event['Records'][0]['s3']['object']['key'], 
                encoding='utf-8'
            )
        elif 'associated_s3_payload' in event:
            # Route B: IoT Core Simulation Message hook
            s3_uri = event['associated_s3_payload']
            raw_path = s3_uri.replace("s3://", "")
            bucket_name, object_key = raw_path.split("/", 1)
        else:
            print(" Error: Unrecognized Event Architecture Protocol.")
            return {'statusCode': 400, 'body': 'Malformed Event Context'}

        print(f" TARGET IDENTIFIED FOR ANALYSIS: s3://{bucket_name}/{object_key}")
        
        print(" Transmitting frame data packet to Amazon Rekognition Cloud Fabric...")
        response = rekognition_client.detect_labels(
            Image={'S3Object': {'Bucket': bucket_name, 'Name': object_key}},
            MaxLabels=15,
            MinConfidence=75.0
        )
        
        print("\n IDENTIFIED VEHICULAR CONTEXTUAL LABELS DETECTED:")
        print("====================================================")
        for label in response['Labels']:
            print(f" Object Class: {label['Name']:<25} | Confidence: {label['Confidence']:.2f}%")
        print("====================================================\n")
        
        return {
            'statusCode': 200,
            'body': json.dumps('Inference parsing sequence finished successfully.')
        }

    except Exception as e:
        print(f" CRITICAL WORKFLOW SYSTEM FAILURE: {str(e)}")
        raise e
