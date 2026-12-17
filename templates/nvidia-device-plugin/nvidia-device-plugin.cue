package template

#Input: {
  chart: string
  repository: string
  version: string
  values: {...}
}
#cluster: {
  metadata: {name: string, ...}
  ...
}
#workload: {
  metadata: {name: string, namespace: string, ...}
  spec: {targetNamespace: string, input: #Input, ...}
  ...
}

helmRepository: {
  apiVersion: "source.toolkit.fluxcd.io/v1"
  kind: "HelmRepository"
  metadata: {
    name: #workload.metadata.name
    namespace: #workload.metadata.namespace
  }
  spec: {
    interval: "1h"
    url: #workload.spec.input.repository
  }
}
helmRelease: {
  apiVersion: "helm.toolkit.fluxcd.io/v2"
  kind: "HelmRelease"
  metadata: {
    name: #workload.metadata.name
    namespace: #workload.metadata.namespace
  }
  spec: {
    interval: "5m"
    timeout: "15m"
    releaseName: "nvdp"
    chart: spec: {
      chart: #workload.spec.input.chart
      version: #workload.spec.input.version
      sourceRef: {
        kind: "HelmRepository"
        name: #workload.metadata.name
      }
    }
    kubeConfig: secretRef: name: #cluster.metadata.name + "-kubeconfig"
    storageNamespace: #workload.spec.targetNamespace
    targetNamespace: #workload.spec.targetNamespace
    install: {
      createNamespace: false
      remediation: retries: -1
    }
    upgrade: remediation: retries: -1
    values: #workload.spec.input.values
  }
}
