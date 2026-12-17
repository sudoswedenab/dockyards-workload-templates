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

#Input: {
	// Helm repository URL, either http(s):// or an OCI registry path
	// (oci://). For OCI the chart name is appended by Flux, so the path must
	// not include it.
	repository: string & =~"^(https?|oci)://.+$" | *"https://kubernetes.github.io/cloud-provider-openstack"
	// Name of a Secret in the same namespace as the Workload (typically a
	// Dockyards Credential, "credential-<name>") holding the credentials for
	// the repository.
	repositorySecretRef?: string & !=""
	// Name of a Secret in the same namespace as the Workload holding the CA
	// used to verify the repository.
	repositoryCA?: string & !=""
	chart:         string & !="" | *"openstack-cloud-controller-manager"
	version:       string & !="" | *"2.37.1"
	values?: [string]: _
	namespaceLabels: {[key=string]: string} | *{}

	// Extra manifests to apply before the chart is installed, together with
	// the namespace, e.g. the cloud-config Secret the chart consumes. Values
	// are raw YAML.
	prerequisiteResources: {
		[filename=string]:     string
		"namespace.yaml"?:     _|_
		"kustomization.yaml"?: _|_
	} | *{}

	// Extra manifests to apply once the chart is installed. Values are raw
	// YAML.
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

// Stage 1 (prereqs): namespace and prerequisite resources, such as the
// cloud-config Secret that the chart mounts.
_prereqsKustomization: kustomize.#Kustomization & {
	resources: [
		"namespace.yaml",
		for filename, _ in #workload.spec.input.prerequisiteResources {
			"\(filename)"
		},
	]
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

// Stage 3 (config): additional resources, which typically depend on the
// controller installed by the chart.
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
		"00-prereqs/kustomization.yaml": '\(yaml.Marshal(_prereqsKustomization))'
		"00-prereqs/namespace.yaml":     '\(yaml.Marshal(_namespace))'
		for filename, contents in #workload.spec.input.prerequisiteResources {
			"00-prereqs/\(filename)": '\(contents)'
		}
		"10-openstack-cloud-controller-manager/kustomization.yaml":  '\(yaml.Marshal(_mainKustomization))'
		"10-openstack-cloud-controller-manager/helmrepository.yaml": '\(yaml.Marshal(_helmRepository))'
		"10-openstack-cloud-controller-manager/helmrelease.yaml":    '\(yaml.Marshal(_helmRelease))'
		"20-config/kustomization.yaml":                              '\(yaml.Marshal(_configKustomization))'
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
		path:          "./10-openstack-cloud-controller-manager"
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
		// Flux requires an explicit type for OCI registries.
		if strings.HasPrefix(#workload.spec.input.repository, "oci://") {
			type: "oci"
		}
		if #workload.spec.input.repositoryCA != _|_ {
			certSecretRef: name: #workload.spec.input.repositoryCA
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
		install: remediation: retries: -1
		interval: "5m"
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		storageNamespace: #workload.spec.targetNamespace
		targetNamespace:  #workload.spec.targetNamespace
		if #workload.spec.input.values != _|_ {
			values: #workload.spec.input.values
		}
	}
}
