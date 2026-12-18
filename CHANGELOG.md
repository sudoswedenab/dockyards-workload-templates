# Changelog

## [0.1.2](https://github.com/sudoswedenab/dockyards-workload-templates/compare/v0.1.1...v0.1.2) (2026-12-18)


### Features

* add ability to configure charts in external-dns-rfc2136 template ([bdca880](https://github.com/sudoswedenab/dockyards-workload-templates/commit/bdca88089d3026185cb2c40a427a58c7808aacf6))
* add external-dns-rfc2136 template ([07e904b](https://github.com/sudoswedenab/dockyards-workload-templates/commit/07e904b99fd622ae91f6ff62fd7a34c9e2132f0f))
* add NetworkPolicy functionality to pyroute2-cni ([c5417f3](https://github.com/sudoswedenab/dockyards-workload-templates/commit/c5417f33e6ed2de3b96ef1b516c8adfed127eb9c))
* add PolicyReplication input to pyroute2-cni ([b1e41c5](https://github.com/sudoswedenab/dockyards-workload-templates/commit/b1e41c594c74fa925c23bed37b96bd114fb698b3))
* add pyroute2-cni ([e295e94](https://github.com/sudoswedenab/dockyards-workload-templates/commit/e295e94ce97205641f0dcd56a3f453e00fab5e02))
* allow supplying CA to prometheus template ([fe487a4](https://github.com/sudoswedenab/dockyards-workload-templates/commit/fe487a4a0171dc30cc6189bc90d03224c413536e))
* allow using password protected registries for helmrelease for traefik ([054542a](https://github.com/sudoswedenab/dockyards-workload-templates/commit/054542a2e9df730441c179d695e25fb7cb92d275))
* external-dns-rfc2136 to support using credentials for HelmRepository ([b5b5e48](https://github.com/sudoswedenab/dockyards-workload-templates/commit/b5b5e48c9f534379e3dd636c8a16607c07671486))
* nvidia initial implementation ([4f2973b](https://github.com/sudoswedenab/dockyards-workload-templates/commit/4f2973bcb136057f8cc63399dc8c73e7978ae776))
* nvidia stepped installation and ability to supply credentials for CR ([0a31524](https://github.com/sudoswedenab/dockyards-workload-templates/commit/0a31524566b9ceb2246e38234c2b2b7970e92190))
* nvidia support creating RuntimeClass ([d26b785](https://github.com/sudoswedenab/dockyards-workload-templates/commit/d26b7858f6cc81f0fe66520c48604ee44e7ae0d2))
* openstack dedicated templates ([8b77f98](https://github.com/sudoswedenab/dockyards-workload-templates/commit/8b77f98bc991ae86998018e0b4277083567f2992))
* prometheus to support credentials for HelmRepository ([a3e718f](https://github.com/sudoswedenab/dockyards-workload-templates/commit/a3e718f32536a7f6c5fb1fc3ee860dc409ed3c9c))
* pyroute2-cni add support for creating IPSecPolicy resources ([5e2f377](https://github.com/sudoswedenab/dockyards-workload-templates/commit/5e2f37728924fb345a710e3b4564ba8989955ec5))
* pyroute2-cni to support OCI image as source ([1064ba3](https://github.com/sudoswedenab/dockyards-workload-templates/commit/1064ba3d14350f3fe827c22438b4052a76b53f09))
* snapshot-controller workload template ([1370dec](https://github.com/sudoswedenab/dockyards-workload-templates/commit/1370decc6ed2c4d3b2561c15606f861ca9bbebea))
* stage the openstack-cinder-csi template ([e6ccb9c](https://github.com/sudoswedenab/dockyards-workload-templates/commit/e6ccb9c3dacd6085f9f93eb8c003bdd5d93371e1))
* stage the openstack-cloud-controller-manager template ([8e569ad](https://github.com/sudoswedenab/dockyards-workload-templates/commit/8e569adb21648fb6d23bfee385720c9d795fc529))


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
