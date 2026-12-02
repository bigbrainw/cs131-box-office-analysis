FNR == NR {
    equal = index($0, "=")
    metric[substr($0, 1, equal - 1)] = substr($0, equal + 1)
    next
}
$0 == "@YEARLY@" { table("yearly_summary.csv", "year", 0); next }
$0 == "@GENRES@" { table("genre_summary.csv", "genre", 12); next }
$0 == "@TOP@" { table("top_10_worldwide.csv", "top", 10); next }
$0 == "@LANGUAGES@" { table("language_summary.csv", "language", 10); next }
$0 == "@RATINGS@" { table("rating_band_summary.csv", "rating", 0); next }
{
    line = $0
    for (key in metric) {
        value = metric[key]
        if (key == "rating_log_correlation" && value != "undefined") value = sprintf("%.3f", value)
        gsub("@" key "@", value, line)
    }
    print line
}
function dollars(value,    text, result) {
    text = sprintf("%.0f", value)
    result = ""
    while (length(text) > 3) {
        result = "," substr(text, length(text) - 2) result
        text = substr(text, 1, length(text) - 3)
    }
    return "$" text result
}
function cell(value) {
    gsub(/[\r\n\t]/, " ", value)
    gsub(/\|/, "/", value)
    return value
}
function table(filename, kind, limit,    path, line, record, count, row, width, i) {
    path = run "/tables/" filename
    record = ""
    row = 0
    while ((getline line < path) > 0) {
        record = record == "" ? line : record "\n" line
        count = csv_parse(record, cells)
        if (count == -2) continue
        record = ""
        row++
        if (limit && row > limit + 1) break
        for (i = 1; i <= count; i++) cells[i] = cell(cells[i])
        if (row > 1) {
            if (kind == "year") for (i = 3; i <= 5; i++) cells[i] = dollars(cells[i])
            if (kind == "genre") for (i = 3; i <= count; i++) cells[i] = dollars(cells[i])
            if (kind == "language" || kind == "rating") for (i = 3; i <= 4; i++) cells[i] = dollars(cells[i])
            if (kind == "top") cells[4] = dollars(cells[4])
        }
        line = "| " cells[1]
        for (i = 2; i <= count; i++) line = line " | " cells[i]
        print line " |"
        if (row == 1) {
            line = "|"
            for (i = 1; i <= count; i++) line = line "---|"
            print line
        }
    }
    close(path)
}
