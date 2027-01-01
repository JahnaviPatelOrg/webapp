# Image Upload API on AWS

A Django REST API for uploading and managing images, deployed to AWS from code. Merging a pull request runs the tests, builds a new server image and rolls it out to an auto-scaling group.

The AWS infrastructure is defined in a companion repository: [tf-aws-infra](https://github.com/JahnaviPatelOrg/tf-aws-infra).

## API

| Endpoint | Method | What it does |
|---|---|---|
| `/healthz` | GET | Checks the database connection and reports whether the app is healthy |
| `/v1/file` | POST | Uploads an image to S3 and saves its details in MySQL |
| `/v1/file/<image_id>` | GET | Returns an image's details |
| `/v1/file/<image_id>` | DELETE | Deletes the image from S3 and its details from MySQL |

## How it's deployed

1. **Pull request:** GitHub Actions runs the Django tests against MySQL and validates the Packer template.
2. **Merge:** the tests run again, then Packer builds an Ubuntu server image (AMI) with the app and the CloudWatch agent installed.
3. **Rollout:** the workflow adds the new image to the EC2 launch template, then replaces the running servers a few at a time and waits for the rollout to finish.

## AWS infrastructure (Terraform)

- **Network:** a VPC with public and private subnets
- **Traffic:** an application load balancer with HTTPS, and a Route 53 DNS record
- **Compute:** an auto-scaling group of 3 to 5 EC2 instances that scales on CPU use
- **Data:** a private, encrypted MySQL database on RDS, and an encrypted S3 bucket that moves older images to cheaper storage
- **Secrets:** the database password in Secrets Manager, and KMS encryption keys that rotate every 90 days
- **Monitoring:** JSON logs and StatsD metrics in CloudWatch

## Tech stack

Python, Django, MySQL, AWS, Terraform, Packer, GitHub Actions

---

## **Prerequisites**
Before setting up the project, ensure you have:
- Python **3.9+**
- MySQL **8.0+**
- Pip (Python package manager)
- Virtual environment support
- `curl` or **Postman** for testing API requests
- **GitHub account** for repository management

---

## Run with Docker

With [Docker](https://docs.docker.com/get-docker/) installed, this starts the API and a MySQL 8.0 database. You don't need Python, MySQL or AWS keys.

```bash
git clone https://github.com/JahnaviPatelOrg/webapp.git
cd webapp
docker compose up --build
```

In a second terminal, check that it's running. You should see `200 OK`:

```bash
curl -i http://localhost:8000/healthz
```

Uploading and deleting images needs a real S3 bucket, so those two endpoints don't work in this setup. To stop the app and delete its database, run `docker compose down --volumes`.

---

## **Installation & Setup**

### **1. Clone the Repository**
```bash
git clone https://github.com/JahnaviPatelOrg/webapp.git
cd webapp
```

### **2. Create a Virtual Environment**
```bash
python -m venv venv
source venv/bin/activate  # On macOS/Linux
#venv\Scripts\activate     # On Windows

cd webapp # Go to webapp
```

### **3. Install Dependencies**
```bash
pip install -r requirements.txt
```

### **4. Set Up Environment Variables**
Create a .env file in the project root and add:
```makefile
DB_NAME=your_database_name
DB_USER=your_username
DB_PASSWORD=your_password
DB_HOST=localhost
DB_PORT=3306
SECRET_KEY=your_django_secret_key
```

### **5. Configure Database**
Start MySQL and create a database manually:
```sql
CREATE DATABASE your_database_name;
```

Run migrations:
```bash
python manage.py makemigrations
python manage.py migrate
```

### **6. Run the Server**
```bash
python manage.py runserver
```

## **Testing**

### **Run tests**
```bash
python manage.py test
```

## Packer Summary

Packer is used to create machine images for deployment. The configuration is defined in a Packer template file (`setup.pkr.hcl`), which includes the necessary builders and provisioners.

### Steps to Run Packer

1. **Install Packer**
    - Download and install Packer from the [official website](https://www.packer.io/downloads).


2. **Navigate to the Packer Directory**
   ```bash
   cd webapp/packer_setup
   ```

3. **Validate the Packer Template with variabled file**
   ```bash
   packer validate -var-file=variables.pkr.hcl setup.pkr.hcl
   ```

4. **Build the Image**
   ```bash
   packer build setup.pkr.hcl -var-file=variables.pkr.hcl
   ```

Ensure your AWS credentials are properly configured before running the Packer commands.


## GitHub Actions
**GitHub Actions** to automate Continuous Integration (CI) and infrastructure provisioning with **Packer**. The workflows ensure code quality, database migrations, and infrastructure setup are handled efficiently.

## Workflows

### **Django CI**
This workflow is triggered on every pull request to the `main` branch. It performs the following tasks:

- **Repository Checkout:** Pulls the latest code changes.
- **Python Setup:** Configures the required Python version.
- **Database Initialization:** Starts MySQL and creates the necessary database.
- **Dependency Installation:** Installs required Python dependencies.
- **Migrations & Testing:** Runs database migrations and executes Django test cases to ensure application stability.

### **Packer Setup**
This workflow is triggered on pull requests to `main` and validates the Packer template before building infrastructure. The key steps include:

- **Repository Checkout:** Fetches the latest code.
- **Artifact Preparation:** Zips necessary files and uploads them as a build artifact.
- **Packer Initialization:** Sets up Packer and ensures configurations follow the correct format.
- **Template Validation:** Runs validation checks to confirm that the Packer template is correctly configured.

### **Packer Build**
Triggered after a pull request is merged into `main`, this workflow automates the Packer image creation process. The steps include:

- **Python Setup & Testing:** Similar to Django CI, ensuring all tests pass before proceeding.
- **AWS Configuration:** Configures AWS credentials for AMI creation.
- **Build Artifact Handling:** Downloads the previously created artifact.
- **Packer Image Creation:** Builds the infrastructure image using predefined Packer configurations.

## Environment Variables & Secrets
The workflows rely on **GitHub Secrets** to manage sensitive configurations securely, including database credentials, AWS access keys, and Django secret keys.

## Notes
- Values for variables should not be hardcoded; they must be configurable for demonstration purposes.
- The RDS instance should be private and accessible only from authorized sources.
- The S3 bucket must be **private, encrypted, and include a lifecycle policy** for storage optimization.

## S3 Image Upload

This application now supports uploading images to Amazon S3. Below are the details of the new endpoints and their functionalities:

### Endpoints

- **Upload Image**
    - **URL:** `/v1/file`
    - **Method:** `POST`
    - **Description:** Uploads an image to S3 and stores the image metadata in the database.
    - **Request:**
        - **Form Data:** `profilePic` (file)
    - **Response:**
      ```json
      {
        "file_name": "example.jpg",
        "id": "unique-image-id",
        "url": "https://your-bucket-name.s3.amazonaws.com/unique-image-id/example.jpg",
        "upload_date": "YYYY-MM-DD",
        "image_type": "image/jpeg"
      }
      ```

- **Get Image**
    - **URL:** `/v1/file/<image_id>`
    - **Method:** `GET`
    - **Description:** Retrieves the image metadata from the database.
    - **Response:**
      ```json
      {
        "file_name": "example.jpg",
        "id": "unique-image-id",
        "url": "https://your-bucket-name.s3.amazonaws.com/unique-image-id/example.jpg",
        "upload_date": "YYYY-MM-DD"
      }
      ```

- **Delete Image**
    - **URL:** `/v1/file/<image_id>`
    - **Method:** `DELETE`
    - **Description:** Deletes the image from S3 and removes the metadata from the database.
    - **Response:** `204 No Content`

### Configuration

Ensure the following environment variables are set in your `.env` file:

- `S3_BUCKET_NAME`: The name of your S3 bucket.

### Setup

1. Create a new Linux group and user for the application.
2. Create the necessary directories and set permissions.
3. Create and activate a virtual environment.
4. Install the required packages.
5. Move the service file to `/etc/systemd/system` and start the server.

Refer to the `webapp/scripts/webapp_setup.sh` script for detailed setup instructions.

## Logging and Metrics

### CloudWatch Integration

This application uses AWS CloudWatch to store logs and metrics, providing comprehensive monitoring capabilities:

#### Logs
- Structured JSON logs for all API calls
- Error tracking with execution timestamps
- Operation details including endpoint and HTTP method
- Exception details for troubleshooting

#### Metrics
- **API Timing Metrics**: All API endpoints record execution time in milliseconds
    - `api.healthz.duration_ms`
    - `api.upload_image.duration_ms`
    - `api.delete_image.duration_ms`

- **Database Metrics**:
    - `database.query_time`
    - `database.delete_time`
    - `database.health_check_time`

- **S3 Operations**:
    - `s3.delete_time`
    - `s3.delete_image.duration_ms`

- **System Metrics**:
    - CPU usage (idle, user, system)
    - Memory utilization
    - Disk usage

### Implementation Details

- **StatsD Client**: Used for collecting and aggregating metrics
- **CloudWatch Agent**: Configured to collect StatsD metrics every 10 seconds
- **Metrics Namespace**: All metrics stored under "WebApp" namespace
- **Instance Dimensions**: Metrics tagged with EC2 instance ID
- **Aggregation**: Metrics aggregated at 60-second intervals

### Infrastructure Setup

- CloudWatch Agent installed and configured via Packer
- Agent runs as root with system service enabled
- Custom configuration stored at `/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json`

## GitHub Actions: AMI Deployment & Instance Refresh to DEMO Account

This section of the GitHub Actions workflow performs a rolling update of EC2 instances in an Auto Scaling Group (ASG) using a **newly created AMI**. It ensures the new AMI is applied by:

- Switching credentials to the **DEMO AWS account**
- Creating a **new Launch Template version** with the latest AMI
- Triggering an **instance refresh** on the ASG
- **Waiting for the instance refresh to complete** before finishing the workflow


