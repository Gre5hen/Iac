variable "zone" {
  description = "Yandex Cloud availability zone"
  type        = string
  default     = "ru-central1-d"
}

variable "project_name" {
  description = "Infrastructure project name"
  type        = string
  default     = "iac-project"
}

variable "image_family" {
  description = "Operating system image family"
  type        = string
  default     = "ubuntu-2404-lts"
}

variable "ssh_user" {
  description = "Default SSH user"
  type        = string
  default     = "ubuntu"
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key"
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "ssh_private_key_path" {
  description = "Path to SSH private key"
  type        = string
  default     = "~/.ssh/id_ed25519"
}

variable "allowed_cidr" {
  description = "Allowed external CIDR for SSH and application"
  type        = string
}

variable "subnet_cidr" {
  description = "Private subnet CIDR"
  type        = string
  default     = "192.168.10.0/24"
}

variable "master_cores" {
  description = "Control plane CPU cores"
  type        = number
  default     = 2
}

variable "master_memory" {
  description = "Control plane RAM in GB"
  type        = number
  default     = 6
}

variable "worker_cores" {
  description = "Worker CPU cores"
  type        = number
  default     = 2
}

variable "worker_memory" {
  description = "Worker RAM in GB"
  type        = number
  default     = 4
}

variable "disk_size" {
  description = "Boot disk size in GB"
  type        = number
  default     = 20
}

variable "platform_id" {
  description = "Virtual machine hardware platform"
  type        = string
  default     = "standard-v3"
}

variable "core_fraction" {
  description = "Guaranteed CPU performance percentage"
  type        = number
  default     = 50
}

variable "worker_zone" {
  description = "Worker availability zone"
  type        = string
  default     = "ru-central1-a"
}

variable "worker_subnet_cidr" {
  description = "Worker private subnet CIDR"
  type        = string
  default     = "192.168.20.0/24"
}