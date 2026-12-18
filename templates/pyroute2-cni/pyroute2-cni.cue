package template

import (
	"encoding/yaml"
	"strings"

	"github.com/fluxcd/pkg/apis/meta"

	corev1 "k8s.io/api/core/v1"
	networkingv1 "k8s.io/api/networking/v1"
	metav1 "k8s.io/apimachinery/pkg/apis/meta/v1"
	kustomize "sigs.k8s.io/kustomize/api/types"
	dockyardsv1 "github.com/sudoswedenab/dockyards-backend/api/v1alpha3"
	kustomizev1 "github.com/fluxcd/kustomize-controller/api/v1"
	sourcev1 "github.com/fluxcd/source-controller/api/v1"
)

#Input: {
	// Source of the upstream manifests. An https:// or ssh:// url is a Git
	// repository (GitRepository). An oci:// url is a Flux OCI artifact
	// (OCIRepository) that contains the upstream ./kubernetes directory, for
	// example one published to a local registry.
	url: string & =~"^(https?|ssh|oci)://.*$" | *"https://github.com/svinota/pyroute2-cni.git"
	// Git accepts branch, tag, semver, name or commit. OCI accepts tag, semver,
	// semverFilter or digest and has no default: an oci:// url requires an
	// explicit ref.
	ref: #Ref | #OCIRef | *{branch: "main"}
	pathCRDs:    string | *"./kubernetes/crds/0.3"
	pathRelease: string | *"./kubernetes/releases/dev"
	interval:    string & =~"^([0-9]+(\\.[0-9]+)?(ms|s|m|h))+$" | *"5m"
	timeout?:    string & =~"^([0-9]+(\\.[0-9]+)?(ms|s|m|h))+$" | *"60s"

	// Policies are applied to their explicit workload-cluster namespaces after
	// the CNI release is ready. Enforcement is the CNI's responsibility.
	networkPolicies: [...#NetworkPolicy] | *[]

	// PolicyReplications replicate source NetworkPolicies (for example ones
	// placed in the pyroute2-cni-policies namespace) into target namespaces.
	// None are created by default.
	policyReplications: [...#PolicyReplication] | *[]

	// IPSecPolicies are cluster-scoped and select the traffic between nodes
	// that is protected with IPsec. Requires CRDs that include
	// ipsecpolicies.cni.pyroute2.org (pathCRDs >= 0.5). None are created by
	// default.
	ipsecPolicies: [...#IPSecPolicy] | *[]

	// Git only, ignored for oci:// urls.
	// This is an optional field to enable the initialization of all
	// submodules within the cloned Git repository, using their default settings.
	// This option defaults to false.
	recurseSubmodules: bool | *false

	// An optional field that allows specifying an OIDC provider used for authentication purposes
	// When provider is not specified, it defaults to generic indicating that mechanisms using
	// secretRef are used for authentication. "github" is Git only; oci:// urls
	// accept "generic" and "azure".
	provider: ("generic" | "azure" | "github") | *"generic"

	// Git only, ignored for oci:// urls.
	// This is an optional field to specify list of directories to checkout when cloning the repository.
	// If specified, only the specified directory contents will be present
	// in the artifact produced for this repository.
	sparseCheckout?: [...string]

	// This is the name of the secret used to specify git or registry authentication.
	// It will have to be created manually following the flux format.
	// The secret is stored in the workload cluster namespace in the management cluster.
	// For oci:// urls it must be of type kubernetes.io/dockerconfigjson.
	// See: https://fluxcd.io/flux/components/source/gitrepositories/#secret-reference
	// and https://fluxcd.io/flux/components/source/ocirepositories/#secret-reference
	secretRef?: null | meta.#LocalObjectReference

	// This is the name of the secret used to specify the proxy settings for the git repository.
	// It will have to be created manually following the flux format.
	// The secret is stored in the workload cluster namespace in the management cluster.
	// See: https://fluxcd.io/flux/components/source/gitrepositories/#proxy-secret-reference
	proxySecretRef?: null | meta.#LocalObjectReference

	// This is the name of the secret used to specify the service account for the git repository.
	// It will have to be created manually following the flux format.
	// The secret is stored in the workload cluster namespace in the management cluster.
	// See: https://fluxcd.io/flux/components/source/gitrepositories/#service-account-reference
	serviceAccountName?: null | meta.#LocalObjectReference
}

#Ref: {branch: string} | {tag: string} | {semver: string} | {name: string} | {commit: string}

#OCIRef: {tag: string} | {semver: string} | {semverFilter: string} | {digest: string}

#OCIProvider: "generic" | "azure"

_isOCI: strings.HasPrefix(#workload.spec.input.url, "oci://")

#NetworkPolicy: networkingv1.#NetworkPolicy & {
	apiVersion: "networking.k8s.io/v1"
	kind:       "NetworkPolicy"
	metadata: {
		name:      string & !=""
		namespace: string & !=""
	}
	spec!: networkingv1.#NetworkPolicySpec
}

// Cluster-scoped resource, see policyreplications.cni.pyroute2.org (v1alpha1).
#PolicyReplication: {
	apiVersion: "cni.pyroute2.org/v1alpha1"
	kind:       "PolicyReplication"
	metadata: {
		name: string & !=""
		...
	}
	spec!: {
		// An empty selector matches all namespaces.
		namespaceSelector!: metav1.#LabelSelector
		// An empty list removes all managed replicas.
		policies: [...{
			policySourceRef: {
				namespace: string & !=""
				name:      string & !=""
			}
		}]
	}
}

// Cluster-scoped resource, see ipsecpolicies.cni.pyroute2.org (v1alpha1).
#IPSecPolicy: {
	apiVersion: "cni.pyroute2.org/v1alpha1"
	kind:       "IPSecPolicy"
	metadata: {
		name: string & !=""
		...
	}
	spec!: {
		protocol: "TCP" | "UDP"
		// UDP ports 500 and 4500 are reserved for IKE and NAT-T and are
		// ignored by the CNI.
		destinationPorts: [...(int & >=1 & <=65535)] & [_, ...]
	}
}

