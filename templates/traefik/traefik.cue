package template

import (
	"encoding/yaml"
	"strings"

	corev1 "k8s.io/api/core/v1"
	sourcev1 "github.com/fluxcd/source-controller/api/v1"
	helmv2 "github.com/fluxcd/helm-controller/api/v2"
	dockyardsv1 "github.com/sudoswedenab/dockyards-backend/api/v1alpha3"
	kustomize "sigs.k8s.io/kustomize/api/types"
	kustomizev1 "github.com/fluxcd/kustomize-controller/api/v1"
)

#gatewayAPITypes: "standard" | "experimental"

#gatewayAPICRD: {
	install: bool | *false
	tag:     string | *"v1.5.0"
	type:    #gatewayAPITypes | *"experimental"
}

#traefikCRD: {
	install: bool | *false
	tag:     string | *"v3.6.12"
}

#Input: {
	chart!:      string
	repository!: string & =~"^(http?s|oci)://.*$"
	// Name of a Secret in the same namespace as the Workload (typically a
	// Dockyards Credential, "credential-<name>") holding the username and
	// password for the repository.
	repositorySecretRef?: string & !=""
	version!:             string
	values?: [string]: _
	namespaceLabels: {[key=string]: string} | *{}
	gatewayAPICRD:   #gatewayAPICRD
	traefikCRD:      #traefikCRD
	skipDefaultCRDs: bool | *false

	// Extra manifests to apply in the same workload. Values are raw YAML.
	additionalResources: {
		[filename=string]:     string
		"namespace.yaml"?:     _|_
		"kustomization.yaml"?: _|_
	} | *{}
}

#cluster: dockyardsv1.#Cluster

#workload: dockyardsv1.#Workload
#workload: spec: input: #Input

_namespace: corev1.#Namespace & {
	apiVersion: "v1"
	kind:       "Namespace"
	metadata: {
		name:   #workload.spec.targetNamespace
		labels: #workload.spec.input.namespaceLabels
	}
}

_gatewayAPICRDs: "github.com/kubernetes-sigs/gateway-api/config/crd/" + #workload.spec.input.gatewayAPICRD.type + "?ref=" + #workload.spec.input.gatewayAPICRD.tag

_traefikCRDs: "https://raw.githubusercontent.com/traefik/traefik/" + #workload.spec.input.traefikCRD.tag + "/docs/content/reference/dynamic-configuration/kubernetes-crd-definition-v1.yml"

// Stage 1 (prereqs): namespace and CRDs.
_prereqsKustomization: kustomize.#Kustomization & {
	resources: [
		"namespace.yaml",
		if #workload.spec.input.gatewayAPICRD.install {
			_gatewayAPICRDs
		},
		if #workload.spec.input.traefikCRD.install {
			_traefikCRDs
		},
	]
	if #workload.spec.input.gatewayAPICRD.install || #workload.spec.input.traefikCRD.install {
		patches: [{
			target: {
				group:   "apiextensions.k8s.io"
				version: "v1"
				kind:    "CustomResourceDefinition"
			}
			patch: """
				- op: add
				  path: /metadata/annotations/kustomize.toolkit.fluxcd.io~1ssa
				  value: Override
				"""
		}]
	}
}

// Stage 2 (main): HelmRepository and HelmRelease. These live in the management
// cluster, so they are wrapped in a Kustomization to be able to depend on the
// prereqs stage (a HelmRelease can only depend on other HelmReleases).
_mainKustomization: kustomize.#Kustomization & {
	resources: [
		"helmrepository.yaml",
		"helmrelease.yaml",
	]
}

// Stage 3 (config): additional resources, which typically depend on the CRDs
// and on the controller installed by the chart.
_configKustomization: kustomize.#Kustomization & {
	// Always emit an explicit resource list, including when empty, so removing
	// all resources still lets Flux reconcile and prune its previous inventory.
	resources: [
		for filename, _ in #workload.spec.input.additionalResources {
			"\(filename)"
		},
	]
}

