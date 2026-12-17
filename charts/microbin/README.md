# microbin



![Version: 0.4.0](https://img.shields.io/badge/Version-0.4.0-informational?style=flat-square) ![Type: application](https://img.shields.io/badge/Type-application-informational?style=flat-square) ![AppVersion: 2.1.4](https://img.shields.io/badge/AppVersion-2.1.4-informational?style=flat-square)



Microbin - File sharing made easy



**Homepage:** <https://github.com/james-otten/microbin-helm>



## Maintainers

| Name | Email | Url |
| ---- | ------ | --- |
| james-otten | <info@jamesotten.com> |  |




## Source Code

* <https://github.com/james-otten/microbin-helm>




## Defaults

The chart is safe to install with no values:

* microbin runs as an unprivileged user (uid 10001) with a read-only root filesystem, no capabilities, and the `RuntimeDefault` seccomp profile. Its data directory is always a mounted volume: a PVC by default, or an `emptyDir` when `persistence.enabled` is `false`.
* The pod uses its own ServiceAccount and the API token is not mounted.
* Startup, liveness and readiness probes check the TCP port. They do not request `/` because microbin answers `401` there when `MICROBIN_BASIC_AUTH_*` is set. Swap in an HTTP probe through `startupProbe`, `livenessProbe` and `readinessProbe` if you do not use basic auth.
* The image tag defaults to the chart `appVersion`.
* No Secret is referenced unless you ask for one, and in that case microbin falls back to its built-in admin credentials (`admin` / `m1cr0b1n`). Always set your own with `secret.create` and `secret.data`, or point `secret.name` at an existing Secret.

microbin keeps a local database on a `ReadWriteOnce` volume, so the chart always runs a single replica. There is deliberately no `replicas`, autoscaler, `PodDisruptionBudget` or topology spread constraint.

### Secrets

```yaml
secret:
  create: true
  data:
    MICROBIN_ADMIN_USERNAME: admin
    MICROBIN_ADMIN_PASSWORD: change-me
```

The Secret is named after the release unless `secret.name` is set, and the pod restarts when its contents change. To use a Secret you manage yourself, set `secret.name` and leave `secret.create` as `false`. The pod will not start until that Secret exists, and it is not restarted when the Secret changes.

### Public URL

microbin builds the links it generates from `hostname`. The scheme is `https` when `ingress.tls.enabled` is `true` and `http` otherwise. If TLS is terminated in front of the cluster, for example by a load balancer, set the full URL with `publicUrl`:

```yaml
hostname: bin.example.com
publicUrl: https://bin.example.com
```

### Ingress

`hostname` is always routed. Add more hostnames with `ingress.extraHosts`, and give them certificates with `ingress.extraTls`:

```yaml
ingress:
  enabled: true
  tls:
    enabled: true
    secretName: microbin-tls
  extraHosts:
    - bin.example.org
  extraTls:
    - secretName: microbin-org-tls
      hosts:
        - bin.example.org
```

### Network policy

`networkPolicy.enabled` creates a policy that only restricts ingress to the microbin port. Egress is left open because microbin makes outbound requests for update checks. Restrict the sources with `networkPolicy.ingressFrom`, for example to the namespace of your ingress controller. The `helm test` pod is a source too, so it is blocked once `ingressFrom` is set unless it matches one of the peers.

### Testing

`helm test <release>` requests the Service from a short-lived pod and passes when microbin answers over HTTP. A `401` counts as success so that it also works with basic auth enabled.

## Upgrading to 0.4.0

0.4.0 changes some defaults. Check these before upgrading an existing release:

* **Non-root and read-only root filesystem.** microbin used to run as root. Data already on the volume was written by root; `fsGroup` makes it writable for the new user on volume types that honour `fsGroup`. On types that do not (for example NFS), change the ownership of the data yourself, or restore the old behaviour:

  ```yaml
  podSecurityContext:
    runAsNonRoot: false
    runAsUser: 0
    runAsGroup: 0
  securityContext:
    readOnlyRootFilesystem: false
  ```

* **`persistence.storageClass` is empty by default.** It used to be `standard`. A StatefulSet cannot change its `volumeClaimTemplates`, so if your existing PVC was created with `standard`, set `persistence.storageClass: standard` or the upgrade is rejected.
* **`secret.name` is empty by default.** It used to be `microbin` and was always referenced. If you rely on an existing Secret called `microbin`, set `secret.name: microbin`. Without it microbin now starts with its default admin credentials. With `secret.create: true` and no name, the Secret is now named after the release instead of `microbin`.
* **The public URL scheme follows `ingress.tls.enabled`.** It used to follow `persistence.enabled`, so a default install generated `https://` links. If you rely on `https` without enabling ingress TLS, set `publicUrl`.
* **The image tag defaults to `appVersion` (`2.1.4`) instead of `latest`.** `latest` currently points at the same image. Set `image.tag: latest` to keep tracking it; the pull policy then becomes `Always`.
* **`resources` now sets requests** (`10m` CPU, `32Mi` memory) and no limits.
* `service.type: ExternalName` is no longer accepted. It never worked because the chart did not render `externalName`.

## Values



<h1>image</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[image.repository](./values.yaml#L3)

</td><td>str</td><td><code>`docker.io/danielszabo99/microbin`</code></td><td><p><code> microbin image repository</code></p></td></tr><tr style="" ><td>

[image.pullPolicy](./values.yaml#L5)

</td><td>str</td><td><code>``</code></td><td><p><code> microbin image pull policy. Defaults to <code>Always</code> when the tag is <code>latest</code>, otherwise <code>IfNotPresent</code></code></p></td></tr><tr style="" ><td>

[image.tag](./values.yaml#L7)

</td><td>str</td><td><code>``</code></td><td><p><code> microbin image tag. Defaults to the chart appVersion</code></p></td></tr><tr style="" ><td>

[image.pullSecretName](./values.yaml#L9)

</td><td>str</td><td><code>``</code></td><td><p><code> single image pull secret name. Kept for compatibility, prefer <code>imagePullSecrets</code></code></p></td></tr>
</table>

<h1>imagePullSecrets</h1><p><code> Image pull secrets, as a list of objects with a <code>name</code>, e.g. one entry named <code>regcred</code></code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>env</h1><p><code> Environment variables. See https://microbin.eu/docs/installation-and-configuration/configuration Do not use for secrets (use <code>secret</code>), MICROBIN_PUBLIC_PATH (use <code>hostname</code> / <code>publicUrl</code>), or MICROBIN_PORT (use <code>service.containerPort</code>). May be set to null to render only the chart-managed variables</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[env[0]](./values.yaml#L15)

</td><td>dict</td><td><code>`{'name': 'MICROBIN_BIND', 'value': '0.0.0.0'}`</code></td><td></td></tr>
</table>

<h1>secret</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[secret.create](./values.yaml#L89)

</td><td>bool</td><td><code>`False`</code></td><td><p><code> Create a Secret from <code>secret.data</code> and load it into the container as environment variables</code></p></td></tr><tr style="" ><td>

[secret.name](./values.yaml#L91)

</td><td>str</td><td><code>``</code></td><td><p><code> Name of the Secret holding sensitive configuration values. When <code>secret.create</code> is true it defaults to the release fullname. When <code>secret.create</code> is false and a name is set, that existing Secret must exist or the pod will not start. When both are unset no Secret is referenced and microbin uses its built-in default admin credentials</code></p></td></tr>
</table>

<h1>nameOverride</h1><p><code> This is to override the chart name</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[nameOverride](./values.yaml#L101)

</td><td>str</td><td><code>``</code></td><td><p><code> This is to override the chart name</code></p></td></tr>
</table>

<h1>fullnameOverride</h1><p><code> This is to override the full name</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[fullnameOverride](./values.yaml#L103)

</td><td>str</td><td><code>``</code></td><td><p><code> This is to override the full name</code></p></td></tr>
</table>

<h1>serviceAccount</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[serviceAccount.create](./values.yaml#L107)

</td><td>bool</td><td><code>`True`</code></td><td><p><code> Create a ServiceAccount for the microbin pod</code></p></td></tr><tr style="" ><td>

[serviceAccount.name](./values.yaml#L109)

</td><td>str</td><td><code>``</code></td><td><p><code> Name of the ServiceAccount. Defaults to the release fullname when <code>serviceAccount.create</code> is true, otherwise <code>default</code></code></p></td></tr><tr style="" ><td>

[serviceAccount.automount](./values.yaml#L113)

</td><td>bool</td><td><code>`False`</code></td><td><p><code> Mount the ServiceAccount API token into the pod. microbin never talks to the Kubernetes API</code></p></td></tr>
</table>

<h1>podAnnotations</h1><p><code> podAnnotations</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>podLabels</h1><p><code> podLabels</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>podSecurityContext</h1><p><code> Pod security context. microbin does not need root: the defaults run it as an unprivileged user and make mounted volumes writable by it</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[podSecurityContext.runAsNonRoot](./values.yaml#L123)

</td><td>bool</td><td><code>`True`</code></td><td></td></tr><tr style="" ><td>

[podSecurityContext.runAsUser](./values.yaml#L124)

</td><td>int</td><td><code>`10001`</code></td><td></td></tr><tr style="" ><td>

[podSecurityContext.runAsGroup](./values.yaml#L125)

</td><td>int</td><td><code>`10001`</code></td><td></td></tr><tr style="" ><td>

[podSecurityContext.fsGroup](./values.yaml#L126)

</td><td>int</td><td><code>`10001`</code></td><td></td></tr><tr style="" ><td>

[podSecurityContext.seccompProfile.type](./values.yaml#L128)

</td><td>str</td><td><code>`RuntimeDefault`</code></td><td></td></tr>
</table>

<h1>securityContext</h1><p><code> Container security context. The root filesystem is read-only, so microbin's data directory is always a mounted volume (see <code>persistence</code>)</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[securityContext.allowPrivilegeEscalation](./values.yaml#L132)

</td><td>bool</td><td><code>`False`</code></td><td></td></tr><tr style="" ><td>

[securityContext.readOnlyRootFilesystem](./values.yaml#L133)

</td><td>bool</td><td><code>`True`</code></td><td></td></tr><tr style="" ><td>

[securityContext.capabilities.drop[0]](./values.yaml#L135)

</td><td>str</td><td><code>`ALL`</code></td><td></td></tr>
</table>

<h1>priorityClassName</h1><p><code> Priority class name for the microbin pod</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[priorityClassName](./values.yaml#L139)

</td><td>str</td><td><code>``</code></td><td><p><code> Priority class name for the microbin pod</code></p></td></tr>
</table>

<h1>service</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[service.type](./values.yaml#L143)

</td><td>str</td><td><code>`ClusterIP`</code></td><td><p><code> Service type to expose the microbin pod to cluster. Options are ClusterIP, NodePort, or LoadBalancer</code></p></td></tr><tr style="" ><td>

[service.port](./values.yaml#L147)

</td><td>int</td><td><code>`80`</code></td><td><p><code> Port to expose microbin service on</code></p></td></tr><tr style="" ><td>

[service.containerPort](./values.yaml#L149)

</td><td>int</td><td><code>`8080`</code></td><td><p><code> Target port for the microbin container</code></p></td></tr><tr style="" ><td>

[service.nodePort](./values.yaml#L151)

</td><td>str</td><td><code>``</code></td><td><p><code> Node port to use when <code>service.type</code> is NodePort or LoadBalancer. Allocated by the cluster when empty</code></p></td></tr>
</table>

<h1>hostname</h1><p><code> Hostname microbin is served on. Used for the ingress rule and to build the public URL microbin puts in the links it generates</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[hostname](./values.yaml#L154)

</td><td>str</td><td><code>`chart-example.local`</code></td><td><p><code> Hostname microbin is served on. Used for the ingress rule and to build the public URL microbin puts in the links it generates</code></p></td></tr>
</table>

<h1>publicUrl</h1><p><code> Full public URL of microbin, e.g. <code>https://bin.example.com</code>. Overrides the URL otherwise built from <code>hostname</code>. Set this when TLS is terminated in front of the cluster (e.g. by a load balancer) and <code>ingress.tls.enabled</code> is false</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[publicUrl](./values.yaml#L157)

</td><td>str</td><td><code>``</code></td><td><p><code> Full public URL of microbin, e.g. <code>https://bin.example.com</code>. Overrides the URL otherwise built from <code>hostname</code>. Set this when TLS is terminated in front of the cluster (e.g. by a load balancer) and <code>ingress.tls.enabled</code> is false</code></p></td></tr>
</table>

<h1>ingress</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[ingress.enabled](./values.yaml#L161)

</td><td>bool</td><td><code>`False`</code></td><td><p><code> Enable Ingress controller for microbin</code></p></td></tr><tr style="" ><td>

[ingress.className](./values.yaml#L163)

</td><td>str</td><td><code>``</code></td><td><p><code> Ingress class to use, e.g., for GKE Ingress use "gce", for NGINX Ingress use "nginx". If using an Ingress class other than the default, ensure your cluster has the corresponding Ingress controller installed and configured.</code></p></td></tr><tr style="" ><td>

[ingress.tls.enabled](./values.yaml#L173)

</td><td>bool</td><td><code>`False`</code></td><td><p><code> Enable tls for microbin. Also makes the public URL <code>https</code></code></p></td></tr><tr style="" ><td>

[ingress.tls.secretName](./values.yaml#L175)

</td><td>str</td><td><code>`microbin-tls`</code></td><td><p><code> Secret name for tls, covering <code>hostname</code>. Leave empty to use the ingress controller's default certificate</code></p></td></tr>
</table>

<h1>networkPolicy</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[networkPolicy.enabled](./values.yaml#L184)

</td><td>bool</td><td><code>`False`</code></td><td><p><code> Create a NetworkPolicy that limits which sources can reach the microbin port. Only ingress is restricted: microbin needs outbound access for update checks</code></p></td></tr>
</table>

<h1>startupProbe</h1><p><code> Startup probe. Holds off the liveness and readiness probes until microbin accepts connections. The probes check the TCP port rather than <code>GET /</code> because <code>/</code> returns 401 when MICROBIN_BASIC_AUTH_* is set. To use an HTTP probe instead set <code>tcpSocket: null</code> and add <code>httpGet</code>. Set to null to disable</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[startupProbe.tcpSocket.port](./values.yaml#L194)

</td><td>str</td><td><code>`http`</code></td><td></td></tr><tr style="" ><td>

[startupProbe.periodSeconds](./values.yaml#L195)

</td><td>int</td><td><code>`5`</code></td><td></td></tr><tr style="" ><td>

[startupProbe.timeoutSeconds](./values.yaml#L196)

</td><td>int</td><td><code>`3`</code></td><td></td></tr><tr style="" ><td>

[startupProbe.failureThreshold](./values.yaml#L197)

</td><td>int</td><td><code>`30`</code></td><td></td></tr>
</table>

<h1>livenessProbe</h1><p><code> Liveness probe. Set to null to disable</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[livenessProbe.tcpSocket.port](./values.yaml#L202)

</td><td>str</td><td><code>`http`</code></td><td></td></tr><tr style="" ><td>

[livenessProbe.periodSeconds](./values.yaml#L203)

</td><td>int</td><td><code>`10`</code></td><td></td></tr><tr style="" ><td>

[livenessProbe.timeoutSeconds](./values.yaml#L204)

</td><td>int</td><td><code>`3`</code></td><td></td></tr><tr style="" ><td>

[livenessProbe.failureThreshold](./values.yaml#L205)

</td><td>int</td><td><code>`3`</code></td><td></td></tr>
</table>

<h1>readinessProbe</h1><p><code> Readiness probe. Set to null to disable</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[readinessProbe.tcpSocket.port](./values.yaml#L210)

</td><td>str</td><td><code>`http`</code></td><td></td></tr><tr style="" ><td>

[readinessProbe.periodSeconds](./values.yaml#L211)

</td><td>int</td><td><code>`10`</code></td><td></td></tr><tr style="" ><td>

[readinessProbe.timeoutSeconds](./values.yaml#L212)

</td><td>int</td><td><code>`3`</code></td><td></td></tr><tr style="" ><td>

[readinessProbe.failureThreshold](./values.yaml#L213)

</td><td>int</td><td><code>`3`</code></td><td></td></tr>
</table>

<h1>resources</h1><p><code> microbin resources. Requests are sized from microbin's idle usage (about 6Mi). No limits are set because memory use grows with upload size</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[resources.requests.cpu](./values.yaml#L218)

</td><td>str</td><td><code>`10m`</code></td><td></td></tr><tr style="" ><td>

[resources.requests.memory](./values.yaml#L219)

</td><td>str</td><td><code>`32Mi`</code></td><td></td></tr>
</table>

<h1>persistence</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[persistence.enabled](./values.yaml#L223)

</td><td>bool</td><td><code>`True`</code></td><td><p><code> Enable persistence for microbin. When disabled an emptyDir is mounted instead, so data survives container restarts but not pod rescheduling</code></p></td></tr><tr style="" ><td>

[persistence.existingClaim](./values.yaml#L225)

</td><td>str</td><td><code>``</code></td><td><p><code> Use an existing PersistentVolumeClaim instead of creating one from a volumeClaimTemplate</code></p></td></tr><tr style="" ><td>

[persistence.mountPath](./values.yaml#L227)

</td><td>str</td><td><code>`/app/microbin_data`</code></td><td><p><code> Mount path for the microbin_data directory</code></p></td></tr><tr style="" ><td>

[persistence.accessMode](./values.yaml#L229)

</td><td>str</td><td><code>`ReadWriteOnce`</code></td><td><p><code> Access mode for the microbin volume</code></p></td></tr><tr style="" ><td>

[persistence.size](./values.yaml#L231)

</td><td>str</td><td><code>`1Gi`</code></td><td><p><code> Size of the microbin PVC</code></p></td></tr><tr style="" ><td>

[persistence.storageClass](./values.yaml#L233)

</td><td>str</td><td><code>``</code></td><td><p><code> Storage class of the microbin PVC. Empty uses the cluster default, "-" disables dynamic provisioning (<code>storageClassName: ""</code>)</code></p></td></tr>
</table>

<h1>nodeSelector</h1><p><code> nodeSelector</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>tolerations</h1><p><code> tolerations</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>affinity</h1><p><code> affinity</code></p>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>

</table>

<h1>tests</h1>
<table style="">
    <tr>
        <th>Key</th>
        <th>Type</th>
        <th>Default</th>
        <th>Description</th>
    </tr>
<tr style="" ><td>

[tests.image.repository](./values.yaml#L247)

</td><td>str</td><td><code>`docker.io/library/busybox`</code></td><td><p><code> Image used by the <code>helm test</code> pod. Needs <code>wget</code>, <code>grep</code> and <code>sh</code></code></p></td></tr><tr style="" ><td>

[tests.image.tag](./values.yaml#L249)

</td><td>str</td><td><code>`1.37`</code></td><td><p><code> Tag of the <code>helm test</code> image</code></p></td></tr>
</table>