_policiesNamespace: corev1.#Namespace & {
	apiVersion: "v1"
	kind:       "Namespace"
	metadata: name: "pyroute2-cni-policies"
}

#cluster: dockyardsv1.#Cluster

#workload: dockyardsv1.#Workload
#workload: spec: input: #Input

if !_isOCI {
	gitRepository: sourcev1.#GitRepository & {
		apiVersion: "source.toolkit.fluxcd.io/v1"
		kind:       sourcev1.#GitRepositoryKind
		metadata: {
			name:      #workload.metadata.name
			namespace: #workload.metadata.namespace
		}
		spec: {
			url:      #workload.spec.input.url
			provider: #workload.spec.input.provider
			interval: #workload.spec.input.interval
			if #workload.spec.input.timeout != _|_ {
				timeout: #workload.spec.input.timeout
			}
			recurseSubmodules: #workload.spec.input.recurseSubmodules
			if #workload.spec.input.sparseCheckout != _|_ {
				sparseCheckout: #workload.spec.input.sparseCheckout
			}
			ref: #Ref & #workload.spec.input.ref

			if #workload.spec.input.secretRef != _|_ {
				secretRef: #workload.spec.input.secretRef
			}
			if #workload.spec.input.proxySecretRef != _|_ {
				proxySecretRef: #workload.spec.input.proxySecretRef
			}
			if #workload.spec.input.serviceAccountName != _|_ {
				serviceAccountName: #workload.spec.input.serviceAccountName
			}
		}
	}
}

if _isOCI {
	ociRepository: sourcev1.#OCIRepository & {
		apiVersion: "source.toolkit.fluxcd.io/v1"
		kind:       sourcev1.#OCIRepositoryKind
		metadata: {
			name:      #workload.metadata.name
			namespace: #workload.metadata.namespace
		}
		spec: {
			url:      #workload.spec.input.url
			interval: #workload.spec.input.interval
			if #workload.spec.input.timeout != _|_ {
				timeout: #workload.spec.input.timeout
			}
			provider: #OCIProvider & #workload.spec.input.provider
			ref:      #OCIRef & #workload.spec.input.ref

			if #workload.spec.input.secretRef != _|_ {
				secretRef: #workload.spec.input.secretRef
			}
			if #workload.spec.input.proxySecretRef != _|_ {
				proxySecretRef: #workload.spec.input.proxySecretRef
			}
			if #workload.spec.input.serviceAccountName != _|_ {
				serviceAccountName: #workload.spec.input.serviceAccountName.name
			}
		}
	}
}

