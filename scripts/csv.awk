function csv_parse(text, fields,    i, c, state, count) {
    for (i in fields) delete fields[i]
    count = 1
    fields[count] = ""
    state = "start"
    for (i = 1; i <= length(text); i++) {
        c = substr(text, i, 1)
        if (state == "quoted") {
            if (c == "\"") {
                if (substr(text, i + 1, 1) == "\"") {
                    fields[count] = fields[count] "\""
                    i++
                } else state = "closed"
            } else fields[count] = fields[count] c
        } else if (c == ",") {
            fields[++count] = ""
            state = "start"
        } else if (state == "closed" || c == "\"" && state != "start") {
            return -1
        } else if (c == "\"") state = "quoted"
        else {
            fields[count] = fields[count] c
            state = "plain"
        }
    }
    return state == "quoted" ? -2 : count
}
function csv_quote(value) {
    if (value ~ /[",\r\n]/) {
        gsub(/"/, "\"\"", value)
        return "\"" value "\""
    }
    return value
}
function csv_join(fields, count,    result, i) {
    result = csv_quote(fields[1])
    for (i = 2; i <= count; i++) result = result "," csv_quote(fields[i])
    return result
}
function tsv_encode(value,    result, i, c) {
    result = ""
    for (i = 1; i <= length(value); i++) {
        c = substr(value, i, 1)
        if (c == "\\") result = result "\\\\"
        else if (c == "\t") result = result "\\t"
        else if (c == "\n") result = result "\\n"
        else if (c == "\r") result = result "\\r"
        else result = result c
    }
    return result
}
function tsv_decode(value,    result, i, c) {
    result = ""
    for (i = 1; i <= length(value); i++) {
        c = substr(value, i, 1)
        if (c == "\\") {
            c = substr(value, ++i, 1)
            if (c == "t") c = "\t"
            else if (c == "n") c = "\n"
            else if (c == "r") c = "\r"
        }
        result = result c
    }
    return result
}
function trim(value) {
    sub(/^[[:space:]]+/, "", value)
    sub(/[[:space:]]+$/, "", value)
    return value
}
function abs(value) { return value < 0 ? -value : value }
