BEGIN { width = 100 }
{
    line = $0
    sub(/^#+ /, "", line)
    gsub(/\*\*/, "", line)
    gsub(/`/, "", line)
    if (line ~ /^\|[-:|]+\|$/) next
    if (line ~ /^\|/ || length(line) <= width) {
        print line
        next
    }
    while (length(line) > width) {
        split_at = width
        while (split_at > 0 && substr(line, split_at, 1) != " ") split_at--
        if (!split_at) break
        print substr(line, 1, split_at - 1)
        line = substr(line, split_at + 1)
    }
    print line
}
