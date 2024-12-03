.PHONY: help init plan plan-infra plan-addons plan-staging plan-production \
	apply apply-infra apply-addons apply-staging apply-production \
	destroy-infra destroy-addons destroy-staging destroy-production \
	validate format lint test install-dev build push deploy clean check-prereqs

ENV ?= staging
IMAGE_TAG ?= latest
IMAGE_REPOSITORY ?=
AWS_REGION ?= eu-west-1
AWS_ACCOUNT_ID ?=
ECR_REPOSITORY ?= simplewebapp-test-repo-dev

help:
	@echo "Available targets:"
	@echo "  make init              - Initialize Terraform in all root modules"
	@echo "  make plan              - Plan core AWS infrastructure"
	@echo "  make plan-infra        - Plan EKS/VPC/ECR infrastructure"
	@echo "  make plan-addons       - Plan Kubernetes addons (metrics-server)"
	@echo "  make plan-staging      - Plan the staging application release"
	@echo "  make plan-production   - Plan the production application release"
	@echo "  make apply-infra       - Apply core AWS infrastructure"
	@echo "  make apply-addons      - Apply Kubernetes addons"
	@echo "  make apply-staging     - Apply the staging application release"
	@echo "  make apply-production  - Apply the production application release"
	@echo "  make deploy            - Deploy an app release (ENV=staging|production)"
	@echo "  make validate          - Format-check and validate Terraform and Helm"
	@echo "  make format            - Format Terraform files"
	@echo "  make lint              - Lint Python code"
	@echo "  make test              - Run Python tests"
	@echo "  make install-dev       - Install Python dev dependencies"
	@echo "  make build             - Build Docker image"
	@echo "  make push              - Push Docker image to ECR"
	@echo "  make destroy-*         - Destroy a stack (see Makefile for ordering)"
	@echo "  make clean             - Clean temporary files (keeps lock files)"

init:
	@echo "Initializing Terraform..."
	cd terraform/aws_infra && terraform init
	cd terraform/addons && terraform init
	cd terraform/staging && terraform init
	cd terraform/production && terraform init

plan-infra:
	cd terraform/aws_infra && terraform plan

plan-addons:
	cd terraform/addons && terraform plan

plan-staging:
	cd terraform/staging && terraform plan \
		-var="image_tag=$(IMAGE_TAG)" \
		-var="image_repository=$(IMAGE_REPOSITORY)"

plan-production:
	cd terraform/production && terraform plan \
		-var="image_tag=$(IMAGE_TAG)" \
		-var="image_repository=$(IMAGE_REPOSITORY)"

plan: plan-infra

apply-infra:
	cd terraform/aws_infra && terraform apply

apply-addons:
	cd terraform/addons && terraform apply -auto-approve

apply-staging:
	cd terraform/staging && terraform apply -auto-approve \
		-var="image_tag=$(IMAGE_TAG)" \
		-var="image_repository=$(IMAGE_REPOSITORY)"

apply-production:
	cd terraform/production && terraform apply -auto-approve \
		-var="image_tag=$(IMAGE_TAG)" \
		-var="image_repository=$(IMAGE_REPOSITORY)"

apply:
	@echo "Use make apply-infra, make apply-addons, make apply-staging, or make apply-production"

# Destroy application releases before the shared cluster and infrastructure.
destroy-staging:
	cd terraform/staging && terraform destroy -auto-approve

destroy-production:
	cd terraform/production && terraform destroy -auto-approve

destroy-addons:
	cd terraform/addons && terraform destroy -auto-approve

destroy-infra:
	cd terraform/aws_infra && terraform destroy

validate:
	@echo "Checking Terraform formatting..."
	@terraform fmt -check -recursive terraform/
	@echo "Validating Terraform (run 'make init' first)..."
	@cd terraform/aws_infra && terraform validate
	@cd terraform/addons && terraform validate
	@cd terraform/staging && terraform validate
	@cd terraform/production && terraform validate
	@echo "Validating Helm chart..."
	@helm lint helm/simplewebapp
	@helm template simplewebapp helm/simplewebapp \
		--namespace default \
		--values helm/simplewebapp/values.example.yaml >/dev/null

format:
	@echo "Formatting Terraform files..."
	@terraform fmt -recursive terraform/

install-dev:
	cd app && python3 -m pip install -r requirements-dev.txt

lint:
	@echo "Linting Python code..."
	cd app && python3 -m flake8 . --max-line-length=127 --exclude=venv,__pycache__

test:
	@echo "Running tests..."
	cd app && python3 -m pytest

build:
	@echo "Building Docker image..."
	docker build -t simplewebapp:$(IMAGE_TAG) .

push:
	@test -n "$(AWS_ACCOUNT_ID)" || { \
		echo "Error: set AWS_ACCOUNT_ID, for example: make push AWS_ACCOUNT_ID=123456789012 IMAGE_TAG=1.0.0"; \
		exit 1; \
	}
	@echo "Logging in to ECR..."
	aws ecr get-login-password --region $(AWS_REGION) | \
		docker login --username AWS --password-stdin $(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com
	docker tag simplewebapp:$(IMAGE_TAG) \
		$(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com/$(ECR_REPOSITORY):$(IMAGE_TAG)
	docker push $(AWS_ACCOUNT_ID).dkr.ecr.$(AWS_REGION).amazonaws.com/$(ECR_REPOSITORY):$(IMAGE_TAG)

deploy:
	@case "$(ENV)" in staging|production) ;; *) \
		echo "Error: ENV must be staging or production. Use: make deploy ENV=staging"; \
		exit 1; \
	esac
	cd terraform/$(ENV) && terraform apply -auto-approve \
		-var="image_tag=$(IMAGE_TAG)" \
		-var="image_repository=$(IMAGE_REPOSITORY)"

clean:
	@echo "Cleaning temporary files..."
	find . -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.tfstate*" -delete 2>/dev/null || true
	find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	find . -type f -name "*.pyc" -delete 2>/dev/null || true
	find . -type d -name ".pytest_cache" -exec rm -rf {} + 2>/dev/null || true
	rm -f app/.coverage app/coverage.xml

check-prereqs:
	@echo "Checking prerequisites..."
	@command -v terraform >/dev/null 2>&1 || { echo "Error: terraform not installed"; exit 1; }
	@command -v aws >/dev/null 2>&1 || { echo "Error: AWS CLI not installed"; exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { echo "Error: kubectl not installed"; exit 1; }
	@command -v helm >/dev/null 2>&1 || { echo "Error: helm not installed"; exit 1; }
	@echo "All prerequisites met!"
