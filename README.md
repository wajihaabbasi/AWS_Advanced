# AutoVision PoC: Cloud-Based Object Detection System for Autonomous Vehicles

This repository contains the complete Proof of Concept (PoC) for **AutoVision**, a cloud-native, serverless data ingestion and computer vision processing pipeline designed for Level 4 autonomous driving subsystems. 

The architecture leverages **Infrastructure as Code (Terraform)** to deploy event-driven serverless compute (**AWS Lambda**), route real-time edge telemetry via **AWS IoT Core**, and execute object detection natively using **Amazon Rekognition**. 

The entire configuration is optimized to run **100% within the AWS Free Tier **.

---

## Project Architecture
The system supports a dual-ingress path to simulate an autonomous vehicle's onboard setup:
* **Route A (Binary Media):** The vehicle uploads high-frequency street frames (`.jpg`) directly to an **Amazon S3 Bucket** via secure TLS channels. S3 triggers the object detection processor automatically.
* **Route B (Telemetry Data):** The vehicle streams status JSON packets to **AWS IoT Core** over MQTT, which routes messages directly to the Lambda processor.
* **The AI Loop:** AWS Lambda coordinates incoming triggers, calls the **Amazon Rekognition** computer vision API to identify objects (cars, pedestrians, traffic signs) with high confidence, and outputs structured results to **Amazon CloudWatch Logs**.

---

## Step-by-Step Replication & Deployment Guide

Follow these sequential modules to manually set up your credentials, provision the environment, and test the AI pipeline.

### Module 1: Manual IAM User Setup (AWS Console)
Because administrative bootstrapping cannot be executed by the script itself, an IAM Deployment User must be provisioned manually through the AWS Web Console.

1. Log into your **AWS Management Console** as the Root User.
2. Navigate to the **IAM Console** > **Users** > Click **Create User**.
3. Configure the user settings:
   * **User name:** `autovision-developer`
   * Keep *Provide user access to the AWS Management Console* **unchecked** (Programmatic access only).
4. In the **Set permissions** screen, select **Attach policies directly**.
5. Search for and check the box next to **`AdministratorAccess`**. 
   > ⚠️ **Note:** Full administrative privileges are required for this deployment user so that Terraform has permissions to dynamically generate, modify, and bind custom IAM execution roles, Lambda service policies, and IoT endpoints.
6. Click **Next**, review the configuration, and click **Create User**.
7. Click on your newly created `autovision-developer` user from the list.
8. Navigate to the **Security credentials** tab, scroll down to **Access keys**, and click **Create access key**.
9. Select **Command Line Interface (CLI)**, check the safety confirmation box, and proceed.
10. **Crucial:** Download the `.csv` file or copy the **Access Key ID** and **Secret Access Key**. You will not be able to view the secret key again.

---

### Module 2: Local Environment Configuration
1. **Install Prerequisites:** Ensure you have the [AWS CLI](https://aws.amazon.com/cli/) and [Terraform](https://www.terraform.io/) installed on your local operating system.
2. Open your terminal and run the configuration utility:
   ```bash
   aws configure
   ```
   Provide your manually generated keys when prompted:

```text
AWS Access Key ID: PASTE_YOUR_ACCESS_KEY_ID_HERE

AWS Secret Access Key: PASTE_YOUR_SECRET_ACCESS_KEY_HERE

Default region name: us-east-1 (Recommended for global AI service availability)

Default output format: json
```

## Module 3: Infrastructure Provisioning via Terraform

1. Open your terminal and navigate to the infrastructure directory:

   **Bash**
   ```bash
   cd terraform
   ```

2. Initialize the working directory to automatically download the necessary AWS provider plugins:

   **Bash**
   ```bash
   terraform init
   ```

3. Compile and execute the declarative deployment script:

   **Bash**
   ```bash
   terraform apply
   ```

4. Review the structural blueprint of the 11 resources to be created. Type `yes` when prompted and press Enter.

5. Once processing completes, Terraform will output a confirmation message signifying that your S3 buckets, Lambda triggers, and IoT registries are live.

## Module 4: Running the Vehicle Edge Simulation

1. Return to the root folder of the project repository:

   **Bash**
   ```bash
   cd ..
   ```

2. Verify that your environment has Python 3 installed along with the official AWS SDK:

   **Bash**
   ```bash
   pip install boto3
   ```

3. Execute the simulation script to mimic an autonomous vehicle uploading a captured camera frame (`traffic_sample.jpg`) to the cloud pipeline:

   **Bash**
   ```bash
   python simulate_edge.py
   ```

4. The terminal will log a successful payload upload along with network latency statistics.

## Module 5: Verifying AI Inferences & Observability

1. Navigate to the Amazon CloudWatch dashboard in your AWS Console.

2. In the left navigation tree, select **Logs > Log groups**.

3. Open the log stream group named `/aws/lambda/autovision-object-processor`.

4. Select the most recent log stream entry.

5. Review the runtime telemetry. You will find the structured JSON object payload returned from Amazon Rekognition mapping out bounding boxes and classification tags (e.g., Car: 98.7%, Pedestrian: 95.4%) proving the PoC is operational.

##  Tearing Down & Cost Controls

To guarantee that the environment leaves no footprint and remains entirely free-tier compliant, you can clean up your AWS account with a single command.

1. Navigate back to your infrastructure folder:

   **Bash**
   ```bash
   cd terraform
   ```

2. Run the destruction command:

   **Bash**
   ```bash
   terraform destroy
   ```

3. Verify the resources queued for deletion, type `yes`, and hit Enter. Terraform will clean up all created cloud nodes securely.

> **Optional:** The runtime CloudWatch Log Group can be manually deleted via the console to clear out lingering metadata logs.
