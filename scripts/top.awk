BEGIN { print "Rank,Title,Year,Worldwide,Rating,Language" }
FNR <= 10 {
    print FNR "," csv_quote(tsv_decode($2)) "," $8 "," $3 "," csv_quote($10 == "" ? "Unknown" : $10) "," ($12 == "" ? "Unknown" : $12)
}
