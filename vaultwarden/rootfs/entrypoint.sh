#!/bin/sh
# =============================================================================
# Vaultwarden entrypoint wrapper for HA add-on
# =============================================================================
# Reads addon options from /data/options.json (written by the supervisor),
# applies custom transformations, then exec's vaultwarden.
# =============================================================================

OPTIONS_FILE="/data/options.json"

if [ -f "${OPTIONS_FILE}" ]; then
    # Extract string values (e.g. "admin_token": "abc")
    get_str() {
        grep -o "\"$1\":[ ]*\"[^\"]*\"" "${OPTIONS_FILE}" | \
            sed "s/.*: *\"//; s/\"$//"
    }

    # Extract boolean values (e.g. "signups_allowed": false)
    get_bool() {
        grep -o "\"$1\":[ ]*\(true\|false\)" "${OPTIONS_FILE}" | \
            sed "s/.*: *//"
    }

    SIGNUPS_ALLOWED=$(get_bool signups_allowed)
    DOMAIN=$(get_str domain)
    ADMIN_TOKEN=$(get_str admin_token)
    DISABLE_ADMIN=$(get_bool disable_admin_panel)

    [ -n "${SIGNUPS_ALLOWED}" ] && export SIGNUPS_ALLOWED="${SIGNUPS_ALLOWED}"
    [ -n "${DOMAIN}" ] && export DOMAIN="${DOMAIN}"

    CONFIG_SOURCE="${CONFIG_FILE:-/data/config.json}"
    # Saved Vaultwarden settings override environment variables. Remove the
    # signup override so the add-on switch controls registration after restart.
    if [ -n "${SIGNUPS_ALLOWED}" ] && [ -f "${CONFIG_SOURCE}" ]; then
        umask 077
        CONFIG_TEMP=$(mktemp "${CONFIG_SOURCE}.XXXXXX") || exit 1
        if ! cp -p "${CONFIG_SOURCE}" "${CONFIG_TEMP}" ||
            ! awk -v remove_signups=1 -f /filter-admin-config.awk "${CONFIG_SOURCE}" > "${CONFIG_TEMP}"; then
            rm -f "${CONFIG_TEMP}"
            echo "Unable to apply signup setting: invalid saved configuration" >&2
            exit 1
        fi
        if cmp -s "${CONFIG_SOURCE}" "${CONFIG_TEMP}"; then
            rm -f "${CONFIG_TEMP}"
        elif ! mv -f "${CONFIG_TEMP}" "${CONFIG_SOURCE}"; then
            rm -f "${CONFIG_TEMP}"
            echo "Unable to update saved Vaultwarden configuration" >&2
            exit 1
        fi
    fi

    if [ "${DISABLE_ADMIN}" = "true" ]; then
        # Also prevent a .env file from restoring either setting.
        export ADMIN_TOKEN="" DISABLE_ADMIN_TOKEN="false"
        # Vaultwarden's saved settings override environment variables. Use a
        # filtered copy so the original settings are restored when re-enabled.
        CONFIG_COPY="/tmp/vaultwarden-addon-config.json"
        umask 077
        if [ -f "${CONFIG_SOURCE}" ]; then
            if ! awk -v remove_admin=1 -f /filter-admin-config.awk "${CONFIG_SOURCE}" > "${CONFIG_COPY}"; then
                echo "Unable to disable the admin panel: invalid saved configuration" >&2
                exit 1
            fi
        else
            printf '{}\n' > "${CONFIG_COPY}" || exit 1
        fi
        CONFIG_FILE="${CONFIG_COPY}"
        export CONFIG_FILE
    elif [ -n "${ADMIN_TOKEN}" ]; then
        export ADMIN_TOKEN="${ADMIN_TOKEN}"
    fi
fi

exec /vaultwarden
