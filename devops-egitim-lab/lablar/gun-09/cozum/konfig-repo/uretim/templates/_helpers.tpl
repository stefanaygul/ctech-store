{{- define "ctech.etiketler" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "ctech.apiImaj" -}}
{{ .Values.imaj.registry }}/{{ .Values.imaj.proje }}/api:{{ .Values.api.etiket }}
{{- end }}

{{- define "ctech.webImaj" -}}
{{ .Values.imaj.registry }}/{{ .Values.imaj.proje }}/web:{{ .Values.web.etiket }}
{{- end }}