worktree: dockyardsv1.#Worktree & {
	apiVersion: "dockyards.io/v1alpha3"
	kind:       dockyardsv1.#WorktreeKind
	metadata: {
		name:      #workload.metadata.name
		namespace: #workload.metadata.namespace
	}
	spec: files: {
		"00-prereqs/kustomization.yaml":  '\(yaml.Marshal(_prereqsKustomization))'
		"00-prereqs/namespace.yaml":      '\(yaml.Marshal(_namespace))'
		"10-traefik/kustomization.yaml":  '\(yaml.Marshal(_mainKustomization))'
		"10-traefik/helmrepository.yaml": '\(yaml.Marshal(_helmRepository))'
		"10-traefik/helmrelease.yaml":    '\(yaml.Marshal(_helmRelease))'
		"20-config/kustomization.yaml":   '\(yaml.Marshal(_configKustomization))'
		for filename, contents in #workload.spec.input.additionalResources {
			"20-config/\(filename)": '\(contents)'
		}
	}
}

prereqsKustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name + "-prereqs"
		namespace: #workload.metadata.namespace
	}
	spec: {
		interval:      "15m"
		retryInterval: "60s"
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		path:  "./00-prereqs"
		prune: true
		sourceRef: {
			kind: sourcev1.#GitRepositoryKind
			name: worktree.metadata.name
		}
		wait: true
	}
}

// Applied to the management cluster (no kubeConfig); waits for the HelmRelease
// to become ready before the config stage is allowed to proceed.
kustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name
		namespace: #workload.metadata.namespace
	}
	spec: {
		dependsOn: [{
			name:      prereqsKustomization.metadata.name
			namespace: prereqsKustomization.metadata.namespace
		}]
		interval:      "15m"
		retryInterval: "60s"
		timeout:       "10m"
		path:          "./10-traefik"
		prune:         true
		sourceRef: {
			kind: sourcev1.#GitRepositoryKind
			name: worktree.metadata.name
		}
		wait: true
	}
}

configKustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name + "-config"
		namespace: #workload.metadata.namespace
	}
	spec: {
		dependsOn: [{
			name:      kustomization.metadata.name
			namespace: kustomization.metadata.namespace
		}]
		interval:      "15m"
		retryInterval: "60s"
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		path:  "./20-config"
		prune: true
		sourceRef: {
			kind: sourcev1.#GitRepositoryKind
			name: worktree.metadata.name
		}
		wait: true
	}
}

_helmRepository: sourcev1.#HelmRepository & {
	apiVersion: "source.toolkit.fluxcd.io/v1"
	kind:       sourcev1.#HelmRepositoryKind
	metadata: {
		name:      #workload.metadata.name
		namespace: #workload.metadata.namespace
	}
	spec: {
		interval: "5m"
		url:      #workload.spec.input.repository
		if strings.HasPrefix(#workload.spec.input.repository, "oci://") {
			type: "oci"
		}
		if #workload.spec.input.repositorySecretRef != _|_ {
			secretRef: name: #workload.spec.input.repositorySecretRef
		}
	}
}

_helmRelease: helmv2.#HelmRelease & {
	apiVersion: "helm.toolkit.fluxcd.io/v2"
	kind:       helmv2.#HelmReleaseKind
	metadata: {
		name:      #workload.metadata.name
		namespace: #workload.metadata.namespace
	}
	spec: {
		chart: spec: {
			chart: #workload.spec.input.chart
			sourceRef: {
				kind: _helmRepository.kind
				name: _helmRepository.metadata.name
			}
			version: #workload.spec.input.version
		}
		install: {
			remediation: retries: -1
			skipCRDs: #workload.spec.input.skipDefaultCRDs
		}
		if #workload.spec.input.skipDefaultCRDs {
			upgrade: {
				crds: "Skip"
			}
		}
		interval: "5m"
		kubeConfig: {
			secretRef: name: #cluster.metadata.name + "-kubeconfig"
		}
		storageNamespace: #workload.spec.targetNamespace
		targetNamespace:  #workload.spec.targetNamespace
		if #workload.spec.input.values != _|_ {
			values: #workload.spec.input.values
		}
	}
}
