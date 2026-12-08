#!/usr/bin/env bash

logstash_dir="${HOME}/logstash"
config_dir="${logstash_dir}/config"
config_file="${config_dir}/logstash.yml"

LOGSTASH_HOME="${logstash_dir}"
export LOGSTASH_HOME

LS_SETTINGS_DIR="${config_dir}"
export LS_SETTINGS_DIR

PATH="${PATH:+${PATH}:}${LOGSTASH_HOME}/bin"
export PATH

# -----------------------------------------------------------------------------

if [[ -f "${config_file}" ]]; then
	# User provided their own config file.
	# Do nothing.
	:
else
	# Search other locations for a user-provided config file.
	_conf="$( find "${HOME}" -type f -name "logstash.yml" -print -quit )"

	if [[ -n "${_conf}" ]]; then
		# User provided their own logstash.yml config file, but it's not in
		# the appropriate directory, let's link it.
		ln --symbolic --force --no-dereference -- "${_conf}" "${config_file}"
	fi
fi

if [[ ! -f "${config_file}" ]]; then
	# Config file still doesn't exist, let's build it from fragments.
	(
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
fi
