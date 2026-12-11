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

_manifestFiles: {
	"namespace.yaml": '\(yaml.Marshal(_namespace))'
	for filename, contents in #workload.spec.input.additionalResources {
		"\(filename)": '\(contents)'
	}
}

_kustomization: kustomize.#Kustomization & {
	resources: [
		"namespace.yaml",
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
	spec: {
		files: {
			"kustomization.yaml": '\(yaml.Marshal(_kustomization))'
			for filename, contents in _manifestFiles {
				"\(filename)": contents
			}
		}
	}
}

kustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name
		namespace: #workload.metadata.namespace
	}
	spec: {
		interval: "5m"
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		prune: true
		sourceRef: {
			kind: sourcev1.#GitRepositoryKind
			name: #workload.metadata.name
		}
	}
}

helmRepository: sourcev1.#HelmRepository & {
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

helmRelease: helmv2.#HelmRelease & {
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
				kind: helmRepository.kind
				name: helmRepository.metadata.name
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
