# Copyright Meshery Authors
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

include build/Makefile.core.mk
include build/Makefile.show-help.mk

#-----------------------------------------------------------------------------
# Environment Setup
#-----------------------------------------------------------------------------
BUILDER=buildx-multi-arch
ADAPTER=cilium

#-----------------------------------------------------------------------------
# Docker-based Builds
#-----------------------------------------------------------------------------
.PHONY: docker docker-run lint error test run run-force-dynamic-reg

## Lint check Golang
lint:
	golangci-lint run ./...

## Build Adapter container image with "edge-latest" tag
docker:
	DOCKER_BUILDKIT=1 docker build -t layer5/meshery-$(ADAPTER):$(RELEASE_CHANNEL)-latest .

## Run Adapter container with "edge-latest" tag
docker-run:
	(docker rm -f meshery-$(ADAPTER)) || true
	docker run --name meshery-$(ADAPTER) -d \
	-p 10012:10012 \
	-e DEBUG=true \
	layer5/meshery-$(ADAPTER):$(RELEASE_CHANNEL)-latest

## Build and run Adapter locally
run: dep-check
	go mod tidy; \
	DEBUG=true GOPROXY=direct GOSUMDB=off go run main.go

## Build and run Adapter locally; force component registration
run-force-dynamic-reg: dep-check
	FORCE_DYNAMIC_REG=true DEBUG=true GOPROXY=direct GOSUMDB=off go run main.go

## Run Meshery Error utility
error: dep-check
	go run github.com/layer5io/meshkit/cmd/errorutil -d . analyze -i ./helpers -o ./helpers

## Run Golang tests
test: dep-check
	export CURRENTCONTEXT="$(kubectl config current-context)" 
	echo "current-context:" ${CURRENTCONTEXT} 
	export KUBECONFIG="${HOME}/.kube/config"
	echo "environment-kubeconfig:" ${KUBECONFIG}
	GOPROXY=direct GOSUMDB=off GO111MODULE=on go test -v ./...

#-----------------------------------------------------------------------------
# Dependencies
#-----------------------------------------------------------------------------
.PHONY: dep-check
#.SILENT: dep-check

INSTALLED_GO_VERSION=$(shell go version)
INSTALLED_GO_VER := $(patsubst go%,%,$(word 3,$(INSTALLED_GO_VERSION)))
INSTALLED_GO_MAJOR_MINOR := $(word 1,$(subst ., ,$(INSTALLED_GO_VER))).$(word 2,$(subst ., ,$(INSTALLED_GO_VER)))
TARGET_GO_MAJOR_MINOR := $(word 1,$(subst ., ,$(GOVERSION))).$(word 2,$(subst ., ,$(GOVERSION)))

dep-check:
	
ifneq ($(INSTALLED_GO_MAJOR_MINOR),$(TARGET_GO_MAJOR_MINOR))
# Only send a warning.
# @echo "Dependency missing: go$(TARGET_GO_MAJOR_MINOR).x. Ensure 'go$(TARGET_GO_MAJOR_MINOR).x' is installed and available in your 'PATH'"	
	@echo "GOVERSION: " $(GOVERSION)
	@echo "INSTALLED_GO_VERSION: " $(INSTALLED_GO_VERSION) 
# Force error and stop.
	$(error Found $(INSTALLED_GO_VERSION). \
	 Required golang version is: 'go$(TARGET_GO_MAJOR_MINOR).x'. \
	 Ensure go '$(TARGET_GO_MAJOR_MINOR).x' is installed and available in your 'PATH'.)
endif
