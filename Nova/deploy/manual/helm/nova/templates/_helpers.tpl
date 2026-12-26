{{/*
Common labels applied to all Nova resources.
*/}}
{{- define "nova.labels" -}}
app: {{ .Values.global.appLabel }}
app.kubernetes.io/part-of: {{ .Values.global.appLabel }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end -}}

{{/*
Name of the Secret holding the backend API key. Uses backendSecret.existingSecret when set,
otherwise the Secret synced from Secrets Manager (or created by secret.yaml).
*/}}
{{- define "nova.backendSecretName" -}}
{{- .Values.backendSecret.existingSecret | default (printf "%s-secrets" .Values.backend.name) -}}
{{- end -}}

{{/*
Name of the SecretProviderClass used to read the backend secret from AWS Secrets Manager.
*/}}
{{- define "nova.backendSecretProviderClassName" -}}
{{- .Values.backendSecret.secretManager.secretProviderClassName | default (printf "%s-secrets" .Values.backend.name) -}}
{{- end -}}

{{/*
ServiceAccount name used by the backend pod.
*/}}
{{- define "nova.backendServiceAccountName" -}}
{{- if .Values.backend.serviceAccount.create -}}
{{- .Values.backend.serviceAccount.name | default .Values.backend.name -}}
{{- else -}}
{{- required "backend.serviceAccount.name is required when backend.serviceAccount.create=false" .Values.backend.serviceAccount.name -}}
{{- end -}}
{{- end -}}

{{/*
ServiceAccount name used by the frontend pod.
*/}}
{{- define "nova.frontendServiceAccountName" -}}
{{- if .Values.frontend.serviceAccount.create -}}
{{- .Values.frontend.serviceAccount.name | default .Values.frontend.name -}}
{{- else -}}
{{- required "frontend.serviceAccount.name is required when frontend.serviceAccount.create=false" .Values.frontend.serviceAccount.name -}}
{{- end -}}
{{- end -}}
