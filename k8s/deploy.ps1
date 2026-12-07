# Deploys the app to the Kubernetes cluster kubectl is pointed at.
# Used by Jenkins, and you can run it by hand:
#   $env:POSTGRES_PASSWORD = "..."; $env:JWT_SECRET = "..."
#   powershell -ExecutionPolicy Bypass -File k8s\deploy.ps1 -Tag <image tag>
param(
    [Parameter(Mandatory = $true)][string]$Tag
)

$ErrorActionPreference = 'Stop'
$Namespace = 'circuitguard'

foreach ($name in 'POSTGRES_PASSWORD', 'JWT_SECRET') {
    if (-not [Environment]::GetEnvironmentVariable($name)) {
        throw "Set the $name environment variable before deploying."
    }
}

# 1. Namespace (a separate area of the cluster for this app).
kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f -
if ($LASTEXITCODE -ne 0) { throw 'Could not create the namespace.' }

# 2. Secrets, created from environment variables so they never live in git.
$databaseUrl = "postgresql://circuitguard:$($env:POSTGRES_PASSWORD)@database:5432/circuitguard"
kubectl create secret generic circuitguard-secrets --namespace $Namespace `
    "--from-literal=POSTGRES_PASSWORD=$($env:POSTGRES_PASSWORD)" `
    "--from-literal=JWT_SECRET=$($env:JWT_SECRET)" `
    "--from-literal=DATABASE_URL=$databaseUrl" `
    --dry-run=client -o yaml | kubectl apply -f -
if ($LASTEXITCODE -ne 0) { throw 'Could not create the secret.' }

# 3. Every manifest in this folder, with IMAGE_TAG replaced by the real tag.
Get-ChildItem -Path $PSScriptRoot -Filter '*.yaml' | Sort-Object Name | ForEach-Object {
    $manifest = (Get-Content -Raw -Path $_.FullName).Replace('IMAGE_TAG', $Tag)
    $manifest | kubectl apply -f -
    if ($LASTEXITCODE -ne 0) { throw "kubectl apply failed for $($_.Name)" }
}

# 4. Wait until the new versions are running (fails the build if they crash).
foreach ($deployment in 'drc-engine', 'backend', 'frontend') {
    kubectl rollout status "deployment/$deployment" --namespace $Namespace --timeout=600s
    if ($LASTEXITCODE -ne 0) { throw "Rollout of $deployment did not finish." }
}

kubectl get service frontend --namespace $Namespace
