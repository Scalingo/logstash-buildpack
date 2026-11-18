#!/usr/bin/env bash

logstash_dir="${HOME}/logstash"

LOGSTASH_HOME="${logstash_dir}"
export LOGSTASH_HOME

LS_SETTINGS_DIR="${logstash_dir}/config"
export LS_SETTINGS_DIR

PATH="${PATH:+${PATH}:}${logstash_dir}/bin"
export PATH

# -----------------------------------------------------------------------------

(
	config_dir="${LOGSTASH_HOME}/config"
	config_file="${config_dir}/logstash.yml"

	config_tmp="$( mktemp "${config_file}.XXXXXX" )" || exit 1
	trap 'rm --force -- "${config_tmp}"' EXIT

	# We always provide defaults via logstash.base.yml file.
	# Some options can be customized via environment variables.
	cat -- "${config_dir}/logstash.base.yml" > "${config_tmp}" \
		|| exit 1

	# TLS settings
	if [[ "${LOGSTASH_API_SSL_ENABLED:-false}" == "true" ]]; then
		cat -- "${config_dir}/logstash.tls.yml" >> "${config_tmp}" \
			|| exit 1
	fi

	# HTTP Basic Auth settings
	if [[ "${LOGSTASH_API_AUTH_TYPE:-}" == "basic" ]]; then
		cat -- "${config_dir}/logstash.auth.basic.yml" >> "${config_tmp}" \
			|| exit 1
	fi

	mv -- "${config_tmp}" "${config_file}" \
		|| exit 1
) || {
	printf "%s\n" "ERROR: Unable to assemble Logstash configuration." >&2
	exit 1
}
