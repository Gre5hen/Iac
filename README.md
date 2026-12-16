# Infrastructure as Code

Автор: Андрей Горбунов.

## О проекте

Цель проекта - автоматизировать создание облачной инфраструктуры, настройку серверов и развёртывание приложения в Kubernetes. В качестве облачной платформы выбран Yandex Cloud, а в качестве приложения - небольшая веб-страница на Python и Flask.

Используемые инструменты:

- **Terraform** - создание сети, подсетей, виртуальных машин и правил доступа.
- **Ansible** - настройка серверов, установка Docker и Kubernetes, создание пользователей и развёртывание приложения.
- **Docker** - сборка образа приложения и запуск контейнеров через cri-dockerd.
- **Kubernetes** - управление приложением и обеспечение сетевого доступа к нему.
- **Git** - хранение кода и версионирование изменений.

Первая версия проекта находится в ветке `master`, вторая - в `2-project-version`. Изменения второй версии можно посмотреть в [Pull Request #1](https://github.com/Gre5hen/Iac/pull/1).

## Архитектура

В Yandex Cloud создана одна виртуальная сеть (VPC) с двумя подсетями в разных зонах доступности. В каждой подсети находится одна виртуальная машина с Ubuntu 24.04 LTS.

| Узел   | Зона          | Подсеть         | Назначение               |
|--------|---------------|-----------------|--------------------------|
| Master | ru-central1-d | 192.168.10.0/24 | Kubernetes Control Plane |
| Worker | ru-central1-a | 192.168.20.0/24 | Запуск приложения        |

Обе машины входят в один Kubernetes-кластер. Для доступа с локального компьютера используется SSH, а для доступа к приложению - Service типа NodePort на порту `30080`. Само приложение слушает порт `8080` внутри контейнера.

```mermaid
flowchart TD
    A[Локальный компьютер / WSL] --> T[Terraform]
    A --> B[Ansible]
    T --> V[Общая VPC в Yandex Cloud]
    V --> M[Master / Control Plane]
    V --> W[Worker]
    T --> I[inventory.ini]
    I --> B
    B -->|SSH| M
    B -->|SSH| W
    M <-->|Внутренняя сеть| W
    W --> P[Pod с Flask-приложением]
    U[Браузер] -->|NodePort 30080| W
```

## 1. Подготовка окружения

Работа выполнялась в Ubuntu через WSL. На локальном компьютере были установлены Terraform, Ansible, Git, SSH и Yandex Cloud CLI.

Авторизация в Yandex Cloud:

```bash
yc init
export YC_TOKEN="$(yc iam create-token)"
export YC_CLOUD_ID="$(yc config get cloud-id)"
export YC_FOLDER_ID="$(yc config get folder-id)"
```

Проверка Ansible и синтаксиса плейбуков перед развёртыванием:

![Версия Ansible](docs/prepare/0_ans_version.png)

![Проверка конфигурации Ansible](docs/prepare/1_ans_validation.png)

![Проверка задач Ansible](docs/prepare/2_ans_tasks.png)

Подготовка Yandex Cloud CLI:

![Настройка Yandex Cloud](docs/prepare/3_yandex_stuff.png)

## 2. Создание инфраструктуры через Terraform

В `providers.tf` подключены провайдеры `yandex` и `local`. Первый работает с облачными ресурсами, второй создаёт локальный файл Inventory для Ansible.

В `variables.tf` описаны параметры инфраструктуры, а в `terraform.tfvars.example` приведён пример их заполнения. В `main.tf` описаны сеть, подсети, Security Group, виртуальные машины и генерация Inventory. В `outputs.tf` настроен вывод IP-адресов, SSH-команд и URL приложения.

Из корня проекта:

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
curl -4 https://api.ipify.org
```

В `terraform.tfvars` необходимо заменить `YOUR_PUBLIC_IP/32` на свой публичный IPv4-адрес с маской `/32`. Этот адрес используется для ограничения внешнего доступа по SSH и к приложению.

```bash
terraform init
terraform validate
terraform plan
terraform apply
terraform output
```

При проблемах с загрузкой провайдеров использовалось зеркало Yandex Cloud. Для этого в `~/.terraformrc` была добавлена конфигурация:

```hcl
provider_installation {
  network_mirror {
    url     = "https://terraform-mirror.yandexcloud.net/"
    include = ["registry.terraform.io/*/*"]
  }
  direct {
    exclude = ["registry.terraform.io/*/*"]
  }
}
```

![Инициализация Terraform](docs/prepare/4_terra_init.png)

Первоначально планировалось разместить обе машины в одной зоне. При создании возникли ограничения облачных квот на диски и vCPU. Поэтому были выбраны две зоны доступности и диски типа network-hdd. При этом обе машины остались в одной VPC.

![Параметры Master](docs/prepare/5_master.png)

![Параметры Worker](docs/prepare/6_worker.png)

![Первоначальный план Terraform](docs/prepare/7_terra_plan.png)

![Обновлённый план Terraform](docs/prepare/8_updated_plan.png)

![Создание инфраструктуры](docs/prepare/9_terra_apply.png)

![Виртуальные машины в Yandex Cloud](docs/prepare/10_cloud_instances.png)

![Облачная сеть](docs/prepare/11_network.png)

Для обеих машин используется общая Security Group:

| Направление | Порт / протокол | Назначение |
|---|---|---|
| Входящий | TCP 22 | SSH с разрешённого IP |
| Входящий | TCP 30080 | Доступ к приложению с разрешённого IP |
| Входящий | ANY | Взаимодействие между двумя подсетями |
| Исходящий | ANY | Доступ в интернет |

После создания машин Terraform автоматически записывает их публичные и внутренние IP-адреса в `ansible/inventory.ini`. Это позволяет не переносить адреса вручную.

## 3. Настройка серверов через Ansible

После создания инфраструктуры переходим в директорию Ansible:

```bash
cd ../ansible
export ANSIBLE_CONFIG="$PWD/ansible.cfg"
ansible-inventory --graph
ansible all -m ping --ssh-common-args='-o StrictHostKeyChecking=accept-new'
```

При первом подключении нужно принять ключи новых SSH-хостов. В ходе работы также возникла проблема с доступом к публичному IP Master: Worker был доступен, а Master не отвечал по SSH. После остановки и повторного запуска Master получил другой публичный IP. Повторный `terraform apply` обновил Inventory, после чего подключение заработало. Точная причина первоначальной недоступности не установлена.

![Проверка подключения к серверам](docs/servers_setting/12_ans_ping.png)

### Подготовка серверов

```bash
ansible-playbook setup.yml
```

Плейбук `setup.yml` выполняется на обеих машинах:

- обновляет системные пакеты и устанавливает Docker;
- создаёт пользователей и настраивает доступ по SSH;
- добавляет пользователей в группу `docker`;
- отключает Swap, загружает необходимые модули ядра Linux и настраивает сетевые параметры;
- устанавливает и запускает cri-dockerd.

cri-dockerd нужен для взаимодействия Kubernetes с Docker Engine через интерфейс CRI.

![Выполнение setup.yml](docs/servers_setting/13_ans_setup.png)

![Проверка настройки серверов](docs/servers_setting/14_server_valid.png)

### Создание Kubernetes-кластера

```bash
ansible-playbook cluster.yml
```

Плейбук `cluster.yml` устанавливает kubeadm, kubelet и kubectl на обе машины. Затем на Master выполняется `kubeadm init`, устанавливается сетевой плагин Flannel и генерируется команда подключения Worker. На Worker выполняется `kubeadm join`.

Flannel обеспечивает сетевое взаимодействие Pod. Для контейнерной сети используется диапазон `10.244.0.0/16`.

После подключения Worker плейбук копирует kubeconfig в домашние директории пользователей и проверяет готовность узлов. В результате получен один кластер с двумя узлами в состоянии `Ready`.

![Создание и проверка Kubernetes-кластера](docs/servers_setting/15_kuber.png)

## 4. Развёртывание первой версии (V1)

В первой версии на обеих машинах созданы пользователи `admin` и `developer`. Для каждого проверена возможность работать с Docker и Kubernetes без sudo.

```bash
ansible all -e '{"ansible_user":"admin","ansible_become":false}' -a "whoami"
ansible all -e '{"ansible_user":"admin","ansible_become":false}' -a "docker ps"
ansible all -e '{"ansible_user":"admin","ansible_become":false}' -a "kubectl get nodes"
```

Для проверки `developer` достаточно заменить имя пользователя в командах.

![Проверка пользователя admin](docs/v1-deploy/16_admin.png)

![Проверка пользователя developer](docs/v1-deploy/17_developer.png)

Для развёртывания приложения используется третий плейбук:

```bash
ansible-playbook deploy.yml
```

На Worker копируются исходники приложения и Dockerfile, после чего собирается образ `flask-app:1.0`. На Master копируются и применяются Kubernetes-манифесты.

`deployment.yml` описывает Deployment с одной репликой приложения. `service.yml` описывает Service типа NodePort. Образ собирается непосредственно на Worker, поэтому используется `imagePullPolicy: Never` и внешний реестр образов не требуется.

![Развёртывание V1](docs/v1-deploy/18_deployment_v1.png)

Приложение доступно по адресу `http://<WORKER_PUBLIC_IP>:30080`. Актуальный адрес можно получить командой `terraform output -raw application_url` из директории `terraform`.

![Работающее приложение V1](docs/v1-deploy/19_app_v1.png)

## 5. Обновление инфраструктуры и приложения (V2)

Для второй версии создана отдельная ветка `2-project-version`. Основные сценарии Terraform и Ansible остались прежними. Изменились параметры виртуальных машин, список пользователей и версия приложения.

| Параметр | V1 | V2 |
|---|---|---|
| Master vCPU | 2 | 2 |
| Master RAM | 4 ГБ | 6 ГБ |
| Worker vCPU | 2 | 2 |
| Worker RAM | 2 ГБ | 4 ГБ |
| Гарантированная доля CPU | 20% | 50% |
| Диск каждой VM | 20 ГБ | 20 ГБ |
| Пользователи | admin, developer | admin, developer, tester |
| Образ приложения | flask-app:1.0 | flask-app:2.0 |

Количество vCPU не изменялось из-за облачных квот. Вместо этого увеличена гарантированная доля производительности CPU.

### Обновление виртуальных машин

Новые значения заданы в `variables.tf` и `terraform.tfvars.example`. При обновлении существующей инфраструктуры нужно также изменить локальный `terraform.tfvars`, сохранив свои настройки доступа и прежний state.

```bash
cd terraform
terraform plan
terraform apply
```

Terraform определил необходимые изменения и обновил существующие виртуальные машины без их пересоздания. Для изменения ресурсов в конфигурации разрешена остановка VM (`allow_stopping_for_update = true`).

![План обновления инфраструктуры](docs/v2/20_terra_nextgen_plan.png)

![Применение изменений V2](docs/v2/21_terra_apply.png)

После обновления публичные IP-адреса изменились. Повторный `terraform apply` обновил Inventory.

![Обновление Inventory](docs/v2/22_invent_update.png)

![Проверка доступности серверов и состояния кластера](docs/v2/23_validation.png)

### Добавление пользователя и обновление приложения

В `ansible/vars.yml` добавлен пользователь `tester`, а тег образа изменён на `flask-app:2.0`. Также обновлены `app/app.py` и `kuber/deployment.yml`.

Повторно используются существующие плейбуки:

```bash
cd ../ansible
export ANSIBLE_CONFIG="$PWD/ansible.cfg"
ansible all -m ping --ssh-common-args='-o StrictHostKeyChecking=accept-new'
ansible-playbook setup.yml
ansible-playbook cluster.yml
ansible-playbook deploy.yml
```

Проверки `creates` в `cluster.yml` позволяют пропустить повторную инициализацию кластера и подключение уже существующего Worker. При этом новый пользователь получает необходимые настройки доступа.

При применении обновлённого Deployment Kubernetes выполняет Rolling Update: создаёт новый Pod с образом `flask-app:2.0` и завершает работу старого Pod.

![Развёртывание V2](docs/v2/24_deploy_v2.png)

![Работающее приложение V2](docs/v2/25_app_nextgen.png)

Итоговые характеристики виртуальных машин после обновления:

![Worker V2](docs/v2/26_worker.png)

![Master V2](docs/v2/27_master.png)

Проверка нового пользователя на обеих машинах:

```bash
ansible all -e '{"ansible_user":"tester","ansible_become":false}' -a "whoami"
ansible all -e '{"ansible_user":"tester","ansible_become":false}' -a "docker ps"
ansible all -e '{"ansible_user":"tester","ansible_become":false}' -a "kubectl get nodes"
```

![Проверка пользователя tester](docs/v2/28_tester.png)

## 6. Проверка работающего приложения

Из директории `ansible` можно проверить состояние кластера и приложения без повторного развёртывания:

```bash
ansible all -m ping
ansible workers -a "docker images"
```

Для просмотра адреса приложения из директории `terraform`:

```bash
terraform output -raw application_url
```

## Итог

В ходе работы была создана облачная инфраструктура с двумя виртуальными машинами, настроен Kubernetes-кластер и развёрнуто контейнеризированное приложение. Проверена работа пользователей с Docker и Kubernetes без sudo.

Во второй версии увеличены ресурсы виртуальных машин, добавлен новый пользователь и обновлено приложение. Для этого не потребовалось заново писать сценарии развёртывания: достаточно было изменить параметры и повторно запустить существующий код.

Обе версии проекта сохранены в Git, а изменения второй версии оформлены через [Pull Request](https://github.com/Gre5hen/Iac/pull/1).
