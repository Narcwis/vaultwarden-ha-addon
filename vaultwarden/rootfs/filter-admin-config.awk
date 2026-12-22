# Remove selected top-level settings. Split on commas outside strings and
# nested objects/arrays; preserve all other values.
function emit(part,    key) {
    key = part
    sub(/^[[:space:]]*/, "", key)
    if (remove_admin && key ~ /^"(admin_token|disable_admin_token)"[[:space:]]*:/) return
    if (remove_signups && key ~ /^"signups_allowed"[[:space:]]*:/) return
    if (key ~ /^[[:space:]]*$/) return
    if (count++) printf ","
    printf "%s", part
}
{ json = json $0 "\n" }
END {
    sub(/^[[:space:]]*/, "", json)
    sub(/[[:space:]]*$/, "", json)
    if (substr(json, 1, 1) != "{" || substr(json, length(json), 1) != "}") exit 1
    printf "{"
    depth = 0
    quoted = 0
    escaped = 0
    part = ""
    for (i = 2; i < length(json); i++) {
        c = substr(json, i, 1)
        if (quoted) {
            if (escaped) escaped = 0
            else if (c == "\\") escaped = 1
            else if (c == "\"") quoted = 0
        } else if (c == "\"") quoted = 1
        else if (c == "{" || c == "[") depth++
        else if (c == "}" || c == "]") {
            if (--depth < 0) exit 1
        } else if (c == "," && depth == 0) {
            emit(part)
            part = ""
            continue
        }
        part = part c
    }
    if (quoted || depth != 0) exit 1
    emit(part)
    print "}"
}
