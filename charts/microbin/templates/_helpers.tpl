{{/*
Expand the name of the chart.
*/}}
{{- define "microbin.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "microbin.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "microbin.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "microbin.labels" -}}
helm.sh/chart: {{ include "microbin.chart" . }}
{{ include "microbin.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "microbin.selectorLabels" -}}
app.kubernetes.io/name: {{ include "microbin.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "microbin.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "microbin.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Image reference. The tag defaults to the chart appVersion.
*/}}
{{- define "microbin.image" -}}
{{- printf "%s:%s" .Values.image.repository (default .Chart.AppVersion .Values.image.tag | toString) }}
{{- end }}

{{/*
Image pull policy. Defaults to Always for the mutable "latest" tag, IfNotPresent otherwise.
*/}}
{{- define "microbin.pullPolicy" -}}
{{- $tag := default .Chart.AppVersion .Values.image.tag | toString }}
{{- default (ternary "Always" "IfNotPresent" (eq $tag "latest")) .Values.image.pullPolicy }}
{{- end }}

{{/*
imagePullSecrets list, combining image.pullSecretName and imagePullSecrets. Renders nothing when both are empty.
*/}}
{{- define "microbin.imagePullSecrets" -}}
{{- $secrets := list }}
{{- with .Values.image.pullSecretName }}
{{- $secrets = append $secrets (dict "name" .) }}
{{- end }}
{{- range .Values.imagePullSecrets }}
{{- $secrets = append $secrets . }}
{{- end }}
{{- with $secrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
{{- end }}

{{/*
Name of the Secret loaded into the container environment. Empty when no Secret is in use.
*/}}
{{- define "microbin.secretName" -}}
{{- if .Values.secret.name }}
{{- .Values.secret.name }}
{{- else if .Values.secret.create }}
{{- include "microbin.fullname" . }}
{{- end }}
{{- end }}

{{/*
Public URL microbin uses when it generates links. The scheme follows ingress.tls.enabled unless publicUrl is set.
*/}}
{{- define "microbin.publicUrl" -}}
{{- if .Values.publicUrl }}
{{- .Values.publicUrl | trimSuffix "/" }}
{{- else }}
{{- printf "%s://%s" (ternary "https" "http" (default false .Values.ingress.tls.enabled)) .Values.hostname }}
{{- end }}
{{- end }}