// The upstream source that the CRDs and release Kustomizations read from.
_source: {
	name: #workload.metadata.name
	if _isOCI {
		kind: sourcev1.#OCIRepositoryKind
	}
	if !_isOCI {
		kind: sourcev1.#GitRepositoryKind
	}
}

crdsKustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name + "-crds"
		namespace: #workload.metadata.namespace
	}
	spec: {
		interval: #workload.spec.input.interval
		if #workload.spec.input.timeout != _|_ {
			timeout: #workload.spec.input.timeout
		}
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		prune:         true
		wait:          true
		path:          #workload.spec.input.pathCRDs
		retryInterval: "1m"
		sourceRef: {
			kind: _source.kind
			name: _source.name
		}
	}
}

releaseKustomization: kustomizev1.#Kustomization & {
	apiVersion: "kustomize.toolkit.fluxcd.io/v1"
	kind:       kustomizev1.#KustomizationKind
	metadata: {
		name:      #workload.metadata.name + "-release"
		namespace: #workload.metadata.namespace
	}
	spec: {
		dependsOn: [{
			name:      crdsKustomization.metadata.name
			namespace: crdsKustomization.metadata.namespace
		}]
		interval: #workload.spec.input.interval
		if #workload.spec.input.timeout != _|_ {
			timeout: #workload.spec.input.timeout
		}
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		prune:         true
		path:          #workload.spec.input.pathRelease
		wait:          true
		retryInterval: "1m"
		sourceRef: {
			kind: _source.kind
			name: _source.name
		}
	}
}

// Keep the configuration source separate from the upstream source.
// Always emit an explicit resource list, including when empty, so removing all
// policies still lets Flux reconcile and prune its previous inventory.
_configKustomization: kustomize.#Kustomization & {
	apiVersion: kustomize.#KustomizationVersion
	kind:       kustomize.#KustomizationKind
	resources: [
		"namespace.yaml",
		for i, policy in #workload.spec.input.networkPolicies {
			"networkpolicy-\(i).yaml"
		},
		for i, replication in #workload.spec.input.policyReplications {
			"policyreplication-\(i).yaml"
		},
		for i, policy in #workload.spec.input.ipsecPolicies {
			"ipsecpolicy-\(i).yaml"
		},
	]
}

worktree: dockyardsv1.#Worktree & {
	apiVersion: "dockyards.io/v1alpha3"
	kind:       dockyardsv1.#WorktreeKind
	metadata: {
		name:      #workload.metadata.name + "-config"
		namespace: #workload.metadata.namespace
	}
	spec: files: {
		"kustomization.yaml": '\(yaml.Marshal(_configKustomization))'
		"namespace.yaml":     '\(yaml.Marshal(_policiesNamespace))'
		for i, policy in #workload.spec.input.networkPolicies {
			"networkpolicy-\(i).yaml": '\(yaml.Marshal(policy))'
		}
		for i, replication in #workload.spec.input.policyReplications {
			"policyreplication-\(i).yaml": '\(yaml.Marshal(replication))'
		}
		for i, policy in #workload.spec.input.ipsecPolicies {
			"ipsecpolicy-\(i).yaml": '\(yaml.Marshal(policy))'
		}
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
			name:      releaseKustomization.metadata.name
			namespace: releaseKustomization.metadata.namespace
		}]
		interval: #workload.spec.input.interval
		if #workload.spec.input.timeout != _|_ {
			timeout: #workload.spec.input.timeout
		}
		kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
		prune:         true
		wait:          true
		path:          "."
		retryInterval: "1m"
		sourceRef: {
			kind: sourcev1.#GitRepositoryKind
			name: worktree.metadata.name
		}
	}
}
