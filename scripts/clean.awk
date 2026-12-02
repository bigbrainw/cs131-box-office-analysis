BEGIN {
    header = "Rank,Release Group,$Worldwide,$Domestic,Domestic %,$Foreign,Foreign %,Year,Genres,Rating,Vote_Count,Original_Language,Production_Countries"
    split(header, names, ",")
    clean = run "/cleaned_box_office.csv"
    quarantine = run "/quarantined_rows.csv"
    errors = run "/logs/errors.log"
    actions = run "/logs/cleaning.log"
    missing = run "/diagnostics/missing_values.csv"
    duplicates = run "/diagnostics/duplicate_titles.csv"
    numeric = "^[0-9]+([.][0-9]+)?$"
    integer = "^[0-9]+([.]0+)?$"
    print header ",source_row,revenue_gap,revenue_consistent,percentage_consistent" > clean
    print "source_row,reason,raw_record" > quarantine
    print "source_row,title,year,first_source_row" > duplicates
    printf "" > errors
    print "Stage 1 - CSV inspection, validation and cleaning" > actions
}
FILENAME == ARGV[1] {
    split($0, neighbor, "\t")
    following_year[neighbor[1]] = neighbor[2]
    following_rank[neighbor[1]] = neighbor[3]
    next
}
{
    sub(/\r$/, "")
    if (FNR == 1) sub(/^\357\273\277/, "")
    if (!pending) start_line = FNR
    record = pending ? record "\n" $0 : $0
    width = csv_parse(record, field)
    pending = width == -2
    if (pending) next
    if (!header_seen) {
        if (width != 13 || csv_join(field, width) != header) {
            print "ERROR - unexpected CSV header" > "/dev/stderr"
            failed = 1
            exit 1
        }
        header_seen = 1
        next
    }
    records++
    if (width != 13) {
        reject(width == -1 ? "invalid CSV quoting" : "expected 13 fields, found " width)
        next
    }
    for (i = 1; i <= 13; i++) {
        if (trim(field[i]) == "") blanks[i]++
        original[i] = field[i]
        field[i] = trim(field[i])
    }
    corrected_year = 0
    corrected_rating = 0
    if (field[8] == "207" && field[2] == "The Golden Compass" &&
        previous_year == 2007 && previous_rank == 12 && field[1] == 13 &&
        following_year[start_line] == 2007 && following_rank[start_line] == 14) {
        field[8] = "2007"
        corrected_year = 1
    }
    if (field[10] ~ /^[0-9]+,[0-9]+\/10$/) {
        sub(/,/, ".", field[10])
        corrected_rating = 1
    }
    reason = ""
    for (i = 1; i <= 8; i++) {
        if (i == 2) continue
        if (field[i] !~ numeric) problem(names[i] " must be a nonnegative number")
    }
    if (field[1] !~ integer || field[1] + 0 < 1 || field[1] + 0 > 200) problem("Rank outside integer range 1-200")
    if (field[8] !~ /^[0-9][0-9][0-9][0-9]$/ || field[8] + 0 < 2000 || field[8] + 0 > 2024) problem("Year outside 2000-2024")
    if (field[2] == "") problem("missing release title")
    if (field[5] + 0 > 100 || field[7] + 0 > 100) problem("percentage outside 0-100")
    if (field[11] != "" && field[11] !~ integer) problem("Vote_Count must be a nonnegative integer")
    if (field[10] != "" && (field[10] !~ /^[0-9]+([.][0-9]+)?\/10$/ || field[10] + 0 > 10)) problem("Rating outside score/10 range 0-10")
    if (field[12] != "" && field[12] !~ /^[a-zA-Z][a-zA-Z]$/) problem("language must have two letters")
    if (reason != "") {
        reject(reason)
        next
    }
    previous_year = field[8] + 0
    previous_rank = field[1] + 0
    if (corrected_year) {
        repairs++
        print "row " start_line " - Year 207 corrected to 2007 using surrounding ranks 12 and 14" >> actions
    }
    if (corrected_rating) {
        rating_repairs++
        print "row " start_line " - normalized decimal comma in Rating" >> actions
    }
    for (i = 1; i <= 13; i++) {
        if (i == 2 || i == 9 || i == 12 || i == 13) gsub(/[[:space:]]+/, " ", field[i])
        if (i == 12) field[i] = tolower(field[i])
        if (field[i] != original[i] && !(i == 8 && corrected_year) && !(i == 10 && corrected_rating)) {
            normalized++
            print "row " start_line " - normalized whitespace/case in " names[i] >> actions
        }
    }
    key = csv_join(field, 13)
    if (key in exact_seen) {
        exact_duplicates++
        reject("exact duplicate of row " exact_seen[key])
        next
    }
    exact_seen[key] = start_line
    key = field[2] SUBSEP field[8]
    if (key in title_seen) {
        title_duplicates++
        print start_line "," csv_quote(field[2]) "," field[8] "," title_seen[key] >> duplicates
        print "row " start_line " - repeated title/year retained for review; first row " title_seen[key] >> errors
    } else title_seen[key] = start_line
    key = field[8] SUBSEP (field[1] + 0)
    if (key in rank_seen) {
        reject("duplicate year/rank identity; first row " rank_seen[key])
        next
    }
    rank_seen[key] = start_line
    gap = field[3] - field[4] - field[6]
    revenue_ok = abs(gap) <= 1
    pct_ok = abs(field[5] + field[7] - 100) <= 0.200000001
    if (field[3] + 0 > 0) pct_ok = pct_ok && abs(field[5] - 100 * field[4] / field[3]) <= 0.200000001 && abs(field[7] - 100 * field[6] / field[3]) <= 0.200000001
    else pct_ok = 0
    if (!revenue_ok) {
        revenue_mismatches++
        print "row " start_line " - revenue mismatch; gap=" sprintf("%.0f", gap) >> errors
    }
    if (!pct_ok) {
        percentage_mismatches++
        print "row " start_line " - percentage mismatch" >> errors
    }
    for (i = 1; i <= 8; i++) if (i != 2) field[i] = sprintf("%.15g", field[i] + 0)
    if (field[11] != "") field[11] = sprintf("%.0f", field[11] + 0)
    field[14] = start_line
    field[15] = sprintf("%.0f", gap)
    field[16] = revenue_ok ? 1 : 0
    field[17] = pct_ok ? 1 : 0
    print csv_join(field, 17) >> clean
    row = tsv_encode(field[1])
    for (i = 2; i <= 17; i++) row = row "\t" tsv_encode(field[i])
    print row > (run "/records.tsv")
    accepted++
}
END {
    if (failed) exit 1
    if (!header_seen) {
        print "ERROR - missing CSV header" > "/dev/stderr"
        exit 1
    }
    if (pending) {
        records++
        reject("unterminated quoted CSV record at end of file")
    }
    print "Field,Missing_Count" > missing
    for (i = 1; i <= 13; i++) print csv_quote(names[i]) "," (blanks[i] + 0) >> missing
    print "raw_records=" records > (run "/run_summary.txt")
    print "clean_records=" (accepted + 0) >> (run "/run_summary.txt")
    print "quarantined=" (rejected + 0) >> (run "/run_summary.txt")
    print "fields=13" >> (run "/run_summary.txt")
    print "missing_genres=" (blanks[9] + 0) >> (run "/run_summary.txt")
    print "missing_rating=" (blanks[10] + 0) >> (run "/run_summary.txt")
    print "missing_votes=" (blanks[11] + 0) >> (run "/run_summary.txt")
    print "missing_language=" (blanks[12] + 0) >> (run "/run_summary.txt")
    print "missing_countries=" (blanks[13] + 0) >> (run "/run_summary.txt")
    print "revenue_mismatch=" (revenue_mismatches + 0) >> (run "/run_summary.txt")
    print "percentage_mismatch=" (percentage_mismatches + 0) >> (run "/run_summary.txt")
    print "title_year_duplicates=" (title_duplicates + 0) >> (run "/run_summary.txt")
    print "exact_duplicates=" (exact_duplicates + 0) >> (run "/run_summary.txt")
    print "year_repairs=" (repairs + 0) >> (run "/run_summary.txt")
    print "rating_decimal_repairs=" (rating_repairs + 0) >> (run "/run_summary.txt")
    print "normalized_fields=" (normalized + 0) >> (run "/run_summary.txt")
    print "Input records - " records >> actions
    print "Accepted records - " (accepted + 0) >> actions
    print "Quarantined records - " (rejected + 0) >> actions
    print "Missing-value counts - diagnostics/missing_values.csv" >> actions
    print "Revenue mismatches - " (revenue_mismatches + 0) >> actions
    print "Percentage mismatches - " (percentage_mismatches + 0) >> actions
    print "Exact duplicates quarantined - " (exact_duplicates + 0) >> actions
    print "Repeated title/year pairs retained - " (title_duplicates + 0) >> actions
    if (!accepted) {
        print "ERROR - no valid data records remain" > "/dev/stderr"
        exit 1
    }
}
function reject(message) {
    rejected++
    print start_line "," csv_quote(message) "," csv_quote(record) >> quarantine
    print "row " start_line " - quarantined; " message >> errors
}
function problem(message) { reason = reason (reason == "" ? "" : "; ") message }
