{{- define "app.deploymentName" -}}
{{- .Values.app.name }}-deployment
{{- end }}

{{- define "app.secretName" -}}
{{- if .Values.secrets.existingSecret }}
{{- .Values.secrets.existingSecret }}
{{- else }}
{{- .Values.app.name }}-secret
{{- end }}
{{- end }}

{{- define "app.configMapName" -}}
{{- .Values.app.name }}-config
{{- end }}

{{- define "app.serviceName" -}}
{{- .Values.app.name }}-service
{{- end }}

{{- define "app.hpaName" -}}
{{- .Values.app.name }}-hpa
{{- end }}

{{- define "app.pdbName" -}}
{{- .Values.app.name }}-pdb
{{- end }}
