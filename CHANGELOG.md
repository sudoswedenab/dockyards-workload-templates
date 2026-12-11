# Changelog

## [0.1.2](https://github.com/sudoswedenab/dockyards-workload-templates/compare/v0.1.1...v0.1.2) (2026-12-11)


### Features

* add ability to configure charts in external-dns-rfc2136 template ([bdca880](https://github.com/sudoswedenab/dockyards-workload-templates/commit/bdca88089d3026185cb2c40a427a58c7808aacf6))
* add external-dns-rfc2136 template ([07e904b](https://github.com/sudoswedenab/dockyards-workload-templates/commit/07e904b99fd622ae91f6ff62fd7a34c9e2132f0f))
* add NetworkPolicy functionality to pyroute2-cni ([c5417f3](https://github.com/sudoswedenab/dockyards-workload-templates/commit/c5417f33e6ed2de3b96ef1b516c8adfed127eb9c))
* add PolicyReplication input to pyroute2-cni ([b1e41c5](https://github.com/sudoswedenab/dockyards-workload-templates/commit/b1e41c594c74fa925c23bed37b96bd114fb698b3))
* add pyroute2-cni ([e295e94](https://github.com/sudoswedenab/dockyards-workload-templates/commit/e295e94ce97205641f0dcd56a3f453e00fab5e02))
* allow supplying CA to prometheus template ([fe487a4](https://github.com/sudoswedenab/dockyards-workload-templates/commit/fe487a4a0171dc30cc6189bc90d03224c413536e))
* allow using password protected registries for helmrelease for traefik ([054542a](https://github.com/sudoswedenab/dockyards-workload-templates/commit/054542a2e9df730441c179d695e25fb7cb92d275))
* external-dns-rfc2136 to support using credentials for HelmRepository ([b5b5e48](https://github.com/sudoswedenab/dockyards-workload-templates/commit/b5b5e48c9f534379e3dd636c8a16607c07671486))
* prometheus to support credentials for HelmRepository ([a3e718f](https://github.com/sudoswedenab/dockyards-workload-templates/commit/a3e718f32536a7f6c5fb1fc3ee860dc409ed3c9c))


### Bug Fixes

* pyroute2-cni make fields with defaults non-mandatory ([4fe3a63](https://github.com/sudoswedenab/dockyards-workload-templates/commit/4fe3a63901534ce67dfff37555f1d95ae036e4d7))
* set traefik ssa to Override ([fa05bbd](https://github.com/sudoswedenab/dockyards-workload-templates/commit/fa05bbd643fc2dbdda6846657fd2d5f32601407b))
* update kustomization naming to avoid collision ([0a20e76](https://github.com/sudoswedenab/dockyards-workload-templates/commit/0a20e76a175d79f4fbe4bc0030206cf3517af8ca))
* update string validation for prometheus template ([36cc2c0](https://github.com/sudoswedenab/dockyards-workload-templates/commit/36cc2c0cf2353a713044af952362f0b12925b3ad))

## [0.1.1](https://github.com/sudoswedenab/dockyards-workload-templates/compare/v0.1.0...v0.1.1) (2026-10-05)


### Features

* helm-chart to generate a OCIRepository object ([401d959](https://github.com/sudoswedenab/dockyards-workload-templates/commit/401d9591781c193f8a2dd022c0fb07c2e1cc17d6))
* helm-chart to use a CA cert assuming that the corresponding secret exists ([95d52c2](https://github.com/sudoswedenab/dockyards-workload-templates/commit/95d52c2a05d9c25065309c8c09a2dcbb226ff280))

## 0.1.0

- Historical release baseline before adopting release-please.
