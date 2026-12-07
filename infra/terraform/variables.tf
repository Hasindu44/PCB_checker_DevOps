variable "subscription_id" {
  description = "Your Azure subscription ID (run: az account show --query id -o tsv)"
  type        = string
}

variable "project" {
  description = "Prefix used in every resource name"
  type        = string
  default     = "circuitguard"
}

variable "location" {
  description = "Azure region. If Azure refuses it (common on student accounts), try another region."
  type        = string
  default     = "southeastasia"
}

variable "node_vm_size" {
  description = "VM size of each Kubernetes node. 2 vCPU / 8 GB fits Postgres + backend + KiCad DRC engine."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "node_count" {
  description = "How many Kubernetes nodes to run"
  type        = number
  default     = 1
}
