{{- define "nova.labels" -}}
app.kubernetes.io/part-of: nova
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
{{- end }}
